extends MobShot
class_name GolemFireball
## The Book Golem's fireball: a fire hit (Player B's whole hand starts burning). It is in group "enemies" with
## take_damage, so a snip (or any attack) that touches it sends it back at the golem as fire damage.

const PLACEHOLDER_RETURN_SPEED := 430.0
const PLACEHOLDER_RETURN_RANGE := 1400.0      # px a sent-back fireball flies
const PLACEHOLDER_RETURN_DAMAGE := 2          # fire damage (the golem takes it doubled)
const RETURN_HIT_RADIUS := 44.0               # px from a golem's ground point

var caster: Node2D
var reflected := false

func _ready() -> void:
	add_to_group("enemies")

## Hit by the fighter: flies back at the golem that cast it.
func take_damage(_amount: float) -> void:
	if reflected:
		return
	reflected = true
	remove_from_group("enemies")
	var aim := caster.global_position if is_instance_valid(caster) else global_position - velocity
	velocity = (aim - global_position).normalized() * PLACEHOLDER_RETURN_SPEED
	travelled = 0.0

func _physics_process(delta: float) -> void:
	if not reflected:
		super(delta)
		return
	position += velocity * delta
	travelled += velocity.length() * delta
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and e.has_method("take_fire_damage") and e.global_position.distance_to(global_position) <= RETURN_HIT_RADIUS:
			e.take_fire_damage(PLACEHOLDER_RETURN_DAMAGE)
			queue_free()
			return
	var view := get_parent() as FloorView
	if travelled >= PLACEHOLDER_RETURN_RANGE or (view and not view.floor_tiles.has(FloorView.tile_at(position))):
		queue_free()
	queue_redraw()

func _draw() -> void:
	super()
	if reflected:                             # sent back: a white pen ring around it
		draw_arc(Vector2.ZERO, 14, 0, TAU, 20, Color(1, 1, 1, 0.9), 2.5)
