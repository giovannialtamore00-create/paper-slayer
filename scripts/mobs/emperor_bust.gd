extends Mob
class_name EmperorBust
## History: a smug marble bust on chicken legs. Struts slowly, puffs its chest and summons 2
## mini-busts in a puff of smoke that run at the fighter. Very tanky. "KNEEL, PEASANT!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 18
const PLACEHOLDER_SPEED := 40.0
const PLACEHOLDER_KEEP_DISTANCE := 160.0
const PLACEHOLDER_MAX_MINIS := 4           # alive at once
const SMOKE_AT := [Vector2(30, -1), Vector2(38, -28)]   # summon puffs, baked sketch px from the feet

var minis: Array[MiniBust] = []

func _init() -> void:
	super()
	mob_id = "emperor_bust"
	knock_weight = PLACEHOLDER_HEAVY_KNOCK
	max_health = PLACEHOLDER_HEALTH
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 1.4                        # sketch: struts 0-35 %
	idle_range = Vector2(0.0, 1.4)
	art_scale = 0.66
	bubble_text = "KNEEL, PEASANT!"
	bubble_at = 1.52                        # sketch: bubble pops at 38 %
	events = {"summon": 1.72}               # sketch: smoke puffs at 43 %
	windups = {1.56: PLACEHOLDER_WINDUP}       # chest puffed

func _on_event(e: String) -> void:
	if e != "summon" or target == null or target.dead:
		return
	alive_minis()
	for p in SMOKE_AT:
		if minis.size() >= PLACEHOLDER_MAX_MINIS:
			return
		var m := MiniBust.new()
		m.target = target
		m.position = art_point(p)
		minis.append(m)
		_floor().add_child(m)

## Mini-busts still running around (drops the ones already gone).
func alive_minis() -> Array[MiniBust]:
	minis.assign(minis.filter(func(m): return is_instance_valid(m) and not m.is_queued_for_deletion()))
	return minis

func _on_zero_health() -> void:
	for m in alive_minis():
		m.queue_free()                       # the little ones run off with their emperor
	super()
