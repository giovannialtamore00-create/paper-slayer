extends Mob
class_name Snail
## Kindergarten K10, Lumaca: very slow, leaves a slippery slime trail. It hides in its shell, the shell spins
## across the floor toward the fighter, bounces off walls twice and it pops out again. Hitting the hidden shell
## does no damage: it knocks the shell away like a puck, and the puck hurts the other mobs it runs into.
## "CON CALMA..."

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 14
const PLACEHOLDER_SPEED := 22.0            # very slow
const PLACEHOLDER_SHELL_SPEED := 420.0     # px/s while it spins
const PLACEHOLDER_SHELL_DAMAGE := Damage.SMALL
const PLACEHOLDER_SHELL_PUSH := 380.0
const PLACEHOLDER_SHELL_RADIUS := 34.0     # px between shell and fighter
const PLACEHOLDER_BOUNCES := 2             # walls it bounces off before it stops
const PLACEHOLDER_PUCK_SPEED := 520.0      # px/s after the fighter hits the shell
const PLACEHOLDER_PUCK_TIME := 0.9         # s it slides as a puck
const PLACEHOLDER_PUCK_DAMAGE := Damage.MEDIUM   # to every other mob it runs into, once per slide
const PLACEHOLDER_PUCK_RADIUS := 38.0      # px between shell and mob
const PLACEHOLDER_SLIME_GAP := 30.0        # px crawled between two slime blobs
## Loop times (sketch "body" / "spin" / "travel"): crawls 0-1.2 s, hidden from 1.36 s, the shell spins
## 1.44-2.64 s, out again at 2.88 s.
const HIDE_AT := 1.36
const SPIN_AT := 1.44
const STOP_AT := 2.64
const OUT_AT := 2.88
const PUCK_FRAME := 2.0                    # frame held while it slides as a puck (spinning shell)

var spins := 0
var bounces := 0
var puck_hits := 0                         # mobs hurt by this snail as a puck
var _dir := Vector2.ZERO                   # the shell's direction while it spins
var _hit := false
var _followers_hit := {}                 # followers this slide already hurt
var _puck_dir := Vector2.ZERO
var _puck_left := 0.0
var _puck_hit := {}
var _since_slime := 0.0
var _last_pos := Vector2.INF

func _init() -> void:
	super()
	mob_id = "snail"
	max_health = act2_health(PLACEHOLDER_HEALTH)
	speed = PLACEHOLDER_SPEED
	walk_until = 1.2
	idle_range = Vector2(0.0, 1.2)
	art_scale = 0.8
	bubble_text = "CON CALMA..."
	bubble_at = 1.0                         # it says it before it hides
	events = {"spin": SPIN_AT, "stop": STOP_AT}
	windups = {1.32: PLACEHOLDER_WINDUP}       # before it hides

func is_hidden() -> bool:
	return is_puck() or (active and loop_t >= HIDE_AT and loop_t < OUT_AT)

func is_spinning() -> bool:
	return _dir != Vector2.ZERO

func is_puck() -> bool:
	return _puck_left > 0.0

func _on_event(e: String) -> void:
	if e == "spin" and target and not target.dead:
		var to := target.global_position - global_position
		_dir = to.normalized() if to != Vector2.ZERO else Vector2.RIGHT
		_hit = false
		_followers_hit.clear()
		bounces = 0
		spins += 1
	elif e == "stop":
		_dir = Vector2.ZERO

func _velocity() -> Vector2:
	if is_puck():
		return _puck_dir * PLACEHOLDER_PUCK_SPEED
	if is_spinning():
		return _dir * PLACEHOLDER_SHELL_SPEED
	return super()

## A hit on the hidden shell does not hurt it: it sends it sliding away from the fighter.
func take_damage(amount: float) -> void:
	if health > 0 and is_hidden() and target and is_instance_valid(target):
		var away := global_position - target.global_position
		_puck_dir = away.normalized() if away != Vector2.ZERO else Vector2.RIGHT
		_puck_left = PLACEHOLDER_PUCK_TIME
		_puck_hit = {}
		_dir = Vector2.ZERO
		loop_hold = true
		loop_t = PUCK_FRAME
		return
	super(amount)

func _physics_process(delta: float) -> void:
	faces_target = not is_hidden()
	super(delta)
	if not active or frozen_left > 0.0:
		return
	_leave_slime()
	if is_puck():
		_puck_left -= delta
		if get_slide_collision_count() > 0:
			_puck_dir = _puck_dir.bounce(get_slide_collision(0).get_normal())
		for e in get_tree().get_nodes_in_group("enemies"):
			if e != self and e is Mob and not _puck_hit.has(e) and not e.is_queued_for_deletion() \
					and e.global_position.distance_to(global_position) <= PLACEHOLDER_PUCK_RADIUS:
				_puck_hit[e] = true
				puck_hits += 1
				e.take_damage(PLACEHOLDER_PUCK_DAMAGE)
		if _puck_left <= 0.0:
			_puck_left = 0.0
			loop_hold = false
			loop_t = STOP_AT                  # it pops out of the shell
		return
	if not is_spinning():
		return
	if get_slide_collision_count() > 0:
		if bounces < PLACEHOLDER_BOUNCES:
			_dir = _dir.bounce(get_slide_collision(0).get_normal())
			bounces += 1
		else:
			_dir = Vector2.ZERO
			return
	if not is_on_strike() and not is_scared():
		Follower.hurt_near(get_tree(), global_position, PLACEHOLDER_SHELL_RADIUS, act2_damage(PLACEHOLDER_SHELL_DAMAGE), _followers_hit)
	if not _hit and not is_on_strike() and not is_scared() and target and not target.dead \
			and global_position.distance_to(target.global_position) <= PLACEHOLDER_SHELL_RADIUS:
		_hit = true
		target.take_damage(act2_damage(PLACEHOLDER_SHELL_DAMAGE))
		target.knockback(_dir * PLACEHOLDER_SHELL_PUSH)

func _leave_slime() -> void:
	if _last_pos != Vector2.INF:
		_since_slime += global_position.distance_to(_last_pos)
	_last_pos = global_position
	if _since_slime >= PLACEHOLDER_SLIME_GAP:
		_since_slime = 0.0
		var blob := SlimeBlob.new()
		blob.position = position
		_floor().add_child(blob)
