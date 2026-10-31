extends Node2D
class_name PageStorm
## Book Golem spell: a ring of sharp pages spreading out from him. Hurts the fighter once when it passes
## over them; a dash or roll goes through it unharmed.

const PLACEHOLDER_SPEED := 230.0              # px/s the ring grows
const PLACEHOLDER_START_RADIUS := 40.0
const PLACEHOLDER_MAX_RADIUS := 360.0
const PLACEHOLDER_BAND := 20.0                # px half-thickness that hurts
const PLACEHOLDER_DAMAGE := 2
const PAGES := 20
const INK := Color(0.13, 0.23, 0.55)

var target: Fighter
var radius := PLACEHOLDER_START_RADIUS
var hit := false

func _ready() -> void:
	z_index = 4

func _physics_process(delta: float) -> void:
	radius += PLACEHOLDER_SPEED * delta
	if not hit and is_instance_valid(target) and not target.dead and not target.is_dashing() and not target.is_rolling():
		if absf(target.global_position.distance_to(global_position) - radius) <= PLACEHOLDER_BAND:
			hit = true
			target.take_damage(PLACEHOLDER_DAMAGE)
	if radius >= PLACEHOLDER_MAX_RADIUS:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var fade := clampf((PLACEHOLDER_MAX_RADIUS - radius) / 80.0, 0.0, 1.0)
	draw_arc(Vector2.ZERO, radius, 0, TAU, 64, Color(0.42, 0.75, 1.0, 0.35 * fade), 6.0)
	for i in PAGES:
		var a := TAU * i / PAGES + radius * 0.01
		var p := Vector2.from_angle(a) * radius
		var x := Transform2D(a + radius * 0.03, p)
		var pts := PackedVector2Array([x * Vector2(-9, -6), x * Vector2(9, -6), x * Vector2(9, 6), x * Vector2(-9, 6), x * Vector2(-9, -6)])
		draw_colored_polygon(pts, Color(1, 0.99, 0.96, fade))
		draw_polyline(pts, Color(INK, fade), 1.6)
		draw_line(x * Vector2(-5, -1), x * Vector2(5, -1), Color(0.43, 0.48, 0.6, fade), 1.0)
