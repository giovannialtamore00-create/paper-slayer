extends Node2D
class_name WormHole
## One of the Lombrichi's holes in the ground. Not solid, can't be hit. When the worm is beaten a flower
## grows out of it (drawing only); it stays until the floor is rebuilt.

const ART_SIZE := Vector2(36, 15)
const PETAL := Color(0.95, 0.45, 0.6)
const HEART := Color(0.98, 0.82, 0.25)
const STEM := Color(0.25, 0.55, 0.3)
const INK := Color(0.13, 0.23, 0.55)

var flower := false

func _ready() -> void:
	z_index = 0
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/mobs/worm_hole/frame_00.png")
	sprite.scale = Vector2.ONE * 1.2
	add_child(sprite)

func bloom() -> void:
	flower = true
	queue_redraw()

func _draw() -> void:
	if not flower:
		return
	var top := Vector2(0, -26)
	draw_line(Vector2.ZERO, top, STEM, 3.0)
	draw_line(Vector2(0, -10), Vector2(8, -15), STEM, 3.0)
	for k in 5:
		var p := top + Vector2.from_angle(TAU * k / 5.0 - PI * 0.5) * 7.0
		draw_circle(p, 5.0, PETAL)
		draw_arc(p, 5.0, 0, TAU, 12, INK, 1.2)
	draw_circle(top, 4.0, HEART)
	draw_arc(top, 4.0, 0, TAU, 12, INK, 1.2)
