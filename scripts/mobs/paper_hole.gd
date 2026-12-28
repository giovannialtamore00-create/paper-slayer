extends Mob
class_name PaperHole
## Law: a hole in the paper. Slides under the sheet toward the fighter (can't be cut while hidden),
## tears open wide and sucks the fighter in; the torn middle hurts. No speech bubble.

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 7
const PLACEHOLDER_SPEED := 70.0            # while visible and sliding
const PLACEHOLDER_HIDDEN_SPEED := 200.0    # under the sheet
const PLACEHOLDER_PULL_RADIUS := 170.0     # px
const PLACEHOLDER_PULL_SPEED := 130.0      # px/s toward the middle
const PLACEHOLDER_CORE_RADIUS := 30.0      # px: standing here hurts
const PLACEHOLDER_CORE_DAMAGE := Damage.SCRATCH
const PLACEHOLDER_CORE_TICK := 0.5         # s between core hits
## Loop times (sketch "open" keyframes): appears 0.2 s, slides to 1.4 s, sucks 1.6-2.32 s, closed by 2.88 s.
const SHOWN_FROM := 0.2
const SHOWN_UNTIL := 2.56
const SUCK_FROM := 1.6
const SUCK_UNTIL := 2.32
const HIDDEN_FROM := 2.88

var _core_tick := 0.0
var _follower_tick := 0.0                # the middle hurts followers in it on the same tick

func _init() -> void:
	super()
	mob_id = "paper_hole"
	knock_weight = 0.0                       # a hole in the paper does not get shoved
	max_health = PLACEHOLDER_HEALTH
	speed = PLACEHOLDER_SPEED
	walk_until = 1.4
	idle_range = Vector2(0.3, 1.3)
	art_scale = 0.9
	faces_target = false
	events = {"tear_open": SUCK_FROM}         # only for its sound (the pull runs in _physics_process)
	windups = {1.56: PLACEHOLDER_WINDUP}       # torn open, before the pull
	z_index = 0                            # in the paper, under the other mobs

func can_be_hit() -> bool:
	return not active or (loop_t >= SHOWN_FROM and loop_t < SHOWN_UNTIL)

func is_sucking() -> bool:
	return active and frozen_left <= 0.0 and not is_on_strike() and not is_scared() and loop_t >= SUCK_FROM and loop_t < SUCK_UNTIL

func _velocity() -> Vector2:
	var to := target.global_position - global_position
	if loop_t < SHOWN_FROM or loop_t >= HIDDEN_FROM:
		return to.normalized() * PLACEHOLDER_HIDDEN_SPEED if to.length() > 8.0 else Vector2.ZERO
	return super()

func _physics_process(delta: float) -> void:
	super(delta)
	_core_tick = maxf(_core_tick - delta, 0.0)
	_follower_tick = maxf(_follower_tick - delta, 0.0)
	if is_sucking() and _follower_tick <= 0.0 			and Follower.hurt_near(get_tree(), global_position, PLACEHOLDER_CORE_RADIUS, PLACEHOLDER_CORE_DAMAGE) > 0:
		_follower_tick = PLACEHOLDER_CORE_TICK
	if not is_sucking() or target == null or target.dead:
		return
	var to := global_position - target.global_position
	if to.length() <= PLACEHOLDER_PULL_RADIUS and to.length() > 2.0 and not target.floating:
		target.push(to.normalized() * minf(PLACEHOLDER_PULL_SPEED * delta, to.length()))
	if to.length() <= PLACEHOLDER_CORE_RADIUS and _core_tick <= 0.0:
		target.take_ground_hit(PLACEHOLDER_CORE_DAMAGE)
		_core_tick = PLACEHOLDER_CORE_TICK
