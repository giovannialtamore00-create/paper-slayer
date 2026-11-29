extends Node2D
class_name DirtClod
## The Lombrichi's dirt clod: flies in an arc to a spot on the floor (a shadow shows where) and hurts the
## fighter if she still stands there when it lands.

const ARC_HEIGHT := 70.0                   # px

var target: Fighter
var from := Vector2.ZERO
var time := 0.5
var damage := 1
var radius := 30.0
var sprite: Sprite2D
var _t := 0.0

## Lands on `to` after `seconds`, coming from `start` (floor positions).
func setup(fighter: Fighter, start: Vector2, to: Vector2, seconds: float, dmg: int, hit_radius: float) -> void:
	target = fighter
	from = start
	position = to
	time = seconds
	damage = dmg
	radius = hit_radius

func _ready() -> void:
	z_index = 5
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/mobs/dirt_clod/frame_00.png")
	sprite.scale = Vector2.ONE * 1.6
	sprite.position = from - position
	add_child(sprite)

func _physics_process(delta: float) -> void:
	_t += delta
	var u := clampf(_t / time, 0.0, 1.0)
	sprite.position = (from - position) * (1.0 - u) + Vector2(0, -ARC_HEIGHT * 4.0 * u * (1.0 - u))
	sprite.rotation += delta * 9.0
	if u >= 1.0:
		if target and is_instance_valid(target) and not target.dead and target.global_position.distance_to(global_position) <= radius:
			target.take_damage(damage)
		Follower.hurt_near(get_tree(), global_position, radius, damage)
		queue_free()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, radius, Color(0.35, 0.32, 0.27, 0.22))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 28, Color(0.35, 0.32, 0.27, 0.6), 2.0)
	draw_set_transform(Vector2.ZERO)
