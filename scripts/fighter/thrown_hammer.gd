extends Node2D
class_name ThrownHammer
## Lancio del martello: the hammer flies straight, hurting each enemy on its path once, and stops at walls.
## Then: with Richiamo (passive) it flies back to the fighter, hurting enemies again on the way;
## without it, it lies there until she walks over it.

signal landed

const PICKUP_RADIUS := 34.0
const HIT_RADIUS := 30.0

var hammer: Hammer
var fighter: Fighter
var direction := Vector2.RIGHT
var returning := false
var lying := false
var _travel_left := Hammer.PLACEHOLDER_THROW_DISTANCE
var _hit := {}
var _spin := 0.0

func _ready() -> void:
	z_index = 2

func _physics_process(delta: float) -> void:
	if not is_instance_valid(fighter) or not is_instance_valid(hammer):
		queue_free()
		return
	_spin += delta * 18.0
	if lying:
		if not fighter.dead and fighter.global_position.distance_to(global_position) <= PICKUP_RADIUS:
			hammer.catch()
		return
	if returning:
		var to := fighter.global_position - global_position
		var step := Hammer.PLACEHOLDER_THROW_SPEED * delta
		if to.length() <= maxf(step, PICKUP_RADIUS):
			hammer.catch()
			return
		position += to.normalized() * step
		_hit_enemies()
	else:
		var step := minf(Hammer.PLACEHOLDER_THROW_SPEED * delta, _travel_left)
		var to := global_position + direction * step
		var q := PhysicsRayQueryParameters2D.create(global_position, to, Fighter.LAYER_TALL)   # flies over desks
		var wall := get_world_2d().direct_space_state.intersect_ray(q)
		if not wall.is_empty():
			to = wall.position - direction * 6.0
			_travel_left = 0.0
		else:
			_travel_left -= step
		global_position = to
		_hit_enemies()
		if _travel_left <= 0.0:
			_land()
	queue_redraw()

func _hit_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and e.has_method("take_damage") and not _hit.has(e) \
				and e.global_position.distance_to(global_position) <= HIT_RADIUS + Mob.pad_of(e):
			_hit[e] = true
			# Way out: Lancio del martello's level; way back: Richiamo's level.
			e.take_damage(fighter.level_damage("richiamo" if returning else "lancio_martello",
				fighter.attack_damage * Hammer.PLACEHOLDER_THROW_DAMAGE * fighter.next_hit_multiplier))
			fighter.next_hit_multiplier = 1

func _land() -> void:
	landed.emit()
	if hammer.quake:
		QuakeRing.spawn(get_parent(), global_position, fighter.level_damage("terremoto", QuakeRing.PLACEHOLDER_DAMAGE))
	if "richiamo" in fighter.passives:
		returning = true
		_hit = {}
	else:
		lying = true
		queue_redraw()
	fighter.use_hammer_upgrades()         # the throw is one of their hits

func _draw() -> void:
	Hammer.draw_hammer(self, Vector2.ZERO, 0.0 if lying else _spin, 0.8)
