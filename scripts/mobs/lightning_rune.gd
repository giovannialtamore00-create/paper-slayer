extends Node2D
class_name LightningRune
## Book Golem spell: an ink rune circle drawn on the floor; after a moment lightning strikes it and hurts
## the fighter if they are still inside.

const PLACEHOLDER_WARN_TIME := 1.0            # s between the circle appearing and the strike
const PLACEHOLDER_RADIUS := 52.0
const PLACEHOLDER_DAMAGE := Damage.SMALL
const FLASH_TIME := 0.25                      # s the bolt stays on screen
const BLUE := Color(0.23, 0.56, 0.88)

var target: Fighter
var t := 0.0
var struck := false
var hit := false

func _ready() -> void:
	z_index = 0

func _physics_process(delta: float) -> void:
	t += delta
	if not struck and t >= PLACEHOLDER_WARN_TIME:
		struck = true
		Follower.hurt_near(get_tree(), global_position, PLACEHOLDER_RADIUS, PLACEHOLDER_DAMAGE)
		z_index = 5
		if is_instance_valid(target) and not target.dead and target.global_position.distance_to(global_position) <= PLACEHOLDER_RADIUS:
			hit = true
			target.take_damage(PLACEHOLDER_DAMAGE)
	if t >= PLACEHOLDER_WARN_TIME + FLASH_TIME:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var k := clampf(t / PLACEHOLDER_WARN_TIME, 0.0, 1.0)
	draw_circle(Vector2.ZERO, PLACEHOLDER_RADIUS, Color(BLUE, 0.08 + 0.12 * k))
	draw_arc(Vector2.ZERO, PLACEHOLDER_RADIUS, -PI * 0.5, -PI * 0.5 + TAU * k, 48, BLUE, 2.5)
	draw_arc(Vector2.ZERO, PLACEHOLDER_RADIUS * 0.6, 0, TAU, 32, Color(BLUE, 0.6 * k), 1.6)
	for i in 4:
		var a := TAU * i / 4 + t
		draw_line(Vector2.from_angle(a) * PLACEHOLDER_RADIUS * 0.6, Vector2.from_angle(a) * PLACEHOLDER_RADIUS * 0.95, Color(BLUE, k), 1.6)
	if struck:
		var pts := PackedVector2Array()
		var y := -260.0
		while y < 0.0:
			pts.append(Vector2(randf_range(-12, 12), y))
			y += 30.0
		pts.append(Vector2.ZERO)
		draw_polyline(pts, Color(0.75, 0.9, 1.0), 9.0)
		draw_polyline(pts, BLUE, 3.0)
		draw_circle(Vector2.ZERO, PLACEHOLDER_RADIUS * 0.7, Color(0.75, 0.9, 1.0, 0.5))
