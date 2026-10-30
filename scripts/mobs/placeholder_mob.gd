extends Mob
class_name PlaceholderMob
## A mob with no sketch yet: a pen-drawn paper blob in its own colour, standing in until the author's art.
## Same loop, events and bubbles as every mob; only the drawing differs.

var color := Color(0.6, 0.6, 0.6)
var size := 22.0                         # px, blob radius

func _load_frames() -> void:
	_anchor = Vector2(0, size * 2.0 / art_scale)   # so bubble and health bar sit above the blob

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var t := loop_t * TAU / LOOP
	var r := size + sin(t * 2.0) * 1.5
	var c := Vector2(0, -r)
	var fill := Color(1, 0.55, 0.55) if _flash > 0.0 else color
	if frozen_left > 0.0:
		fill = Color(0.55, 0.78, 1.0)
	draw_circle(c, r, fill)
	draw_arc(c, r, 0, TAU, 28, INK, 2.5)
	_draw_mark(c, r)
	super()

## The mob's own sign on the blob (flame, snowflake...).
func _draw_mark(_c: Vector2, _r: float) -> void:
	pass
