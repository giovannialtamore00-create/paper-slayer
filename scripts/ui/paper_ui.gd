class_name PaperUI
## Shared look for menus: blue ballpoint ink on lined notebook paper, a red margin line, highlighter for focus.

const PAPER := Color(0.97, 0.95, 0.89)
const LINE := Color(0.62, 0.74, 0.9, 0.35)
const INK := Color(0.13, 0.23, 0.55)
const INK_SOFT := Color(0.13, 0.23, 0.55, 0.45)
const MARGIN_RED := Color(0.85, 0.32, 0.29, 0.75)
const HIGHLIGHT := Color(1.0, 0.9, 0.5)
const PENCIL := Color(0.45, 0.46, 0.52)

## Theme for every menu control: no grey boxes, ink text, highlighter focus.
static func theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 20
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 16
	empty.content_margin_right = 16
	for type in ["Button", "CheckButton", "CheckBox"]:
		for s in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			t.set_stylebox(s, type, empty)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(c, type, INK)
		t.set_color("font_disabled_color", type, Color(INK, 0.35))
	t.set_color("font_color", "Label", INK)
	var field := StyleBoxFlat.new()
	field.bg_color = Color(1, 1, 1, 0.6)
	field.border_color = INK
	field.set_border_width_all(0)
	field.border_width_bottom = 2
	field.content_margin_left = 10
	field.content_margin_right = 10
	t.set_stylebox("normal", "LineEdit", field)
	var focus := field.duplicate()
	focus.bg_color = Color(HIGHLIGHT, 0.45)
	t.set_stylebox("focus", "LineEdit", focus)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(INK, 0.4))
	t.set_color("caret_color", "LineEdit", INK)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(INK, 0.18)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = INK
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	return t

## Wobbly ink line (same pen feel as the map).
static func wob(p: Vector2, amount := 1.4) -> Vector2:
	var h := sin(p.x * 12.9898 + p.y * 78.233) * 43758.5453
	var h2 := sin(p.x * 39.346 + p.y * 11.135) * 24634.6345
	return p + Vector2(h - floorf(h) - 0.5, h2 - floorf(h2) - 0.5) * 2.0 * amount

static func ink_line(ci: CanvasItem, a: Vector2, b: Vector2, col := INK, w := 2.0) -> void:
	var n := maxi(int(a.distance_to(b) / 14.0), 1)
	var pts := PackedVector2Array()
	for i in n + 1:
		pts.append(wob(a.lerp(b, float(i) / n)))
	ci.draw_polyline(pts, col, w, true)

static func ink_rect(ci: CanvasItem, r: Rect2, col := INK, w := 2.0) -> void:
	ink_line(ci, r.position, Vector2(r.end.x, r.position.y), col, w)
	ink_line(ci, Vector2(r.end.x, r.position.y), r.end, col, w)
	ink_line(ci, r.end, Vector2(r.position.x, r.end.y), col, w)
	ink_line(ci, Vector2(r.position.x, r.end.y), r.position, col, w)

## A highlighter swipe: slightly tilted, ragged ends.
static func highlight(ci: CanvasItem, r: Rect2, col := HIGHLIGHT) -> void:
	var pts := PackedVector2Array([
		r.position + Vector2(-6, 4), Vector2(r.end.x + 4, r.position.y + 1),
		r.end + Vector2(8, -3), Vector2(r.position.x - 2, r.end.y)])
	ci.draw_colored_polygon(pts, col)

## Lined notebook page with the red margin, filling `size`.
static func notebook(ci: CanvasItem, size: Vector2, margin_x := 96.0) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	var y := 52.0
	while y < size.y:
		ci.draw_line(Vector2(0, y), Vector2(size.x, y), LINE, 1.0)
		y += 32.0
	ci.draw_line(Vector2(margin_x, 0), Vector2(margin_x, size.y), MARGIN_RED, 2.0)
	ci.draw_line(Vector2(margin_x + 4, 0), Vector2(margin_x + 4, size.y), Color(MARGIN_RED, 0.35), 1.0)
