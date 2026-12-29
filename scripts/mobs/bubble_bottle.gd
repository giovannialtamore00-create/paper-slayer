extends Mob
class_name BubbleBottle
## Kindergarten K05, Flacone delle Bolle: breathes in, then blows 3 big slow soap bubbles toward the fighter
## (SoapBubble: a touch traps her, an attack or a dash pops it). "PLOP PLOP!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 10
const PLACEHOLDER_SPEED := 55.0
const PLACEHOLDER_KEEP_DISTANCE := 220.0
const PLACEHOLDER_SPREAD := 0.35           # rad between the 3 bubbles
const WAND := Vector2(40, -50)             # bubble wand, baked sketch px from the anchor

var blown := 0

func _init() -> void:
	super()
	mob_id = "bubble_bottle"
	max_health = act2_health(PLACEHOLDER_HEALTH)
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 0.72
	idle_range = Vector2(0.0, 0.7)
	art_scale = 0.8
	bubble_text = "PLOP PLOP!"
	bubble_at = 1.76                        # sketch: bubble pops at 44 %
	events = {"blow1": 1.5, "blow2": 1.75, "blow3": 2.0}   # sketch: the bubbles leave 0.25 s apart
	windups = {1.4: PLACEHOLDER_WINDUP}       # breathed in

func _on_event(e: String) -> void:
	if not e.begins_with("blow") or target == null or target.dead:
		return
	var from := art_point(WAND)
	var b := SoapBubble.new()
	b.setup(target, (target.global_position - from).normalized().rotated((int(e.right(1)) - 2) * PLACEHOLDER_SPREAD), self)
	b.position = from
	_floor().add_child(b)
	blown += 1
