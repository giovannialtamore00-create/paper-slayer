extends Mob
class_name TornTeddy
## Kindergarten K03, Peluche Scucito: shuffles closer, opens its arms wide (the tell), then lunges. Caught =
## the fighter is held (can't walk, dash or roll) and squeezed again and again. She gets out by mashing her
## attack button, or when Player B plays any card. A dash avoids the lunge. Stuffing puffs out when hit.
## "ABBRACCIONE!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 12
const PLACEHOLDER_SPEED := 70.0
const PLACEHOLDER_KEEP_DISTANCE := 120.0
const PLACEHOLDER_LUNGE_SPEED := 470.0     # sketch: 150 px in 0.32 s
const PLACEHOLDER_CATCH_RADIUS := 34.0     # px between teddy and fighter
const PLACEHOLDER_SQUEEZE_DAMAGE := Damage.SCRATCH
const PLACEHOLDER_SQUEEZE_EVERY := 0.5     # s
const PLACEHOLDER_MASH_TO_ESCAPE := 5      # attack presses
const MASH_ACTION := "fighter_attack_1"    # slot 1: scissors / Pastellone
## Loop times (sketch "lunge"): walks 0-0.8 s, arms open to 1.68 s, lunges 1.68-2.0 s, hugs to 3.04 s.
const LUNGE_AT := 1.68
const LUNGE_UNTIL := 2.0
const HOLD_FRAME := 2.4                    # frame held while it hugs
const LET_GO := 3.04
const PUFF_TIME := 0.3

var holding := false
var mashes := 0
var squeezes := 0
var lunges := 0
var _dir := Vector2.ZERO
var _squeeze_left := 0.0
var _puff := 0.0

func _init() -> void:
	super()
	mob_id = "torn_teddy"
	max_health = act2_health(PLACEHOLDER_HEALTH)
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 0.8
	idle_range = Vector2(0.0, 0.8)
	art_scale = 0.8
	bubble_text = "ABBRACCIONE!"
	bubble_at = 1.76                        # sketch: bubble pops at 44 %
	events = {"lunge": LUNGE_AT, "stop": LUNGE_UNTIL}
	windups = {1.64: PLACEHOLDER_WINDUP}       # arms open

func is_lunging() -> bool:
	return _dir != Vector2.ZERO

func _on_event(e: String) -> void:
	if e == "lunge" and target and not target.dead:
		_dir = (target.global_position - global_position).normalized()
		lunges += 1
	elif e == "stop":
		_dir = Vector2.ZERO

func _velocity() -> Vector2:
	if holding:
		return Vector2.ZERO
	if is_lunging():
		return _dir * PLACEHOLDER_LUNGE_SPEED
	return super()

func _physics_process(delta: float) -> void:
	_puff = maxf(_puff - delta, 0.0)
	super(delta)
	if not active:
		return
	if holding:
		if frozen_left > 0.0 or is_on_strike() or is_scared() or target == null or target.dead \
				or global_position.distance_to(target.global_position) > PLACEHOLDER_CATCH_RADIUS * 2.0:
			_release()
			return
		if FighterInput.pressed(MASH_ACTION):
			mashes += 1
			if mashes >= PLACEHOLDER_MASH_TO_ESCAPE:
				_release()
				return
		_squeeze_left -= delta
		if _squeeze_left <= 0.0:
			_squeeze_left += PLACEHOLDER_SQUEEZE_EVERY
			squeezes += 1
			target.take_damage(act2_damage(PLACEHOLDER_SQUEEZE_DAMAGE))
		return
	if frozen_left > 0.0 or not is_lunging():
		return
	if get_slide_collision_count() > 0:
		_dir = Vector2.ZERO
	elif not is_on_strike() and target and not target.dead and not target.rooted and not target.is_dashing() \
			and not target.is_rolling() and global_position.distance_to(target.global_position) <= PLACEHOLDER_CATCH_RADIUS:
		_catch()

func _catch() -> void:
	holding = true
	mashes = 0
	_squeeze_left = PLACEHOLDER_SQUEEZE_EVERY
	_dir = Vector2.ZERO
	target.rooted = true
	loop_hold = true
	loop_t = HOLD_FRAME
	var deck = target.get_parent().get("deck") if target.get_parent() else null     # Player B's deck (main.gd)
	if deck and not deck.card_played.is_connected(_on_card_played):
		deck.card_played.connect(_on_card_played)

func _on_card_played(_id: String) -> void:
	if holding:
		_release()

func _release() -> void:
	holding = false
	loop_hold = false
	loop_t = LET_GO
	if target and is_instance_valid(target):
		target.rooted = false

func _exit_tree() -> void:
	if holding and target and is_instance_valid(target):
		target.rooted = false

func take_damage(amount: float) -> void:
	var before := health
	super(amount)
	if health < before:
		_puff = PUFF_TIME

func _draw() -> void:
	if _puff > 0.0:                         # stuffing out of the torn seam
		var k := 1.0 - _puff / PUFF_TIME
		for a in [-2.4, -1.5, -0.7]:
			var p := Vector2(0, -34) + Vector2.from_angle(a) * (16.0 + 26.0 * k)
			draw_circle(p, 7.0 - 3.0 * k, Color(1, 1, 1, 1.0 - k))
			draw_arc(p, 7.0 - 3.0 * k, 0, TAU, 12, Color(INK, 1.0 - k), 1.5)
	super()
