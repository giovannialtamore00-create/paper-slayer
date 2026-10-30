extends Node2D
class_name VerdictStamp
## Sentenza: a red court stamp slammed on the spot where the enemy was executed. Fades away.

const SHOW_TIME := 1.6
const RED := Color(0.78, 0.18, 0.15)

var t := 0.0
var _font: Font = ThemeDB.fallback_font

func _ready() -> void:
	z_index = 7

func _process(delta: float) -> void:
	t += delta
	modulate.a = clampf((SHOW_TIME - t) / 0.4, 0.0, 1.0)
	if t >= SHOW_TIME:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var s := 1.0 + maxf(0.25 - t, 0.0) * 3.0          # lands big, settles
	draw_set_transform(Vector2.ZERO, -0.2, Vector2.ONE * s)
	draw_rect(Rect2(-48, -20, 96, 40), RED, false, 3.0)
	draw_rect(Rect2(-43, -15, 86, 30), RED, false, 1.5)
	draw_string(_font, Vector2(-44, 7), "GUILTY", HORIZONTAL_ALIGNMENT_CENTER, 88, 20, RED)
