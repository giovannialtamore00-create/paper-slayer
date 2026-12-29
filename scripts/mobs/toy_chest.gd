extends Mob
class_name ToyChest
## Kindergarten K13, Baule Mio-Mio: a toy chest that steals. A normal enemy of the Sala Giochi (not a boss).
## Arraffa (grab): the lid opens, the grabber arm shoots out in a straight line toward where she stood. A hit
## steals one thing, in this order: a card weapon (back first, then hand) -> an ability button -> the passive -> a random card
## in B's hand -> the Pastellone itself (then she uses what is left, or slaps). The grab does no damage; Obiezione blocks
## it. "MIO! MIO!". Stolen things circle above the chest and are kept in `Fighter.stolen`, so a new chest
## (room reset after her death, online rejoin) still holds them.
## Bizze (the plan's "Capriccio"; the card has that name): 3 hits in a short time -> it slams its lid 3 times,
## each slam a shockwave ring, and toys spill out in a ring on the first.
## Give-back: every 4th hit while it holds something it spits out the newest one, then shuts its lid "NO!" and
## can't be hurt for a moment. At half health it grabs twice in a row, "È TUTTO MIO!". Beaten: everything comes
## back, "...va bene, giochiamo insieme."

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 24
const PLACEHOLDER_SPEED := 55.0
const PLACEHOLDER_KEEP_DISTANCE := 100.0
const PLACEHOLDER_GRAB_REACH := 130.0      # px, the arm's length in the art at this size
const PLACEHOLDER_GRAB_WIDTH := 26.0       # px from the arm's line that still gets grabbed
const PLACEHOLDER_SPIT_HITS := 4           # hits (while it holds something) before it spits one thing out
const PLACEHOLDER_SHUT_TIME := 1.5         # s it can't be hurt after a spit
const PLACEHOLDER_BIZZE_HITS := 3
const PLACEHOLDER_BIZZE_WINDOW := 1.5      # s those hits must fall in
const PLACEHOLDER_BIZZE_RADIUS := 85.0
const PLACEHOLDER_BIZZE_DAMAGE := Damage.SCRATCH
const PLACEHOLDER_BIZZE_PUSH := 320.0
const PLACEHOLDER_TOYS := 8                # toys spilled in a ring
const PLACEHOLDER_TOY_SPEED := 190.0
const PLACEHOLDER_TOY_DAMAGE := Damage.SCRATCH
## Loop times (sketch K13): lid opens from 0.56 s, the arm starts at 1.04 s (aim locked: 0.56 s tell), is fully
## out at 1.6 s, back in at 2.32 s. Lid slams at 2.48 / 2.72 / 2.96 s (only played in a Bizze), hops 2.8-3.6 s.
const LID_AT := 0.56
const AIM_AT := 1.04
const GRAB_AT := 1.6
const GRAB_END := 2.32
const SLAM_FROM := 2.4
const SLAM_TO := 3.0
const HOP_FROM := 2.8
const HOP_TO := 3.6
const LINES := {"grab": "MIO! MIO!", "shut": "NO!", "half": "È TUTTO MIO!", "beaten": "...va bene, giochiamo insieme."}

var grabs := 0                             # grabs that reached the end of the arm (hit or miss)
var shut_left := 0.0
var bizze := false
var bizze_count := 0
var _dir := Vector2.RIGHT
var _hits_held := 0                        # hits taken since the last spit, while holding something
var _recent: Array[float] = []             # times of the last hits (Bizze)
var _clock := 0.0
var _second_grab := false
var _said_half := false
var _ring := 0.0                           # s left of the shockwave ring drawing
const RING_TIME := 0.22
static var _icons := {}                    # card id -> texture (kept: a texture loaded in _draw is freed too early)

func _init() -> void:
	super()
	mob_id = "toy_chest"
	max_health = act2_health(PLACEHOLDER_HEALTH)
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 0.5
	idle_range = Vector2(0.0, 0.5)
	art_scale = 0.85
	bubble_text = LINES.grab                 # said when a grab steals something, not every loop
	events = {"aim": AIM_AT, "grab": GRAB_AT, "grab_end": GRAB_END, "slam_1": 2.48, "slam_2": 2.72, "slam_3": 2.96}
	windups = {1.56: PLACEHOLDER_WINDUP, 2.44: PLACEHOLDER_WINDUP}   # arm ready; lid up before a Bizze's slams

func is_shut() -> bool:
	return shut_left > 0.0

func can_be_hit() -> bool:
	return not is_shut()

## Player B's deck (main.gd holds it), or null in a bare test scene.
func _deck():
	return target.get_parent().get("deck") if target and target.get_parent() else null

func _on_event(e: String) -> void:
	if e == "aim":
		var to := target.global_position - global_position if target else Vector2.RIGHT
		_dir = to.normalized() if to != Vector2.ZERO else Vector2.RIGHT
		if absf(_dir.x) > 0.05:
			body.scale.x = absf(body.scale.x) * signf(_dir.x)
	elif e == "grab":
		grabs += 1
		if target and not target.dead and _in_arm(target.global_position):
			if target.block_hits > 0:
				target.take_damage(0)            # Obiezione eats the grab
			elif not steal().is_empty():
				bubble.say(LINES.grab)
	elif e == "grab_end":
		if health * 2 <= max_health and not _second_grab:
			_second_grab = true
			loop_t = LID_AT                      # half health: a second grab right away
			windup_left = 0.0
		else:
			_second_grab = false
	elif e.begins_with("slam") and bizze:
		_slam(e == "slam_1")
		if e == "slam_3":
			bizze = false

func _in_arm(p: Vector2) -> bool:
	var tip := global_position + _dir * PLACEHOLDER_GRAB_REACH
	return Geometry2D.get_closest_point_to_segment(p, global_position, tip).distance_to(p) <= PLACEHOLDER_GRAB_WIDTH

## Takes the next thing in the steal order from the fighter (or B's hand). Returns it ({} = nothing left).
func steal() -> Dictionary:
	var f := target
	var deck = _deck()
	var item := {}
	var buttons := f.ability_buttons.filter(func(a): return a != "")
	var card_weapons: Array = ([f.weapon] + Array(f.backpack)).filter(func(w): return w != "" and not Fighter.is_basic(w))
	if not card_weapons.is_empty():
		item = f.take_weapon(card_weapons.back())       # the newest on her back; the held one only if alone
	elif not buttons.is_empty():
		var id: String = buttons.back()
		item = {"kind": "ability", "id": id, "uses": f.ability_uses.get(id, 0)}
		f.ability_uses.erase(id)
		f.remove_ability(id)
	elif not f.passives.is_empty():
		item = f.remove_passive()
	elif deck and not deck.hand.is_empty():
		item = {"kind": "card", "id": deck.take_random_from_hand()}
	elif f.basic_weapon() != "":
		item = f.take_weapon(f.basic_weapon())
	if not item.is_empty():
		f.stolen.append(item)
		queue_redraw()
	return item

## Returns one stolen thing: a weapon goes on her back, an ability / passive goes back on (with its uses; if its slot
## was filled meanwhile, its card goes back to B instead), a card to B's hand (deck if the hand is full).
static func give_back(f: Fighter, deck, item: Dictionary) -> void:
	var id: String = item.id
	var card := id
	match item.kind:
		"basic":
			var basic: String = Fighter.BASIC_WEAPONS.get(CardLibrary._act(), "scissors")
			f.add_weapon(basic)
			if f.weapon == "":
				f.equip_weapon(basic)
			return
		"card":
			if deck:
				deck.give_back(id)
			return
		"weapon":
			card = CardLibrary.WEAPON_OF.find_key(id)
			if not f.owns_weapon(id):
				CardLibrary.give_weapon(f, id)            # back on her back, same level as before
				if f.weapon == "":
					f.equip_weapon(id)
				if item.get("quake", false):
					f.get_node("Hammer").quake = true
					if item.get("quake_uses", 0) > 0:
						f.ability_uses["terremoto"] = item.quake_uses
				if item.get("throw", false):
					f.add_ability("lancio_martello")
					if item.get("throw_uses", 0) > 0:
						f.ability_uses["lancio_martello"] = item.throw_uses
				return
		"ability":
			if id not in f.abilities and "" in f.ability_buttons:
				CardLibrary.apply(id, {"fighter": f})
				if item.uses > 0:
					f.ability_uses[id] = item.uses
				return
		"passive":
			if id not in f.passives and f.passives.size() < f.passive_slots:
				CardLibrary.apply(id, {"fighter": f})
				if item.uses > 0:
					f.ability_uses[id] = item.uses
				return
	if deck:
		deck.give_back(card)

## Spits out the newest stolen thing. False if it holds nothing.
func spit() -> bool:
	if target == null or target.stolen.is_empty():
		return false
	give_back(target, _deck(), target.stolen.pop_back())
	queue_redraw()
	return true

func take_damage(amount: float) -> void:
	var before := health
	super(amount)
	if health >= before or health <= 0:
		return
	if health * 2 <= max_health and not _said_half:
		_said_half = true
		bubble.say(LINES.half)
	if target and not target.stolen.is_empty():
		_hits_held += 1
		if _hits_held >= PLACEHOLDER_SPIT_HITS:
			_hits_held = 0
			spit()
			_shut()
			return
	_recent.append(_clock)
	_recent = _recent.filter(func(t): return _clock - t <= PLACEHOLDER_BIZZE_WINDOW)
	if _recent.size() >= PLACEHOLDER_BIZZE_HITS and not bizze and active:
		_recent.clear()
		bizze = true
		bizze_count += 1
		_second_grab = false
		loop_t = SLAM_FROM                       # jumps to the lid slams
		windup_left = 0.0

func _shut() -> void:
	shut_left = PLACEHOLDER_SHUT_TIME
	bizze = false
	_recent.clear()
	_second_grab = false
	loop_t = 0.0                                 # lid closed
	windup_left = 0.0
	bubble.say(LINES.shut)

## One lid slam of a Bizze: a shockwave ring around the chest; the first also spills the toys.
func _slam(spill: bool) -> void:
	Follower.hurt_near(get_tree(), global_position, PLACEHOLDER_BIZZE_RADIUS, act2_damage(PLACEHOLDER_BIZZE_DAMAGE))
	if target and not target.dead:
		var to := target.global_position - global_position
		if to.length() <= PLACEHOLDER_BIZZE_RADIUS:
			target.take_ground_hit(act2_damage(PLACEHOLDER_BIZZE_DAMAGE))
			target.knockback((to.normalized() if to != Vector2.ZERO else Vector2.DOWN) * PLACEHOLDER_BIZZE_PUSH)
	_ring = RING_TIME
	if spill:
		for i in PLACEHOLDER_TOYS:
			var s := ToyShot.new()
			s.kind = i
			s.setup("", Vector2.RIGHT.rotated(TAU * i / PLACEHOLDER_TOYS) * PLACEHOLDER_TOY_SPEED, act2_damage(PLACEHOLDER_TOY_DAMAGE), 0.0, target)
			s.position = position
			_floor().add_child(s)

func _physics_process(delta: float) -> void:
	_clock += delta
	_ring = maxf(_ring - delta, 0.0)
	if shut_left > 0.0 and frozen_left <= 0.0:
		shut_left = maxf(shut_left - delta, 0.0)
	loop_hold = is_shut()
	if active and not bizze and loop_t >= SLAM_FROM and loop_t < SLAM_TO:
		loop_t = SLAM_TO                         # the lid slams are only for a Bizze
	if is_on_strike() or is_scared():
		bizze = false
		_second_grab = false
	faces_target = not active or loop_t < AIM_AT or loop_t >= GRAB_END     # it keeps its aim while the arm is out
	super(delta)

func _velocity() -> Vector2:
	if is_shut() or bizze:
		return Vector2.ZERO
	if loop_t >= HOP_FROM and loop_t < HOP_TO:   # it hops closer
		var to := target.global_position - global_position
		return to.normalized() * speed if to.length() > keep_distance else Vector2.ZERO
	return super()

## How far the chest has turned its arm onto the aimed line: 0 = level, 1 = along it.
func _turn() -> float:
	if not active or is_shut() or loop_t < AIM_AT - 0.2 or loop_t >= GRAB_END + 0.16:
		return 0.0
	if loop_t < AIM_AT:
		return (loop_t - (AIM_AT - 0.2)) / 0.2
	if loop_t < GRAB_END:
		return 1.0
	return 1.0 - (loop_t - GRAB_END) / 0.16

func _show_frame() -> void:
	super()
	if body:
		body.rotation = (_dir * signf(body.scale.x)).angle() * _turn() * signf(body.scale.x)

func _on_zero_health() -> void:
	if target and is_instance_valid(target):
		var deck = _deck()
		for item in target.stolen:               # oldest first: a hammer is back before what needs it
			give_back(target, deck, item)
		target.stolen.clear()
	var last := SpeechBubble.new()               # its last line stays up after the chest is gone
	last.position = position + bubble.position
	_floor().add_child(last)
	last.say(LINES.beaten)
	get_tree().create_timer(SpeechBubble.PLACEHOLDER_SHOW_TIME + 0.1, false, true).timeout.connect(last.queue_free)
	super()

static func _icon(card_id: String) -> Texture2D:
	if not _icons.has(card_id):
		var path := "res://assets/cards/%s.png" % card_id
		_icons[card_id] = load(path) if ResourceLoader.exists(path) else null
	return _icons[card_id]

func _draw() -> void:
	if active and loop_t >= AIM_AT and loop_t < GRAB_AT:      # where the arm will reach
		draw_dashed_line(Vector2.ZERO, _dir * PLACEHOLDER_GRAB_REACH, Color(0.85, 0.2, 0.18), 3.0, 10.0)
	if _ring > 0.0:                                           # a Bizze slam's shockwave
		var grow := 1.0 - _ring / RING_TIME
		draw_arc(Vector2.ZERO, PLACEHOLDER_BIZZE_RADIUS * (0.3 + 0.7 * grow), 0, TAU, 40, Color(0.85, 0.2, 0.18, 1.0 - grow * 0.6), 4.0)
	if is_shut():
		draw_arc(Vector2(0, -30), 44, 0, TAU, 32, Color(0.5, 0.5, 0.55, 0.7), 2.5)
	# Stolen things circle above the chest.
	var held: Array = target.stolen if target and is_instance_valid(target) else []
	var top := Vector2(0, -_anchor.y * art_scale - 66)       # above its speech bubble
	for i in held.size():
		var a := _clock * 1.6 + TAU * i / held.size()
		var at := top + Vector2(cos(a) * 34.0, sin(a) * 9.0)
		var item: Dictionary = held[i]
		var card: String = item.id
		if item.kind == "weapon":
			card = CardLibrary.WEAPON_OF.find_key(item.id)
		var tex := _icon(card) if item.kind != "basic" else null
		if tex:
			var h := 34.0
			var size := Vector2(h * tex.get_width() / tex.get_height(), h)
			draw_texture_rect(tex, Rect2(at - size * 0.5, size), false)
		else:                                    # the Pastellone: a small crayon
			draw_set_transform(at, -0.6)
			draw_rect(Rect2(-12, -4, 20, 8), Color(0.86, 0.3, 0.25))
			draw_colored_polygon(PackedVector2Array([Vector2(8, -4), Vector2(15, 0), Vector2(8, 4)]), Color(0.95, 0.62, 0.5))
			draw_rect(Rect2(-12, -4, 20, 8), INK, false, 1.5)
			draw_set_transform(Vector2.ZERO)
	super()
