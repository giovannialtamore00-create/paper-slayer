extends CharacterBody2D
class_name MiniBust
## A mini-bust summoned by the Emperor Bust: runs at the fighter, hurts on touch and vanishes.
## One hit kills it. Not part of the room's mob list (the room unlocks without beating them).

signal smashed

const PLACEHOLDER_SPEED := 170.0
const PLACEHOLDER_DAMAGE := Damage.SCRATCH
const PLACEHOLDER_PUSH := 260.0
const PLACEHOLDER_LIFETIME := 6.0          # s, then it crumbles
const TOUCH_RADIUS := 22.0
const ANCHOR := Vector2(27, 93)            # feet in the baked still (meta.json)

var target: Fighter
var _life := PLACEHOLDER_LIFETIME
var _t := 0.0
var frozen_left := 0.0
var strike_left := 0.0
var _followers_hit := {}                 # followers it already ran into
var scare_left := 0.0                      # s (Ruggito): runs away, does not hurt
var sprite: Sprite2D

func _init() -> void:
	collision_layer = 0
	collision_mask = 1 | 2
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	z_index = 1

func _ready() -> void:
	add_to_group("enemies")
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 8.0
	shape.shape = c
	add_child(shape)
	if target:
		add_collision_exception_with(target)
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/mobs/mini_bust/frame_00.png")
	sprite.centered = false
	sprite.offset = -ANCHOR
	sprite.scale = Vector2.ONE * 0.36
	add_child(sprite)

func take_damage(_amount: float) -> void:
	if not is_queued_for_deletion():
		smashed.emit()
		if get_parent():
			var from := global_position - target.global_position if is_instance_valid(target) else Vector2.ZERO
			HitScraps.spawn(get_parent(), global_position + Vector2(0, -16), from.normalized())
	queue_free()

## Ordine / Campanella: stands still. Sciopero: runs around but does not hurt.
func freeze(seconds: float) -> void:
	frozen_left = maxf(frozen_left, seconds)

func strike(seconds: float) -> void:
	strike_left = maxf(strike_left, seconds)

func scare(seconds: float) -> void:
	scare_left = maxf(scare_left, seconds)

func _physics_process(delta: float) -> void:
	_t += delta
	scare_left = maxf(scare_left - delta, 0.0)
	_life -= delta
	strike_left = maxf(strike_left - delta, 0.0)
	modulate = Color(0.55, 0.78, 1.0) if frozen_left > 0.0 else (Color(0.72, 0.72, 0.72) if strike_left > 0.0 else Color.WHITE)
	if frozen_left > 0.0:
		frozen_left = maxf(frozen_left - delta, 0.0)
		return
	sprite.position.y = -absf(sin(_t * 16.0)) * 3.0      # quick little running bob
	if _life <= 0.0 or target == null or target.dead:
		queue_free()
		return
	var to := target.global_position - global_position
	if absf(to.x) > 2.0:
		sprite.scale.x = absf(sprite.scale.x) * signf(to.x)
	if scare_left > 0.0:
		velocity = -to.normalized() * PLACEHOLDER_SPEED
		move_and_slide()
		return
	if strike_left <= 0.0:
		Follower.hurt_near(get_tree(), global_position, TOUCH_RADIUS, PLACEHOLDER_DAMAGE, _followers_hit)
	if to.length() <= TOUCH_RADIUS and strike_left <= 0.0:
		target.take_damage(PLACEHOLDER_DAMAGE)
		target.knockback(to.normalized() * PLACEHOLDER_PUSH)
		queue_free()
		return
	velocity = to.normalized() * PLACEHOLDER_SPEED
	move_and_slide()
