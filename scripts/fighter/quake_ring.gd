extends Node2D
class_name QuakeRing
## Terremoto: where the hammer lands (slam or throw), even on a miss, the paper folds and cracks.
## Hurts every enemy in the ring once and shoves it outward (walls stop it).

const PLACEHOLDER_RADIUS := 110.0
const PLACEHOLDER_DAMAGE := 2
const PLACEHOLDER_PUSH := 60.0            # px each enemy is shoved
const LIFE := 0.5
const INK := Color(0.17, 0.29, 0.54)

var hits := 0
var damage := PLACEHOLDER_DAMAGE     # with Terremoto's level bonus (set at spawn)
var _t := 0.0
var _cracks: Array[PackedVector2Array] = []

static func spawn(parent: Node, pos: Vector2, f: Fighter = null) -> QuakeRing:
	var r := QuakeRing.new()
	r.position = pos
	if f:
		r.damage = f.level_damage("terremoto", PLACEHOLDER_DAMAGE)
	parent.add_child(r)
	return r

func _ready() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Node2D and e.has_method("take_damage")):
			continue
		var to: Vector2 = e.global_position - global_position
		if to.length() > PLACEHOLDER_RADIUS:
			continue
		e.take_damage(damage)
		hits += 1
		if e is CharacterBody2D and is_instance_valid(e) and not e.is_queued_for_deletion():
			e.move_and_collide((to.normalized() if to != Vector2.ZERO else Vector2.DOWN) * PLACEHOLDER_PUSH)
	# Paper-fold cracks: zigzags out from the centre.
	for i in 7:
		var a := TAU * i / 7.0 + randf() * 0.4
		var line := PackedVector2Array([Vector2.ZERO])
		for k in range(1, 5):
			line.append(Vector2.from_angle(a + (0.25 if k % 2 else -0.25)) * PLACEHOLDER_RADIUS * k / 4.0)
		_cracks.append(line)

func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var a := 1.0 - _t / LIFE
	draw_arc(Vector2.ZERO, PLACEHOLDER_RADIUS * (0.5 + 0.5 * _t / LIFE), 0, TAU, 40, Color(INK, a), 2.0)
	for line in _cracks:
		draw_polyline(line, Color(INK, a), 1.6)
