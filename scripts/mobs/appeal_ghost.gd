extends Mob
class_name AppealGhost
## Law: a bored see-through lawyer. Floats at a distance, swings the briefcase open and throws 3 legal
## papers. The first time it is beaten it comes back once at half health. "I appeal..."

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 5
const PLACEHOLDER_SPEED := 60.0
const PLACEHOLDER_KEEP_DISTANCE := 230.0
const PLACEHOLDER_PAPER_SPEED := 250.0
const PLACEHOLDER_PAPER_DAMAGE := Damage.SCRATCH
const PLACEHOLDER_PAPER_SPREAD_DEG := 18.0
const PLACEHOLDER_APPEAL_TIME := 1.0       # s faded out before coming back
const PAPER_FROM := Vector2(30, -49)       # briefcase, baked sketch px from the shadow

var appealed := false
var _appeal_left := 0.0

func _init() -> void:
	super()
	mob_id = "appeal_ghost"
	max_health = PLACEHOLDER_HEALTH
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 1.2                        # sketch: floats over 0-30 %
	idle_range = Vector2(0.0, 1.2)
	art_scale = 0.66
	bubble_text = "I appeal..."
	bubble_at = 1.2                         # sketch: bubble pops at 30 %
	events = {"throw": 1.64}                # sketch: papers fly at 41 %
	windups = {1.52: PLACEHOLDER_WINDUP}       # briefcase swung back

func can_be_hit() -> bool:
	return _appeal_left <= 0.0

func _on_event(e: String) -> void:
	if e == "throw" and target and not target.dead and _appeal_left <= 0.0:
		for i in 3:
			shoot("legal_paper", art_point(PAPER_FROM), PLACEHOLDER_PAPER_SPEED, PLACEHOLDER_PAPER_DAMAGE, 0.0,
				deg_to_rad(PLACEHOLDER_PAPER_SPREAD_DEG) * (i - 1), 8.0, 1.3)

func _on_zero_health() -> void:
	if appealed or executed:                 # Sentenza: no appeal
		super()
		return
	appealed = true                          # "I appeal": fades out, comes back at half health
	_appeal_left = PLACEHOLDER_APPEAL_TIME
	health = ceili(max_health * 0.5)
	bubble.say(bubble_text)

func _physics_process(delta: float) -> void:
	if _appeal_left > 0.0:
		_appeal_left = maxf(_appeal_left - delta, 0.0)
		modulate.a = 0.25 if _appeal_left > 0.0 else 1.0
		return
	super(delta)
