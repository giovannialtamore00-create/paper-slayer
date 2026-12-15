extends Node2D
class_name TrainingDummy
## Paper training dummy on a post (ground floor hall), to try the fighter's snips before the mobs exist.
## In group "enemies"; never dies, wobbles when hit and shows the total damage taken. Not solid.

signal hit   # sounds hook here

const INK := Color(0.13, 0.23, 0.55)
const WOBBLE_TIME := 0.25

var hits := 0
var damage_taken := 0
var _wobble := 0.0
var _font: Font = ThemeDB.fallback_font

func _ready() -> void:
	add_to_group("enemies")

func take_damage(amount: int) -> void:
	hits += 1
	damage_taken += amount
	_wobble = WOBBLE_TIME
	hit.emit()
	if get_parent():
		HitScraps.spawn(get_parent(), global_position + Vector2(0, -24))
	queue_redraw()

func _process(delta: float) -> void:
	if _wobble > 0.0:
		_wobble = maxf(_wobble - delta, 0.0)
		queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(0, 14), sin(_wobble * 60.0) * _wobble * 1.2)
	draw_line(Vector2(0, 0), Vector2(0, -12), INK, 2.0)                       # post
	draw_line(Vector2(-10, 0), Vector2(10, 0), INK, 2.0)                      # foot
	draw_rect(Rect2(-9, -34, 18, 22), Color(1, 1, 1))                          # body
	draw_rect(Rect2(-9, -34, 18, 22), INK, false, 2.0)
	draw_line(Vector2(-9, -30), Vector2(-17, -22), INK, 2.0)                  # arms
	draw_line(Vector2(9, -30), Vector2(17, -22), INK, 2.0)
	draw_circle(Vector2(0, -42), 8, Color(1, 1, 1))                            # head
	draw_arc(Vector2(0, -42), 8, 0, TAU, 20, INK, 2.0)
	draw_line(Vector2(-4, -45), Vector2(-1, -42), INK, 1.5)                    # X eyes
	draw_line(Vector2(-1, -45), Vector2(-4, -42), INK, 1.5)
	draw_line(Vector2(1, -45), Vector2(4, -42), INK, 1.5)
	draw_line(Vector2(4, -45), Vector2(1, -42), INK, 1.5)
	draw_set_transform(Vector2.ZERO)
	if damage_taken > 0:
		draw_string(_font, Vector2(-20, -40), str(damage_taken), HORIZONTAL_ALIGNMENT_CENTER, 40, 14, INK)
