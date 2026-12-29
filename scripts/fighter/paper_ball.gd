extends Node2D
class_name PaperBall
## Palline di carta projectile: flies straight for `distance`, no arc. Stops at walls and at the first enemy it hits.

const SPEED := 760.0
const INK := Color(0.17, 0.29, 0.54)

var direction := Vector2.RIGHT
var distance := 200.0
var damage := 1.0
var fighter: Fighter
var travelled := 0.0
var pierce := false                 # Trapassanti: keeps flying, each enemy once
var burn := 0                       # Infuocate: burn damage per tick (0 = no)
var oily := false                   # Oliate
var _hit := {}                      # instance id -> true, for pierce

func _ready() -> void:
	z_index = 2

func _physics_process(delta: float) -> void:
	var step := minf(SPEED * delta, distance - travelled)
	var to := global_position + direction * step
	if MobShot.blocked(self, global_position, to):        # walls and tall furniture; flies over desks
		queue_free()
		return
	global_position = to
	travelled += step
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and e.has_method("take_damage") and Mob.shot_hits(e, global_position) \
				and not _hit.has(e.get_instance_id()):
			_hit[e.get_instance_id()] = true
			e.take_damage(damage)
			if burn > 0 and e.has_method("burn"):
				e.burn(burn)
			if oily and e.has_method("oil"):
				e.oil(direction)
			if is_instance_valid(fighter) and fighter.next_hit_multiplier != 1:
				fighter.next_hit_multiplier = 1
			if not pierce:
				queue_free()
				return
	if travelled >= distance:
		queue_free()
	queue_redraw()

func _draw() -> void:
	draw_ball(self, Vector2.ZERO, 8.0)

## Crumpled paper ball: white blob with a ballpoint outline and fold scribbles.
static func draw_ball(c: CanvasItem, at: Vector2, r: float) -> void:
	c.draw_circle(at, r, Color(0.98, 0.97, 0.93))
	c.draw_arc(at, r, 0, TAU, 16, INK, 1.5)
	c.draw_line(at + Vector2(-r * 0.5, -r * 0.2), at + Vector2(r * 0.3, r * 0.4), INK, 1.0)
	c.draw_line(at + Vector2(r * 0.1, -r * 0.6), at + Vector2(r * 0.5, 0), INK, 1.0)
