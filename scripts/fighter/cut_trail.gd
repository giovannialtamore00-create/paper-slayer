extends Node2D
class_name CutTrail
## Ballpoint "cut here" mark left by a snip, spin cut or dash. Stays where it was drawn, fades out.
## With the Pastellone (Act II) the swings leave red wax scribbles instead; the spin's scribble ring stays longer.

enum Kind { SNIP, SPIN, DASH }

const LIFE := 0.35
const PLACEHOLDER_SCRIBBLE_RING_LIFE := 1.2   # s the Pastellone's spin ring takes to fade
const INK := Color(0.17, 0.29, 0.54)
const CRAYON := Color(0.84, 0.27, 0.23)
const DASH_LEN := 7.0     # dashed line: ink length, then the same gap

var kind := Kind.SNIP
var from := Vector2.ZERO
var to := Vector2.ZERO
var step := 0
var crayon := false
var life := LIFE
var _age := 0.0

func setup(k: Kind, a: Vector2, b: Vector2, combo_step := 0, is_crayon := false) -> void:
	kind = k
	from = a
	to = b
	step = combo_step
	crayon = is_crayon
	if crayon and kind == Kind.SPIN:
		life = PLACEHOLDER_SCRIBBLE_RING_LIFE
	top_level = true      # drawn in world space, does not follow the fighter
	z_index = 1

func _process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	modulate.a = 1.0 - _age / life
	queue_redraw()

func _draw() -> void:
	match kind:
		Kind.SNIP:
			# Arc in front; the second snip is mirrored and a bit wider.
			var r := Fighter.PLACEHOLDER_SNIP_RANGE * (0.75 if step == 1 else 0.9)
			var half := deg_to_rad(Fighter.PLACEHOLDER_SNIP_ARC_DEG) * 0.5
			var mid := (to - from).angle()
			var a0 := mid - half if step == 1 else mid + half
			var a1 := mid + half if step == 1 else mid - half
			if crayon:
				_scribble_arc(from, r, a0, a1, 7.0)
			else:
				_dashed_arc(from, r, a0, a1)
		Kind.SPIN:
			if crayon:
				_scribble_arc(from, Fighter.PLACEHOLDER_SPIN_RADIUS * 0.85, 0.0, TAU * 1.15, 9.0)
			else:
				_dashed_arc(from, Fighter.PLACEHOLDER_SPIN_RADIUS * 0.85, 0.0, TAU)
		Kind.DASH:
			var side := (to - from).normalized().orthogonal()
			for i in 3:
				var off := side * (i - 1) * 9.0
				_dashed_line(from + off, to + off)

func _dashed_line(a: Vector2, b: Vector2) -> void:
	var length := a.distance_to(b)
	var d := 0.0
	while d < length:
		draw_line(a.lerp(b, d / length), a.lerp(b, minf(d + DASH_LEN, length) / length), INK, 2.0)
		d += DASH_LEN * 2.0

func _dashed_arc(c: Vector2, r: float, a0: float, a1: float) -> void:
	var span := a1 - a0
	var pieces := maxi(int(absf(span) * r / DASH_LEN), 2)
	for i in range(0, pieces, 2):
		var s := a0 + span * i / pieces
		var e := a0 + span * (i + 1) / pieces
		draw_line(c + Vector2.from_angle(s) * r, c + Vector2.from_angle(e) * r, INK, 2.5)

## A wax crayon scribble along an arc: one thick zigzag that wanders in and out of the radius.
func _scribble_arc(c: Vector2, r: float, a0: float, a1: float, wobble: float) -> void:
	var span := a1 - a0
	var n := maxi(int(absf(span) * r / 9.0), 4)
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := a0 + span * i / n
		pts.append(c + Vector2.from_angle(a) * (r + (wobble if i % 2 == 0 else -wobble)))
	draw_polyline(pts, CRAYON, 5.0, true)
