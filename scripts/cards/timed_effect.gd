extends Node2D
class_name TimedEffect
## A card effect that lasts a while, living on the fighter (one node per effect; playing the card
## again adds one more full duration and a level). Devastazione: hits reach farther (pierce). Rilassamento: standing
## still gives mana. Risarcimento: health lost comes back as mana. A small ring above the fighter shows the time left.

signal ended   # the time ran out (sounds hook here)

const PLACEHOLDER_DEVASTAZIONE_TIME := 15.0
const PLACEHOLDER_DEVASTAZIONE_REACH := 2.0     # attack reach multiplier
const PLACEHOLDER_RILASSAMENTO_TIME := 20.0
const PLACEHOLDER_RILASSAMENTO_MANA_EVERY := 1.0  # s standing still per +1 mana
const PLACEHOLDER_RISARCIMENTO_TIME := 10.0
const PLACEHOLDER_FAST_BOOST_TIME := 30.0        # Fast Boost boots (BALANCE §2)
const STILL_SPEED := 5.0                         # px/s: below this the fighter "does not move"
## Act II cards. Nascondino: mobs can't see her, her next hit deals x2 and ends the hiding with a shout.
## Capriccio: every hit she takes makes her stomp (ring damage + push around her). Pisolino: she lies down
## (can't act, hits taken x2 and wake her); if she sleeps to the end: full health and mana.
const PLACEHOLDER_NASCONDINO_TIME := 6.0
const PLACEHOLDER_NASCONDINO_HIT := 2            # x damage of the hit out of hiding
const NASCONDINO_SHOUT := "BUBUSETTETE!"
const PLACEHOLDER_CAPRICCIO_TIME := 8.0
const PLACEHOLDER_CAPRICCIO_DAMAGE := 1          # stomp ring damage (radius and push: QuakeRing's)
const PLACEHOLDER_PISOLINO_TIME := 3.0
const PLACEHOLDER_PISOLINO_MANA := 3
const PLACEHOLDER_PISOLINO_HURT := 2             # x damage of hits taken while asleep

signal shouted                                   # Nascondino: she jumped out of hiding
signal stomped                                   # Capriccio: one stomp
signal woke(rested: bool)                        # Pisolino ended: true = slept to the end (healed)

var kind := ""
var duration := 0.0
var time_left := 0.0
var _still := 0.0
var woken := false                               # Pisolino: a hit woke her (no heal)

## Starts (or restarts) the effect `kind` on the fighter.
static func start(f: Fighter, effect: String) -> TimedEffect:
	var node_name := "Effect_" + effect
	var e: TimedEffect = f.get_node_or_null(node_name)
	if e == null:
		e = TimedEffect.new()
		e.name = node_name
		e.kind = effect
		f.add_child(e)
		if effect == "risarcimento":
			f.damaged.connect(e._on_damaged)
		elif effect == "capriccio":
			f.damaged.connect(e._on_stomp)
		elif effect == "pisolino":
			f.damaged.connect(e._on_woken)
	var base: float = {"devastazione": PLACEHOLDER_DEVASTAZIONE_TIME, "rilassamento": PLACEHOLDER_RILASSAMENTO_TIME,
		"risarcimento": PLACEHOLDER_RISARCIMENTO_TIME, "fast_boost": PLACEHOLDER_FAST_BOOST_TIME,
		"nascondino": PLACEHOLDER_NASCONDINO_TIME, "capriccio": PLACEHOLDER_CAPRICCIO_TIME,
		"pisolino": PLACEHOLDER_PISOLINO_TIME}[effect]
	if effect in ["devastazione", "rilassamento", "risarcimento"]:
		# Played again while on: one more full duration on top of the time left, and a level up (+damage).
		e.time_left = maxf(e.time_left, 0.0) + base
		e.duration = e.time_left
		f.level_up(effect)
	else:
		e.duration = base
		e.time_left = base
	if effect == "devastazione":
		f.reach_multiplier = PLACEHOLDER_DEVASTAZIONE_REACH
		f.free_combos = true
	elif effect == "nascondino":
		f.hiding = true
		f.next_hit_multiplier = maxi(f.next_hit_multiplier, PLACEHOLDER_NASCONDINO_HIT)
	elif effect == "pisolino":
		e.woken = false
		f.napping = true
		f.damage_taken_multiplier = PLACEHOLDER_PISOLINO_HURT
	return e

## Capriccio: a hit landed on her, she stomps.
func _on_stomp(_amount: int) -> void:
	var f := get_parent() as Fighter
	if f and not f.dead:
		QuakeRing.spawn(f.get_parent(), f.global_position, PLACEHOLDER_CAPRICCIO_DAMAGE)
		stomped.emit()

## Pisolino: a hit wakes her at once, the nap is wasted.
func _on_woken(_amount: int) -> void:
	woken = true
	time_left = 0.0
	_end_nap()

func _end_nap() -> void:
	var f := get_parent() as Fighter
	if f:
		f.napping = false
		f.damage_taken_multiplier = 1

## Nascondino: out of hiding with a shout.
func _shout() -> void:
	var f := get_parent() as Fighter
	var b: SpeechBubble = f.get_node_or_null("Shout")
	if b == null:
		b = SpeechBubble.new()
		b.name = "Shout"
		b.position = Vector2(0, -Fighter.HERO_PIVOT * 2.0 - 12.0)
		f.add_child(b)
	b.say(NASCONDINO_SHOUT)
	shouted.emit()

## Risarcimento: mana back equal to the health lost.
func _on_damaged(amount: int) -> void:
	get_node("/root/Game").add_mana(amount)

func _physics_process(delta: float) -> void:
	var f := get_parent() as Fighter
	time_left -= delta
	if kind == "rilassamento" and f and not f.dead:
		if f.velocity.length() < STILL_SPEED:
			_still += delta
			if _still >= PLACEHOLDER_RILASSAMENTO_MANA_EVERY:
				_still -= PLACEHOLDER_RILASSAMENTO_MANA_EVERY
				get_node("/root/Game").add_mana(1)   # by path: tests compile card scripts without autoloads
		else:
			_still = 0.0
	if kind == "nascondino" and f and time_left > 0.0 and f.next_hit_multiplier == 1:
		_shout()                             # her x2 hit landed: she is out
		time_left = 0.0
	if time_left <= 0.0:
		if kind == "nascondino" and f:
			f.hiding = false
		if kind == "pisolino" and f:
			_end_nap()
			if not woken and not f.dead:
				f.heal_full()
				get_node("/root/Game").add_mana(PLACEHOLDER_PISOLINO_MANA)
			woke.emit(not woken)
		if kind == "devastazione" and f:
			f.reach_multiplier = 1.0
			f.free_combos = false
		if kind == "fast_boost" and f and f.equipment.get("boots") == "fast_boots":
			f.move_speed -= CardLibrary.PLACEHOLDER_BOOTS_SPEED
			f.equipment.erase("boots")
			f.equipped.emit("boots", "")
			var v := f.get_node_or_null("EquipmentVisual")
			if v:
				v.queue_redraw()
		if f:
			f.card_levels.erase(kind)    # used up: the level starts again from 1
		ended.emit()
		queue_free()
	queue_redraw()

func _draw() -> void:
	var x: float = {"devastazione": -16.0, "rilassamento": 16.0, "risarcimento": 32.0, "fast_boost": -32.0,
		"nascondino": -48.0, "capriccio": 48.0, "pisolino": 0.0}[kind]
	var c := Vector2(x, -Fighter.HERO_PIVOT * 2.0 - 14.0)   # above her cap, beside the Palla ombra ring
	var col: Color = {"devastazione": Color(0.75, 0.2, 0.2), "rilassamento": Color(0.2, 0.55, 0.3),
		"risarcimento": Color(0.29, 0.56, 0.85), "fast_boost": Color(0.91, 0.62, 0.15),
		"nascondino": Color(0.45, 0.45, 0.5), "capriccio": Color(0.88, 0.3, 0.55), "pisolino": Color(0.4, 0.42, 0.8)}[kind]
	if kind == "pisolino":
		for k in 3:                              # Zzz drifting up while she sleeps
			var p := Vector2(14 + k * 9, -Fighter.HERO_PIVOT - 4 - k * 11 - fmod(time_left * 8.0, 6.0))
			draw_string(ThemeDB.fallback_font, p, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 12 + k * 4, col)
	draw_circle(c, 5, col)
	draw_arc(c, 8, -PI / 2, -PI / 2 + TAU * clampf(time_left / duration, 0.0, 1.0), 20, col, 2.0)
