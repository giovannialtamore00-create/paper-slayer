class_name PenMesh
## Collects drawing commands and sends them to a canvas item as ONE triangle list instead of one draw call each.
## A floor has thousands of pen lines: drawn one by one they cost up to 10,000 draw calls a frame.
## Same names and arguments as CanvasItem's draw_*, same painter's order, same soft edges on antialiased lines.
## Use inside _draw(): make one, draw into it, call flush() at the end. Text goes out on its own, in order.

const FEATHER := 1.25              # soft edge outside antialiased lines, like Godot's own
const MITER_LIMIT := 3.0
const CIRCLE_SEGMENTS := 64

var canvas: CanvasItem
var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()
var _xf := Transform2D.IDENTITY

func _init(target: CanvasItem) -> void:
	canvas = target

func flush() -> void:
	if _indices.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _indices, _points, _colors)
	_points = PackedVector2Array()
	_colors = PackedColorArray()
	_indices = PackedInt32Array()

func draw_set_transform(pos: Vector2, rot := 0.0, scl := Vector2.ONE) -> void:
	_xf = Transform2D(rot, scl, 0.0, pos)

func draw_string(font: Font, pos: Vector2, text: String, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0,
		font_size := 16, col := Color.WHITE) -> void:
	flush()                        # what was drawn before stays under the text
	canvas.draw_set_transform_matrix(_xf)
	canvas.draw_string(font, pos, text, align, width, font_size, col)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func draw_rect(r: Rect2, col: Color, filled := true, width := 1.0) -> void:
	var tr := Vector2(r.end.x, r.position.y)
	var bl := Vector2(r.position.x, r.end.y)
	if filled:
		_quad(r.position, tr, r.end, bl, col)
	else:
		draw_polyline(PackedVector2Array([r.position, tr, r.end, bl, r.position]), col, width)

func draw_line(a: Vector2, b: Vector2, col: Color, width := 1.0, antialiased := false) -> void:
	if antialiased:
		draw_polyline(PackedVector2Array([a, b]), col, width, true)
		return
	var side := (b - a).orthogonal().normalized() * width * 0.5
	_quad(a + side, b + side, b - side, a - side, col)

func draw_circle(c: Vector2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in CIRCLE_SEGMENTS:
		pts.append(c + Vector2.from_angle(TAU * i / CIRCLE_SEGMENTS) * rad)
	var first := _add_points(pts, col)
	for i in range(1, CIRCLE_SEGMENTS - 1):
		_triangle(first, first + i, first + i + 1)

func draw_colored_polygon(pts: PackedVector2Array, col: Color) -> void:
	var tris := Geometry2D.triangulate_polygon(pts)
	var first := _add_points(pts, col)
	for i in tris:
		_indices.append(first + i)

func draw_arc(c: Vector2, rad: float, from: float, to: float, count: int, col: Color, width := 1.0,
		antialiased := false) -> void:
	var pts := PackedVector2Array()
	for i in count:
		pts.append(c + Vector2.from_angle(lerpf(from, to, float(i) / (count - 1))) * rad)
	draw_polyline(pts, col, width, antialiased)

## Joined with mitred corners; antialiased = a strip fading to nothing on every side. First point = last point: closed.
func draw_polyline(pts: PackedVector2Array, col: Color, width := 1.0, antialiased := false) -> void:
	var n := pts.size()
	if n < 2:
		return
	var loop := pts[0].is_equal_approx(pts[n - 1])
	var feather := 0.0
	if antialiased:
		feather = FEATHER * minf(width, 1.0)
	var clear := Color(col, 0.0)
	var prev := pts[n - 2].direction_to(pts[n - 1]) if loop else pts[0].direction_to(pts[1])
	var last := -1                 # index of the previous row of vertices
	for i in n:
		var dir := prev
		if i < n - 1:
			dir = pts[i].direction_to(pts[i + 1])
		elif loop:
			dir = pts[0].direction_to(pts[1])
		if dir == Vector2.ZERO:
			dir = prev
		var side := _miter(prev, dir)
		if antialiased and i == 0 and not loop:
			last = _row(pts[0] - dir * feather, side, width, feather, clear, clear, -1)
		last = _row(pts[i], side, width, feather, col, clear, last)
		if antialiased and i == n - 1 and not loop:
			_row(pts[i] + dir * feather, side, width, feather, clear, clear, last)
		prev = dir

func _miter(before: Vector2, after: Vector2) -> Vector2:
	var side := (before + after).orthogonal().normalized()
	if side == Vector2.ZERO:       # doubles back on itself
		return after.orthogonal()
	return side * minf(1.0 / maxf(side.dot(after.orthogonal()), 0.001), MITER_LIMIT)

## Vertices across the line at p, joined to the row before. Returns this row's first index.
func _row(p: Vector2, side: Vector2, width: float, feather: float, col: Color, clear: Color, last: int) -> int:
	var half := side * width * 0.5
	var first := _points.size()
	if feather > 0.0:
		var edge := half + side * feather
		_points.append(_xf * (p + edge))
		_colors.append(clear)
	_points.append(_xf * (p + half))
	_points.append(_xf * (p - half))
	_colors.append(col)
	_colors.append(col)
	if feather > 0.0:
		var edge := half + side * feather
		_points.append(_xf * (p - edge))
		_colors.append(clear)
	if last >= 0:
		for k in (3 if feather > 0.0 else 1):
			_triangle(last + k, last + k + 1, first + k + 1)
			_triangle(last + k, first + k + 1, first + k)
	return first

func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	var first := _add_points(PackedVector2Array([a, b, c, d]), col)
	_triangle(first, first + 1, first + 2)
	_triangle(first, first + 2, first + 3)

func _add_points(pts: PackedVector2Array, col: Color) -> int:
	var first := _points.size()
	_points.append_array(_xf * pts)
	for i in pts.size():
		_colors.append(col)
	return first

func _triangle(a: int, b: int, c: int) -> void:
	_indices.append(a)
	_indices.append(b)
	_indices.append(c)
