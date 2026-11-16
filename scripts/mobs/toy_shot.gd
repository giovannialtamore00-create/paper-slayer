extends MobShot
class_name ToyShot
## A toy spilled by the Baule Mio-Mio's Bizze: a letter block or a ball (drawn here, no art file).

const COLORS := [Color(0.86, 0.3, 0.25), Color(0.25, 0.5, 0.85), Color(0.95, 0.75, 0.2), Color(0.3, 0.68, 0.38)]
const INK := Color(0.13, 0.23, 0.55)

var kind := 0                             # even = block, odd = ball

func _draw() -> void:
	var c: Color = COLORS[kind % COLORS.size()]
	draw_set_transform(Vector2.ZERO, travelled * 0.03)
	if kind % 2 == 0:
		var r := Rect2(-9, -9, 18, 18)
		draw_rect(r, c)
		draw_rect(r, INK, false, 2.0)
	else:
		draw_circle(Vector2.ZERO, 9, c)
		draw_arc(Vector2.ZERO, 9, 0, TAU, 20, INK, 2.0)
		draw_arc(Vector2.ZERO, 9, -0.6, 0.6, 8, Color.WHITE, 2.0)
