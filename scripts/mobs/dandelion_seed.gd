extends Node2D
class_name DandelionSeed
## A Soffione's seed: drifts slowly in a wavy line and hurts the fighter on touch. At the end of its flight it
## lands; on grass, if its Soffione may still sprout, it stays (it can be cut away: group "enemies") and grows
## into a mini soffione after a while. Its Soffione beaten -> the seed is gone too.

const HIT_RADIUS := 20.0                   # px from the fighter's centre
const SWAY := 26.0                         # px/s sideways, back and forth
const INK := Color(0.13, 0.23, 0.55)

var mother: Dandelion
var target: Fighter
var velocity := Vector2.ZERO
var damage := 1
var travelled := 0.0
var landed := false
var sprout_left := 0.0
var sprite: Sprite2D
var _t := 0.0

func setup(from_mob: Dandelion, fighter: Fighter, vel: Vector2, dmg: int, index: int) -> void:
	mother = from_mob
	target = fighter
	velocity = vel
	damage = dmg
	_t = index * 0.7                        # the seeds of one blow do not sway together

func _ready() -> void:
	z_index = 5
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/mobs/seed/frame_00.png")
	sprite.scale = Vector2.ONE * 1.5
	add_child(sprite)

## A seed on the ground can be cut away.
func take_damage(_amount: float) -> void:
	if landed and not is_queued_for_deletion():
		queue_free()

func _mother_alive() -> bool:
	return mother != null and is_instance_valid(mother) and mother.health > 0 and not mother.is_queued_for_deletion()

func _physics_process(delta: float) -> void:
	_t += delta
	if landed:
		if not _mother_alive():
			queue_free()
			return
		sprout_left -= delta
		queue_redraw()
		if sprout_left <= 0.0:
			mother.seeds_down.erase(self)
			mother.grow_mini(position)
			queue_free()
		return
	var side := velocity.normalized().orthogonal() * cos(_t * 3.0) * SWAY
	position += (velocity + side) * delta
	travelled += velocity.length() * delta
	sprite.rotation = sin(_t * 3.0) * 0.4
	var view := get_parent() as FloorView
	if view and not view.floor_tiles.has(FloorView.tile_at(position)):
		queue_free()
		return
	if target and is_instance_valid(target) and not target.dead and global_position.distance_to(target.global_position) <= HIT_RADIUS:
		target.take_damage(damage)
		queue_free()
		return
	for fo in Follower.all(get_tree()):     # a follower in the way takes the seed
		if global_position.distance_to(fo.global_position) <= HIT_RADIUS:
			fo.take_damage(damage)
			queue_free()
			return
	if travelled >= Dandelion.PLACEHOLDER_SEED_RANGE:
		_land(view)

func _land(view: FloorView) -> void:
	var t := FloorView.tile_at(position)
	if view == null or not _mother_alive() or not mother.can_sprout() or view.ground_at(t) != "grass" or not view.walkable.has(t):
		queue_free()
		return
	landed = true
	sprout_left = Dandelion.PLACEHOLDER_SPROUT_TIME
	mother.seeds_down.append(self)
	add_to_group("enemies")
	z_index = 0
	sprite.rotation = 0.0

## On the ground: a little mound, and a green shoot that grows until it sprouts.
func _draw() -> void:
	if not landed:
		return
	draw_arc(Vector2(0, 12), 9.0, PI, TAU, 10, INK, 1.5)
	var grown := 1.0 - clampf(sprout_left / Dandelion.PLACEHOLDER_SPROUT_TIME, 0.0, 1.0)
	draw_line(Vector2(0, 12), Vector2(0, 12 - 16.0 * grown), Color(0.25, 0.55, 0.3), 2.5)
