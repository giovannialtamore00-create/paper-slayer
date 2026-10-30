extends Node2D
class_name MobShot
## A mob's projectile (OBJECTION word, legal paper): flies straight, hits the fighter (damage + push),
## vanishes on a wall or after its range. Flies over furniture.

const PLACEHOLDER_RANGE := 520.0          # px
const HIT_RADIUS := 24.0                  # px from the fighter's centre

var velocity := Vector2.ZERO
var damage := 1
var push := 0.0
var spin := 0.0                           # rad/s
var target: Fighter
var travelled := 0.0
var sprite: Sprite2D

func setup(art_id: String, vel: Vector2, dmg: int, push_speed: float, fighter: Fighter, spin_speed := 0.0, art_scale := 1.0) -> void:
	velocity = vel
	damage = dmg
	push = push_speed
	target = fighter
	spin = spin_speed
	z_index = 5
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/mobs/%s/frame_00.png" % art_id)
	sprite.scale = Vector2.ONE * art_scale
	sprite.flip_h = vel.x < 0.0 and spin == 0.0
	add_child(sprite)

func _physics_process(delta: float) -> void:
	position += velocity * delta
	travelled += velocity.length() * delta
	sprite.rotation += spin * delta
	if target and not target.dead and global_position.distance_to(target.global_position) <= HIT_RADIUS:
		target.take_damage(damage)
		if push > 0.0:
			target.knockback(velocity.normalized() * push)
		queue_free()
		return
	var view := get_parent() as FloorView
	if travelled >= PLACEHOLDER_RANGE or (view and not view.floor_tiles.has(FloorView.tile_at(position))):
		queue_free()
