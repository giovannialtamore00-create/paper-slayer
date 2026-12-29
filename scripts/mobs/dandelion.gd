extends Mob
class_name Dandelion
## Kindergarten K11, Soffione: breathes in and blows a wide fan of slowly drifting seeds (small damage each).
## A seed that lands on grass stays there and sprouts a mini soffione after a while, at most 2 per Soffione
## (seeds on the ground can be cut away first). Minis are smaller, weaker, and their seeds never sprout.
## "ESPRIMI UN DESIDERIO!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 9
const PLACEHOLDER_SPEED := 40.0
const PLACEHOLDER_KEEP_DISTANCE := 190.0
const PLACEHOLDER_SEEDS := 5               # per blow
const PLACEHOLDER_FAN := 1.4               # rad, the whole fan
const PLACEHOLDER_SEED_SPEED := 110.0
const PLACEHOLDER_SEED_RANGE := 300.0
const PLACEHOLDER_SEED_DAMAGE := Damage.SCRATCH
const PLACEHOLDER_SPROUT_TIME := 10.0      # s a seed lies on grass before it sprouts
const PLACEHOLDER_MAX_SPROUTS := 2         # minis + seeds on the ground, per Soffione
const PLACEHOLDER_MINI_SCALE := 0.6
const PLACEHOLDER_MINI_HEALTH := 4
## Loop times (sketch "head" / "puff"): sways, breathes in 0.72-1.28 s, blows at 1.52 s, fluff grows back.
const BLOW_AT := 1.52
const HEAD := Vector2(0, -70)              # middle of the flower head, baked sketch px from the anchor

var is_mini := false
var blows := 0
var sprouts: Array = []                    # its living minis
var seeds_down: Array = []                 # its seeds lying on grass

func _init() -> void:
	super()
	mob_id = "dandelion"
	max_health = act2_health(PLACEHOLDER_HEALTH)
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 0.7
	idle_range = Vector2(0.0, 0.7)
	art_scale = 0.8
	bubble_text = "ESPRIMI UN DESIDERIO!"
	bubble_at = 1.76                        # sketch: bubble pops at 44 %
	events = {"blow": BLOW_AT}
	windups = {1.36: PLACEHOLDER_WINDUP}       # breathed in

func _ready() -> void:
	if is_mini:
		max_health = act2_health(PLACEHOLDER_MINI_HEALTH)
		art_scale *= PLACEHOLDER_MINI_SCALE
	super()

## Minis and seeds on the ground it has now.
func sprout_count() -> int:
	sprouts = sprouts.filter(func(m): return is_instance_valid(m) and m.health > 0 and not m.is_queued_for_deletion())
	seeds_down = seeds_down.filter(func(s): return is_instance_valid(s) and not s.is_queued_for_deletion())
	return sprouts.size() + seeds_down.size()

func can_sprout() -> bool:
	return not is_mini and health > 0 and sprout_count() < PLACEHOLDER_MAX_SPROUTS

func _on_event(e: String) -> void:
	if e != "blow" or target == null or target.dead:
		return
	blows += 1
	var from := art_point(HEAD)
	var aim := (target.global_position - from).angle()
	for k in PLACEHOLDER_SEEDS:
		var s := DandelionSeed.new()
		var off := PLACEHOLDER_FAN * (float(k) / (PLACEHOLDER_SEEDS - 1) - 0.5)
		s.setup(self, target, Vector2.from_angle(aim + off) * PLACEHOLDER_SEED_SPEED, act2_damage(PLACEHOLDER_SEED_DAMAGE), k)
		s.position = from
		_floor().add_child(s)

## A seed of this Soffione sprouted at `spot`: a mini joins the fight (and the room's mobs).
func grow_mini(spot: Vector2) -> Dandelion:
	var mini := Dandelion.new()
	mini.is_mini = true
	mini.position = spot
	var view := _floor() as FloorView
	if view and room_id != "":
		view.adopt_mob(mini, room_id)
	else:
		_floor().add_child(mini)
	if active:
		mini.activate(target)
	sprouts.append(mini)
	return mini
