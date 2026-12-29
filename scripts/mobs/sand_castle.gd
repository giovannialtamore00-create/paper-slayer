extends StaticBody2D
class_name SandCastle
## The Secchiello's sand castle: solid like a wall for the fighter and for mobs. Any 2 hits break it (it is in
## group "enemies" with take_damage, so everything that hits enemies hits it). Stays until the floor is rebuilt.

signal crumbled

const PLACEHOLDER_HITS := 2                # hits to break it
const RADIUS := 20.0                       # px, its solid base
const ANCHOR := Vector2(24, 48.5)          # its base in the baked still (meta.json)

var hits_left := PLACEHOLDER_HITS
var sprite: Sprite2D
var _rise := 0.0

func _ready() -> void:
	add_to_group("enemies")
	z_index = 1
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = RADIUS
	shape.shape = c
	add_child(shape)
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/mobs/sand_castle/frame_00.png")
	sprite.centered = false
	sprite.offset = -ANCHOR
	sprite.scale = Vector2(1.1, 0.0)
	add_child(sprite)

func take_damage(_amount: float) -> void:
	if is_queued_for_deletion():
		return
	hits_left -= 1
	sprite.modulate = Color(1, 0.8, 0.8)
	if hits_left <= 0:
		crumbled.emit()
		queue_free()

func _physics_process(delta: float) -> void:
	if _rise < 1.0:                          # it rises out of the sand (sketch: 0.16 s)
		_rise = minf(_rise + delta / 0.16, 1.0)
		sprite.scale.y = 1.1 * _rise
