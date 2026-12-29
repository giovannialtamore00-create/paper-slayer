extends PlaceholderMob
class_name EmberImp
## Placeholder fire mob: keeps its distance and spits a fireball. A hit sets Player B's whole hand burning.

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 10
const PLACEHOLDER_SPEED := 75.0
const PLACEHOLDER_KEEP_DISTANCE := 220.0
const PLACEHOLDER_SHOT_SPEED := 280.0
const PLACEHOLDER_SHOT_DAMAGE := Damage.SCRATCH

func _init() -> void:
	super()
	mob_id = "ember_imp"
	max_health = PLACEHOLDER_HEALTH
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 1.6
	color = Color(0.97, 0.62, 0.3)
	bubble_text = "FWOOSH!"
	bubble_at = 2.0
	events = {"shoot": 2.1}
	windups = {2.0: PLACEHOLDER_WINDUP}       # before the shot

func _on_event(e: String) -> void:
	if e == "shoot" and target and not target.dead:
		var s := shoot("", global_position + Vector2(0, -size), PLACEHOLDER_SHOT_SPEED, PLACEHOLDER_SHOT_DAMAGE, 0.0)
		s.element = "fire"

func _draw_mark(c: Vector2, r: float) -> void:
	var s := r / 22.0
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -14) * s, c + Vector2(9, 4) * s, c + Vector2(0, 11) * s,
		c + Vector2(-9, 4) * s]), Color(0.9, 0.2, 0.08))
	draw_circle(c + Vector2(0, 4) * s, 4 * s, Color(1, 0.85, 0.3))
