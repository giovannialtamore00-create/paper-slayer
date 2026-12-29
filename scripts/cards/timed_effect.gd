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
const PLACEHOLDER_SWITCH_TIME := 30.0            # weapon-switch powers (CardLibrary.SWITCH_CARDS)
const PLACEHOLDER_UPGRADE_TIME := 15.0            # weapon upgrades (CardLibrary.UPGRADE_CARDS)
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
## History cards. Peste Nera: enemies near her lose health on a tick. Rinascimento: she heals on a tick.
## Testuggine: hits do nothing, her weapons and abilities don't work. Panem et Circenses: each kill heals and
## gives mana. Polvere da Sparo: her next scissor hit that lands blows up a ring in front of her (once).
const PLACEHOLDER_PESTE_TIME := 8.0
const PLACEHOLDER_PESTE_EVERY := 2.0             # s between ticks
const PLACEHOLDER_PESTE_DAMAGE := 2              # Small wound (damage over time)
const PLACEHOLDER_PESTE_RADIUS := 300.0          # px around the fighter
const PLACEHOLDER_RINASCIMENTO_TIME := 12.0
const PLACEHOLDER_RINASCIMENTO_EVERY := 2.0
const PLACEHOLDER_RINASCIMENTO_HEAL := 1
const PLACEHOLDER_TESTUGGINE_TIME := 4.0
const PLACEHOLDER_PANEM_TIME := 15.0
const PLACEHOLDER_PANEM_HEAL := 1
const PLACEHOLDER_PANEM_MANA := 2
const PLACEHOLDER_POLVERE_TIME := 20.0           # s the powder stays ready
const PLACEHOLDER_POLVERE_DAMAGE := 3            # Medium hit, QuakeRing radius
const POLVERE_REACH := 40.0                      # px in front of her where the blast is centred

signal shouted                                   # Nascondino: she jumped out of hiding
signal stomped                                   # Capriccio: one stomp
signal woke(rested: bool)                        # Pisolino ended: true = slept to the end (healed)
signal exploded                                  # Polvere da Sparo blew up

var kind := ""
var duration := 0.0
var time_left := 0.0
var _still := 0.0
var _tick := 0.0                                 # Peste Nera / Rinascimento: s since the last tick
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
		elif effect == "panem_circenses":
			f.killed.connect(e._on_kill)
		elif effect == "polvere_da_sparo":
			f.snipped.connect(e._on_snip)
	var base: float = {"devastazione": PLACEHOLDER_DEVASTAZIONE_TIME, "rilassamento": PLACEHOLDER_RILASSAMENTO_TIME,
		"risarcimento": PLACEHOLDER_RISARCIMENTO_TIME, "fast_boost": PLACEHOLDER_FAST_BOOST_TIME,
		"nascondino": PLACEHOLDER_NASCONDINO_TIME, "capriccio": PLACEHOLDER_CAPRICCIO_TIME,
		"pisolino": PLACEHOLDER_PISOLINO_TIME, "peste_nera": PLACEHOLDER_PESTE_TIME,
		"rinascimento": PLACEHOLDER_RINASCIMENTO_TIME, "testuggine": PLACEHOLDER_TESTUGGINE_TIME,
		"panem_circenses": PLACEHOLDER_PANEM_TIME, "polvere_da_sparo": PLACEHOLDER_POLVERE_TIME,
		"filo_affilato": PLACEHOLDER_UPGRADE_TIME, "filo_fuoco": PLACEHOLDER_UPGRADE_TIME, "trapassanti": PLACEHOLDER_UPGRADE_TIME,
		"infuocate": PLACEHOLDER_UPGRADE_TIME, "oliate": PLACEHOLDER_UPGRADE_TIME,
		"slancio": PLACEHOLDER_SWITCH_TIME, "colpo_fresco": PLACEHOLDER_SWITCH_TIME, "copertina": PLACEHOLDER_SWITCH_TIME,
		"resto": PLACEHOLDER_SWITCH_TIME}[effect]
	if effect in ["devastazione", "rilassamento", "risarcimento"] or CardLibrary.UPGRADE_CARDS.has(effect) or CardLibrary.SWITCH_CARDS.has(effect):
		# Played again while on: one more full duration on top of the time left, and a level up (+damage).
		e.time_left = maxf(e.time_left, 0.0) + base
		e.duration = e.time_left
		f.level_up(effect)
	else:
		e.duration = base
		e.time_left = base
	e._tick = 0.0
	if effect == "testuggine":
		f.damage_taken_multiplier = 0
		f.silenced = true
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

## Panem et Circenses: the crowd cheers a kill.
func _on_kill(_enemy: Node) -> void:
	var f := get_parent() as Fighter
	if f and not f.dead and time_left > 0.0:
		f.heal(PLACEHOLDER_PANEM_HEAL)
		get_node("/root/Game").add_mana(PLACEHOLDER_PANEM_MANA)

## Polvere da Sparo: the first scissor hit that lands blows up in front of her, then the powder is spent.
func _on_snip(_step: int, hits: int) -> void:
	var f := get_parent() as Fighter
	if hits > 0 and f and time_left > 0.0:
		QuakeRing.spawn(f.get_parent(), f.global_position + f.facing * POLVERE_REACH, PLACEHOLDER_POLVERE_DAMAGE)
		time_left = 0.0
		exploded.emit()

func _physics_process(delta: float) -> void:
	var f := get_parent() as Fighter
	time_left -= delta
	if kind in ["peste_nera", "rinascimento"] and f and not f.dead:
		_tick += delta
		var every := PLACEHOLDER_PESTE_EVERY if kind == "peste_nera" else PLACEHOLDER_RINASCIMENTO_EVERY
		if _tick >= every:
			_tick -= every
			if kind == "rinascimento":
				f.heal(PLACEHOLDER_RINASCIMENTO_HEAL)
			else:
				for e in CardLibrary._enemies_near(f, PLACEHOLDER_PESTE_RADIUS):
					e.take_damage(PLACEHOLDER_PESTE_DAMAGE)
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
		if kind == "testuggine" and f:
			f.damage_taken_multiplier = 1
			f.silenced = false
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
		"nascondino": -48.0, "capriccio": 48.0, "pisolino": 0.0, "peste_nera": -32.0, "rinascimento": -16.0,
		"testuggine": 0.0, "panem_circenses": 16.0, "polvere_da_sparo": 32.0,
		"filo_affilato": -32.0, "filo_fuoco": -16.0, "trapassanti": 0.0, "infuocate": 16.0, "oliate": 32.0,
		"slancio": -48.0, "colpo_fresco": -16.0, "copertina": 16.0, "resto": 48.0}[kind]
	var row := 18.0 if kind in ["peste_nera", "rinascimento", "testuggine", "panem_circenses", "polvere_da_sparo"] else 0.0
	if CardLibrary.UPGRADE_CARDS.has(kind):
		row = 36.0
	if CardLibrary.SWITCH_CARDS.has(kind):
		row = 54.0
	var c := Vector2(x, -Fighter.HERO_PIVOT * 2.0 - 14.0 - row)   # above her cap, beside the Palla ombra ring
	var col: Color = {"devastazione": Color(0.75, 0.2, 0.2), "rilassamento": Color(0.2, 0.55, 0.3),
		"risarcimento": Color(0.29, 0.56, 0.85), "fast_boost": Color(0.91, 0.62, 0.15),
		"nascondino": Color(0.45, 0.45, 0.5), "capriccio": Color(0.88, 0.3, 0.55), "pisolino": Color(0.4, 0.42, 0.8),
		"peste_nera": Color(0.35, 0.5, 0.2), "rinascimento": Color(0.13, 0.62, 0.25), "testuggine": Color(0.75, 0.2, 0.2),
		"panem_circenses": Color(0.85, 0.6, 0.2), "polvere_da_sparo": Color(0.2, 0.2, 0.25),
		"filo_affilato": Color(0.55, 0.6, 0.68), "filo_fuoco": Color(0.95, 0.45, 0.1), "trapassanti": Color(0.17, 0.29, 0.54),
		"infuocate": Color(0.85, 0.25, 0.1), "oliate": Color(0.55, 0.5, 0.1),
		"slancio": Color(0.91, 0.62, 0.15), "colpo_fresco": Color(0.75, 0.2, 0.2), "copertina": Color(0.29, 0.56, 0.85),
		"resto": Color(0.13, 0.62, 0.25)}[kind]
	if kind == "testuggine":                     # a red shield shell over her
		draw_arc(Vector2(0, -Fighter.HERO_PIVOT), Fighter.HERO_PIVOT + 14, PI, TAU, 24, col, 4.0)
	if kind == "peste_nera":                     # a sickly ring on the floor around her
		draw_arc(Vector2.ZERO, PLACEHOLDER_PESTE_RADIUS, 0, TAU, 64, Color(col, 0.25), 2.0)
	if kind == "pisolino":
		for k in 3:                              # Zzz drifting up while she sleeps
			var p := Vector2(14 + k * 9, -Fighter.HERO_PIVOT - 4 - k * 11 - fmod(time_left * 8.0, 6.0))
			draw_string(ThemeDB.fallback_font, p, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 12 + k * 4, col)
	draw_circle(c, 5, col)
	draw_arc(c, 8, -PI / 2, -PI / 2 + TAU * clampf(time_left / duration, 0.0, 1.0), 20, col, 2.0)
