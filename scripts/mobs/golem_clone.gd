extends Mob
class_name GolemClone
## A paper copy of the Book Golem (his "clones" spell): pale, drifts near where it appeared, and now and then
## casts one slower fireball. One hit pops it (a sent-back fireball too). The golem can teleport into a clone's
## place. Not part of the room's mob list: they all pop when the golem dies.

const PLACEHOLDER_SHOT_GAP := 3.0             # s between two fireballs
const PLACEHOLDER_FIREBALL_SPEED := 190.0
const PLACEHOLDER_FIREBALL_DAMAGE := Damage.SCRATCH
const PLACEHOLDER_DRIFT := 40.0               # px it sways around its spot
const POP_TIME := 0.35                        # s: shrinks into scraps and is gone
const TINT := Color(0.78, 0.88, 1.0, 0.7)

var golem: Node2D
var home := Vector2.ZERO
var popped := false
var fireballs_cast := 0
var _t := 0.0
var _pop_t := 0.0

func _init() -> void:
	super()
	mob_id = "book_golem/idle"
	max_health = 1
	art_scale = BookGolem.PLACEHOLDER_ART_SCALE
	collision_mask = 1

func _ready() -> void:
	super()
	home = position
	# not all clones fire together; from where it appeared, not randf(): online both games pick the same
	_t = float(absi(hash(Vector2i(position))) % 1000) / 1000.0 * PLACEHOLDER_SHOT_GAP * 0.5
	body.modulate = TINT

## Physical hit or Sentenza: pops.
func take_damage(_amount: float) -> void:
	_pop()

## Fire hit (a sent-back fireball): pops.
func take_fire_damage(_amount: float) -> void:
	_pop()

func _on_zero_health() -> void:
	_pop()

func _pop() -> void:
	if popped:
		return
	popped = true
	health = 0
	remove_from_group("enemies")
	defeated.emit(self)

func _physics_process(delta: float) -> void:
	loop_t += delta
	if popped:
		_pop_t += delta
		body.scale = Vector2(signf(body.scale.x), 1.0) * art_scale * maxf(1.0 - _pop_t / POP_TIME, 0.05)
		body.modulate.a = TINT.a * maxf(1.0 - _pop_t / POP_TIME, 0.0)
		if _pop_t >= POP_TIME:
			queue_free()
		return
	strike_left = maxf(strike_left - delta, 0.0)
	if frozen_left > 0.0:
		frozen_left = maxf(frozen_left - delta, 0.0)
		return
	if not active or target == null or target.dead:
		_show_frame()
		return
	_t += delta
	if _t >= PLACEHOLDER_SHOT_GAP and not is_on_strike():
		_t = 0.0
		fire()
	var goal := home + Vector2(sin(loop_t * 1.3) * PLACEHOLDER_DRIFT, cos(loop_t * 0.9) * PLACEHOLDER_DRIFT * 0.5)
	velocity = (goal - global_position) * 2.0
	move_and_slide()
	var dx := target.global_position.x - global_position.x
	if absf(dx) > 4.0:
		body.scale.x = absf(body.scale.x) * signf(dx)
	_show_frame()

## One slower fireball at the fighter. Sent back, it flies at this clone and pops it.
func fire() -> GolemFireball:
	fireballs_cast += 1
	var s := GolemFireball.new()
	var from := global_position + Vector2(0, -60)
	s.setup("", (target.global_position - from).normalized() * PLACEHOLDER_FIREBALL_SPEED, PLACEHOLDER_FIREBALL_DAMAGE, 0.0, target)
	s.element = "fire"
	s.caster = self
	s.position = from
	_floor().add_child(s)
	return s

func _show_frame() -> void:
	super()
	sprite.modulate = Color.WHITE

func _draw() -> void:
	pass
