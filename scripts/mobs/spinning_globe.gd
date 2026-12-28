extends Mob
class_name SpinningGlobe
## History: a classroom globe. Spins faster and faster, wobbles toward the fighter and flings 3
## continent chunks. "THE WORLD IS FLAT!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 8
const PLACEHOLDER_SPEED := 110.0           # while wobbling
const PLACEHOLDER_KEEP_DISTANCE := 120.0
const PLACEHOLDER_CHUNK_SPEED := 280.0
const PLACEHOLDER_CHUNK_DAMAGE := Damage.SCRATCH
const PLACEHOLDER_CHUNK_SPREAD_DEG := 22.0
## Loop times (sketch "move"): stands 0-1.2 s, wobbles closer 1.2-2.2 s, chunks fly at 1.88 s.
const WOBBLE_FROM := 1.2
const CHUNK_FROM := Vector2(0, -65)        # middle of the ball, baked sketch px from the stand

var flings := 0

func _init() -> void:
	super()
	mob_id = "spinning_globe"
	max_health = PLACEHOLDER_HEALTH
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 2.2
	idle_range = Vector2(0.0, 1.2)
	art_scale = 0.5
	bubble_text = "THE WORLD IS FLAT!"
	bubble_at = 1.28                        # sketch: bubble pops at 32 %
	events = {"fling": 1.88}                # sketch: chunks fly at 47 %
	windups = {1.16: PLACEHOLDER_WINDUP}       # spinning, before the wobble

func _velocity() -> Vector2:
	return super() if loop_t >= WOBBLE_FROM else Vector2.ZERO

func _on_event(e: String) -> void:
	if e == "fling" and target and not target.dead:
		flings += 1
		for i in 3:
			shoot("continent_chunk", art_point(CHUNK_FROM), PLACEHOLDER_CHUNK_SPEED, PLACEHOLDER_CHUNK_DAMAGE, 0.0,
				deg_to_rad(PLACEHOLDER_CHUNK_SPREAD_DEG) * (i - 1), 7.0, 1.0)
