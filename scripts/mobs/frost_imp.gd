extends PlaceholderMob
class_name FrostImp
## Placeholder ice mob: keeps its distance and throws an ice shard. Each hit freezes one of Player B's cards.

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 10
const PLACEHOLDER_SPEED := 75.0
const PLACEHOLDER_KEEP_DISTANCE := 220.0
const PLACEHOLDER_SHOT_SPEED := 320.0
const PLACEHOLDER_SHOT_DAMAGE := Damage.SCRATCH

func _init() -> void:
	super()
	mob_id = "frost_imp"
	max_health = PLACEHOLDER_HEALTH
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 1.6
	color = Color(0.75, 0.9, 1.0)
	bubble_text = "BRRR!"
	bubble_at = 2.0
	events = {"shoot": 2.1}
	windups = {2.0: PLACEHOLDER_WINDUP}       # before the shot

func _on_event(e: String) -> void:
	if e == "shoot" and target and not target.dead:
		var s := shoot("", global_position + Vector2(0, -size), PLACEHOLDER_SHOT_SPEED, PLACEHOLDER_SHOT_DAMAGE, 0.0)
		s.element = "ice"

func _draw_mark(c: Vector2, r: float) -> void:
	var s := r / 22.0
	for k in 3:
		var d := Vector2.from_angle(k * PI / 3.0) * 12.0 * s
		draw_line(c - d, c + d, Color(0.25, 0.5, 0.85), 3.0)
