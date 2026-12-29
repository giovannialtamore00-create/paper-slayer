extends Node2D
class_name CardHandUI
## Player B's hand on screen: draw cards, pick and play them.
## Controller (pad 1): D-pad or stick left / right picks (loot reward cards too), A plays / takes the reward. Map cards: A starts aiming, stick moves the cursor,
## A confirms, B cancels. Mouse: click a card to play it, drag a map card onto the map.
## Draw a card (costs mana): Y / Up arrow, or click the deck pile.
## Mana is only checked when the card activates (deck.play), so it can fail after aiming.

const CARD_SIZE := Vector2(130, 184)   # same ratio as the card art
const ART_SIZE := Vector2(240, 340)    # units the card art was drawn in (assets/cards/*.png)
const GAP := 10.0
const BOTTOM_MARGIN := 10.0
const SELECT_RAISE := 22.0
const DRAG_THRESHOLD := 12.0
const AIM_SPEED := 650.0
const ARENA_MIN := Vector2(42, 42)
const ARENA_MAX := Vector2(1238, 678)
const INK := Color(0.17, 0.29, 0.54)
const RED := Color(0.85, 0.2, 0.2)

var deck: Deck
var fighter: Fighter
var selected := 0
var aiming := false          # a map card is waiting for its spot
var picking := false         # Appello is waiting for a played card
var pick_index := 0
var aim_pos := Vector2.ZERO
var _press_index := -1
var _press_pos := Vector2.ZERO
var _dragging := false
var _mouse_pos := Vector2.ZERO
var _messages: Array = []    # {text, pos, t}
var _shake := {}             # card index -> seconds left
var reward_focus := -1       # pad: 0 / 1 = that reward card is selected, -1 = a hand card is
var _loot_popup := 0.0       # s left showing "N new cards!"
var _loot_count := 0
var _found_id := ""          # Act II card just found, shown in the middle of the screen
var _found_popup := 0.0      # s left showing it
var _font: Font = ThemeDB.fallback_font

const REWARD_SCALE := 0.98  # 0.7 x 1.4 (author: rewards 40% bigger)
const PLACEHOLDER_LOOT_POPUP_TIME := 1.6
const PLACEHOLDER_FOUND_POPUP_TIME := 2.5
static var _art_cache := {}  # card id -> texture

func setup(d: Deck, f: Fighter) -> void:
	deck = d
	fighter = f
	deck.changed.connect(queue_redraw)
	deck.card_burned.connect(_on_card_burned)
	deck.card_found.connect(_on_card_found)
	deck.card_thawed.connect(func(_id): Sfx.play("chime", 1.8))
	Game.mana_changed.connect(func(_m, _mx): queue_redraw())
	Game.confidence_changed.connect(func(_c): queue_redraw())
	fighter.health_changed.connect(func(_h, _mx): queue_redraw())

## Act II: a card was found (toy pile, playground area). It is shown for a moment; it is already B's.
func _on_card_found(id: String) -> void:
	_found_id = id
	_found_popup = PLACEHOLDER_FOUND_POPUP_TIME
	Sfx.play("chime")
	queue_redraw()

func _on_card_burned(id: String) -> void:
	var y := screen_size().y - CARD_SIZE.y - BOTTOM_MARGIN - 10
	_messages.append({"text": "%s burned!" % CardLibrary.card(id).name, "pos": Vector2(screen_size().x * 0.5 - 70, y), "t": 1.6})
	Sfx.play("crumple")
	selected = clampi(selected, 0, maxi(deck.hand.size() - 1, 0))

# ---------- playing ----------

## Starts playing hand[i]: instant cards play now, map cards start aiming.
func activate(i: int) -> void:
	if i < 0 or i >= deck.hand.size():
		return
	selected = i
	if deck.is_frozen(i):
		_refuse(i, "Frozen")
	elif CardLibrary.needs_target(deck.hand[i]):
		aiming = true
		aim_pos = to_screen(fighter.global_position)
	elif CardLibrary.target_kind(deck.hand[i]) == "played":
		if deck.played.is_empty():
			_refuse(i, "No card played yet")
		else:
			picking = true
			pick_index = pick_options().size() - 1     # start on the most recent
	else:
		try_play(i, {})

## Appello: the played cards to choose from (one of each, oldest first).
func pick_options() -> Array:
	var out := []
	for id in deck.played:
		if id in out:
			out.erase(id)
		out.append(id)
	return out

func confirm_pick(k: int) -> Deck.PlayResult:
	picking = false
	var options := pick_options()
	if k < 0 or k >= options.size():
		return Deck.PlayResult.INVALID
	return try_play(selected, {"pick": options[k]})

func _refuse(i: int, text: String) -> void:
	_messages.append({"text": text, "pos": card_rect(i).position + Vector2(0, -10), "t": 1.4})
	_shake[i] = 0.35
	Sfx.play("buzz")

## A loot pile burst: pop-up with the count, then the picks wait at the bottom left.
func show_loot(rewards: int) -> void:
	_loot_count = rewards
	_loot_popup = PLACEHOLDER_LOOT_POPUP_TIME
	deck.add_rewards(rewards, CardLibrary.ids())
	queue_redraw()

## Reward offer card k (0 or 1), bottom left, right of the mana bar.
func reward_rect(k: int) -> Rect2:
	var sz := CARD_SIZE * REWARD_SCALE
	var y := screen_size().y - sz.y - BOTTOM_MARGIN - 6.0
	return Rect2(Vector2(mana_bar_rect().end.x + 22 + k * (sz.x + 10), y), sz)

func reward_at(p: Vector2) -> int:
	for k in deck.offer.size():
		if reward_rect(k).has_point(p):
			return k
	return -1

## Buys one card with mana; shows why when refused. Online it is sent to both games like a play (run_draw).
func buy_draw() -> Deck.DrawResult:
	if Net.running:
		Net.queue_command({"draw": true})
		return Deck.DrawResult.DRAWN
	return run_draw()

## Takes loot reward k. Online it is sent to both games like a play.
func choose_reward(k: int) -> void:
	if Net.running:
		Net.queue_command({"reward": k})
	else:
		deck.choose_reward(k)

func run_draw() -> Deck.DrawResult:
	var res := deck.buy_draw()
	var why: String = {Deck.DrawResult.HAND_FULL: "Hand full", Deck.DrawResult.DECK_EMPTY: "Deck empty",
		Deck.DrawResult.NOT_ENOUGH_MANA: "Not enough mana"}.get(res, "")
	if why != "":
		_messages.append({"text": why, "pos": deck_rect().position + Vector2(-20, -10), "t": 1.4})
		Sfx.play("buzz")
	else:
		Sfx.play("flip", 1.4)
	queue_redraw()
	return res

## Shreds the whole hand to heal the fighter; shows why when refused.
func shred_hand() -> int:
	if Net.running:
		Net.queue_command({"shred": true})      # both games shred at the same tick
		return 0
	return run_shred()

func run_shred() -> int:
	var n := deck.shred_hand(fighter)
	if n == 0:
		_messages.append({"text": "Need %d cards" % Deck.SHRED_MIN, "pos": shred_rect().position + Vector2(0, -10), "t": 1.4})
		Sfx.play("buzz")
	else:
		_messages.append({"text": "+%d%% health" % roundi(n * Deck.PLACEHOLDER_SHRED_HEAL_FRACTION * 100), "pos": shred_rect().position + Vector2(0, -10), "t": 1.4})
		Sfx.play("tear")
		selected = 0
	queue_redraw()
	return n

func confirm_aim(pos: Vector2) -> Deck.PlayResult:
	aiming = false
	return try_play(selected, {"target": to_world(clamp_to_arena(pos))})

var bot_driven := false       # solo play: CardBot is Player B, so keys, pad and mouse do nothing here

## Online the play is sent to both games and runs at the same tick (run_play); it counts as PLAYED here.
func try_play(i: int, ctx: Dictionary) -> Deck.PlayResult:
	if Net.running:
		if i < 0 or i >= deck.hand.size():
			return Deck.PlayResult.INVALID
		var cmd := {"play": i, "id": deck.hand[i]}
		for k in ["target", "pick"]:
			if ctx.has(k):
				cmd[k] = ctx[k]
		Net.queue_command(cmd)
		return Deck.PlayResult.PLAYED
	return _play_now(i, ctx)

## Online: a play from Net. The hand may have changed since it was sent: find the same card again.
func run_play(cmd: Dictionary) -> void:
	var i: int = cmd.play
	if i >= deck.hand.size() or deck.hand[i] != cmd.id:
		i = deck.hand.find(cmd.id)
	if i < 0:
		return
	var ctx := {}
	for k in ["target", "pick"]:
		if cmd.has(k):
			ctx[k] = cmd[k]
	_play_now(i, ctx)

func _play_now(i: int, ctx: Dictionary) -> Deck.PlayResult:
	ctx["fighter"] = fighter
	var id: String = deck.hand[i] if i >= 0 and i < deck.hand.size() else ""
	var res := deck.play(i, ctx)
	if res == Deck.PlayResult.PLAYED:
		Sfx.play_card(id)
		show_card_fx(fighter, id)
	elif res == Deck.PlayResult.NOT_ENOUGH_MANA:
		_refuse(i, "Not enough mana")
	elif res == Deck.PlayResult.FROZEN:
		_refuse(i, "Frozen")
	elif res == Deck.PlayResult.INVALID and i < deck.hand.size() and ctx.has("deck"):
		var why := CardLibrary.refusal(deck.hand[i], ctx)
		if why != "":
			_refuse(i, why)
	selected = clampi(selected, 0, maxi(deck.hand.size() - 1, 0))
	queue_redraw()
	return res

## What a played card looks like on the fighter: a burst for boosts, eating for food. Online this runs on both games.
static func show_card_fx(f: Fighter, id: String) -> void:
	f.get_node("BoostFx").burst(id)
	EatFx.start(f, id)

func clamp_to_arena(p: Vector2) -> Vector2:
	return p.clamp(ARENA_MIN, ARENA_MAX)

## The hand lives on screen; the map moves with the camera. Same point in both when there is no camera.
func to_world(screen_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_pos

func to_screen(world_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * world_pos

# ---------- input ----------

func _process(delta: float) -> void:
	for m in _messages:
		m.t -= delta
		m.pos.y -= 30 * delta
	_messages = _messages.filter(func(m): return m.t > 0)
	_loot_popup = maxf(_loot_popup - delta, 0.0)
	if _found_popup > 0.0:
		_found_popup = maxf(_found_popup - delta, 0.0)
		queue_redraw()
	for k in _shake.keys():
		_shake[k] -= delta
		if _shake[k] <= 0:
			_shake.erase(k)

	if not Net.controls_cards() or bot_driven:     # online fighter / solo bot: a person only watches the hand
		queue_redraw()
		return
	if aiming:
		var move := Input.get_vector("cards_cursor_left", "cards_cursor_right", "cards_cursor_up", "cards_cursor_down")
		aim_pos = clamp_to_arena(aim_pos + move * AIM_SPEED * delta)
		if Input.is_action_just_pressed("cards_play"):
			confirm_aim(aim_pos)
		elif Input.is_action_just_pressed("cards_cancel"):
			aiming = false
			Sfx.play("flip", 0.8)
	elif picking:
		var n := pick_options().size()
		if Input.is_action_just_pressed("cards_left"):
			pick_index = posmod(pick_index - 1, n)
			Sfx.play("tick")
		if Input.is_action_just_pressed("cards_right"):
			pick_index = posmod(pick_index + 1, n)
			Sfx.play("tick")
		if Input.is_action_just_pressed("cards_play"):
			confirm_pick(pick_index)
		elif Input.is_action_just_pressed("cards_cancel"):
			picking = false
			Sfx.play("flip", 0.8)
	else:
		if Input.is_action_just_pressed("cards_draw"):
			buy_draw()
		if Input.is_action_just_pressed("cards_shred"):
			shred_hand()
		# Left / right walk one row: the reward offer (if any) on the left, then the hand.
		var r := deck.offer.size()
		if r == 0:
			reward_focus = -1
		var n := r + deck.hand.size()
		if n > 0:
			var f := reward_focus if reward_focus >= 0 else r + selected
			if Input.is_action_just_pressed("cards_left"):
				f = posmod(f - 1, n)
				Sfx.play("tick")
			if Input.is_action_just_pressed("cards_right"):
				f = posmod(f + 1, n)
				Sfx.play("tick")
			reward_focus = f if f < r else -1
			if f >= r:
				selected = f - r
			if Input.is_action_just_pressed("cards_play"):
				if reward_focus >= 0:
					choose_reward(reward_focus)
					reward_focus = mini(reward_focus, deck.offer.size() - 1)
				else:
					activate(selected)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not Net.controls_cards() or bot_driven:
		return
	if event is InputEventMouseMotion:
		_mouse_pos = event.position
		if aiming:
			aim_pos = clamp_to_arena(event.position)
		if _press_index >= 0 and not _dragging and event.position.distance_to(_press_pos) > DRAG_THRESHOLD:
			if _press_index < deck.hand.size() and CardLibrary.needs_target(deck.hand[_press_index]):
				_dragging = true
				aiming = false
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_pos = event.position
		if event.pressed and (picking or aiming or deck_rect().has_point(event.position) or shred_rect().has_point(event.position) or card_at(event.position) >= 0):
			get_viewport().set_input_as_handled()   # the fighter swings on left clicks the hand does not use
		if event.pressed and picking:
			confirm_pick(pick_at(event.position))   # a click outside the played cards cancels
			return
		if event.pressed and not aiming and reward_at(event.position) >= 0:
			choose_reward(reward_at(event.position))
			return
		if event.pressed and not aiming and deck_rect().has_point(event.position):
			buy_draw()
			return
		if event.pressed and not aiming and shred_rect().has_point(event.position):
			shred_hand()
			return
		if event.pressed:
			var idx := card_at(event.position)
			if aiming and idx == -1:
				confirm_aim(event.position)
				return
			aiming = false
			if idx >= 0:
				_press_index = idx
				_press_pos = event.position
				selected = idx
		else:
			if _dragging:
				if event.position.y < hand_top():
					selected = _press_index
					try_play(_press_index, {"target": to_world(clamp_to_arena(event.position))})
			elif _press_index >= 0 and card_at(event.position) == _press_index:
				activate(_press_index)
			_press_index = -1
			_dragging = false
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		aiming = false
		picking = false

# ---------- layout ----------

func screen_size() -> Vector2:
	return get_viewport_rect().size

func hand_top() -> float:
	return screen_size().y - CARD_SIZE.y - BOTTOM_MARGIN - SELECT_RAISE

func card_rect(i: int) -> Rect2:
	var n := deck.hand.size()
	var sw := screen_size().x
	var gap := GAP
	var max_w := sw - 360.0
	if n > 1 and n * CARD_SIZE.x + (n - 1) * gap > max_w:
		gap = (max_w - n * CARD_SIZE.x) / (n - 1)   # overlap when the hand is big
	var total := n * CARD_SIZE.x + maxi(n - 1, 0) * gap
	var x := (sw - total) / 2.0 + i * (CARD_SIZE.x + gap)
	var y := screen_size().y - CARD_SIZE.y - BOTTOM_MARGIN
	if i == selected and reward_focus < 0:
		y -= SELECT_RAISE
	return Rect2(Vector2(x, y), CARD_SIZE)

## Appello picker: the played cards in a row above the hand.
func pick_rect(k: int) -> Rect2:
	var n := pick_options().size()
	var sz := CARD_SIZE * 0.8
	var gap := minf(GAP, (screen_size().x - 120.0 - n * sz.x) / maxf(n - 1, 1))
	var total := n * sz.x + maxi(n - 1, 0) * gap
	var x := (screen_size().x - total) / 2.0 + k * (sz.x + gap)
	var y := hand_top() - sz.y - 40.0 - (12.0 if k == pick_index else 0.0)
	return Rect2(Vector2(x, y), sz)

func pick_at(p: Vector2) -> int:
	for k in range(pick_options().size() - 1, -1, -1):
		if pick_rect(k).has_point(p):
			return k
	return -1

## The deck pile, bottom right: click it to buy a card.
func deck_rect() -> Rect2:
	var sz := CARD_SIZE * 0.6
	return Rect2(Vector2(health_bar_rect().position.x - sz.x - 34, screen_size().y - sz.y - BOTTOM_MARGIN - 30), sz)

## The shredder button, bottom left (mirrors the deck pile): click it to shred the whole hand.
func shred_rect() -> Rect2:
	var sz := deck_rect().size
	return Rect2(Vector2(mana_bar_rect().end.x + 34, screen_size().y - sz.y - BOTTOM_MARGIN - 30), sz)   # right of the mana bar

## Topmost card under a point, or -1.
func card_at(p: Vector2) -> int:
	for i in range(deck.hand.size() - 1, -1, -1):
		if card_rect(i).has_point(p):
			return i
	return -1

# ---------- drawing ----------

func _draw() -> void:
	if deck == null:
		return
	_draw_mana()
	_draw_health()
	var sw := screen_size()
	_draw_deck_pile()
	_draw_shredder()
	for i in deck.hand.size():
		if i != selected:
			_draw_card_at(i)
	if selected < deck.hand.size():
		_draw_card_at(selected)
	if aiming or _dragging:
		var p := aim_pos if aiming else clamp_to_arena(_mouse_pos)
		var k := selected if aiming else _press_index
		var aim_id: String = deck.hand[k] if k >= 0 and k < deck.hand.size() else "anatrasportele"
		draw_dashes(to_screen(fighter.global_position), p)
		if CardLibrary.target_kind(aim_id) == "enemy":
			# crosshair; a ring on the enemy it would hit
			draw_arc(p, 22, 0, TAU, 32, RED, 2.5)
			draw_line(p + Vector2(-32, 0), p + Vector2(32, 0), RED, 2.0)
			draw_line(p + Vector2(0, -32), p + Vector2(0, 32), RED, 2.0)
			var e := CardLibrary.enemy_at(fighter, to_world(p), aim_id)
			if e:
				draw_arc(to_screen(e.global_position), 34, 0, TAU, 32, Color(0.95, 0.6, 0.1), 3.0)
			draw_string(_font, p + Vector2(-90, -42), "A / click: %s" % CardLibrary.card(aim_id).name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
		else:
			var spot := CardLibrary.teleport_spot(fighter, to_world(p))
			var locked := spot != Vector2.INF and CardLibrary.teleport_through_lock(fighter, spot)
			if spot == Vector2.INF or locked:
				# no free floor here (outside the map, inside a wall) or behind a locked door: red cross, won't play
				draw_line(p + Vector2(-16, -16), p + Vector2(16, 16), RED, 4.0)
				draw_line(p + Vector2(16, -16), p + Vector2(-16, 16), RED, 4.0)
				draw_string(_font, p + Vector2(-90, -42), "That room is locked" if locked else "Can't teleport there", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, RED)
			else:
				var s := to_screen(spot)                # where she will land (snapped off walls and furniture)
				_draw_icon("anatrasportele", s, 0.7)
				draw_arc(s, 30, 0, TAU, 32, INK, 2.0)
				draw_string(_font, p + Vector2(-90, -42), "A / click: teleport here", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
	if picking:
		var options := pick_options()
		var top := pick_rect(0).position.y
		draw_string(_font, Vector2(0, top - 14), "Appello: bring back a played card (A / click), B cancels",
			HORIZONTAL_ALIGNMENT_CENTER, sw.x, 18, INK)
		for k in options.size():
			if k != pick_index:
				_draw_card(pick_rect(k), options[k], false)
		if pick_index < options.size():
			_draw_card(pick_rect(pick_index), options[pick_index], true)
	_draw_rewards()
	for m in _messages:
		draw_string(_font, m.pos, m.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(RED, clampf(m.t, 0, 1)))

## Loot: "N new cards!" pop-up, then the current 1-of-2 offer at the bottom left.
func _draw_rewards() -> void:
	var sw := screen_size()
	if _loot_popup > 0.0:
		var a := clampf(_loot_popup / 0.4, 0.0, 1.0)
		var pop := 1.0 + 0.25 * clampf((_loot_popup - PLACEHOLDER_LOOT_POPUP_TIME + 0.25) / 0.25, 0.0, 1.0)
		var text := "%d new card%s!" % [_loot_count, "" if _loot_count == 1 else "s"] if _loot_count > 0 else "No cards..."
		var box := Rect2(Vector2(sw.x * 0.5 - 170, sw.y * 0.22), Vector2(340, 70))
		draw_rect(box, Color(0.99, 0.98, 0.94, 0.92 * a))
		draw_rect(box, Color(1.0, 0.78, 0.2, a), false, 4.0)
		_draw_bold(text, box.position + Vector2(0, 47), box.size.x, int(34 * pop), Color(INK, a))
	if _found_popup > 0.0:
		# Act II: the card just found, big, under a "New card!" banner.
		var size := ART_SIZE * 0.62
		var r := Rect2(Vector2(sw.x * 0.5 - size.x * 0.5, sw.y * 0.16), size)
		draw_rect(r.grow(8), Color(1.0, 0.78, 0.2, 0.45))
		_draw_card(r, _found_id, false, true)
		_draw_bold("New card!", Vector2(r.position.x - 60, r.position.y - 14), r.size.x + 120, 30, INK, Color(1, 1, 1, 0.9))
	if deck.offer.is_empty():
		return
	var top := reward_rect(0).position.y
	_draw_bold("Reward: pick 1 (%d left)" % deck.pending_rewards, Vector2(reward_rect(0).position.x, top - 10), 200, 16, INK, Color(1, 1, 1, 0.8))
	for k in deck.offer.size():
		var r := reward_rect(k)
		if r.has_point(_mouse_pos) or k == reward_focus:
			r.position.y -= 8
		draw_rect(r.grow(5), Color(1.0, 0.78, 0.2, 0.35))
		_draw_card(r, deck.offer[k], k == reward_focus, true)

func draw_dashes(a: Vector2, b: Vector2) -> void:
	var d := a.distance_to(b)
	var dir := (b - a).normalized()
	var t := 0.0
	while t < d:
		draw_line(a + dir * t, a + dir * minf(t + 10, d), INK, 2.0)
		t += 20

func _draw_deck_pile() -> void:
	# A small stack of card backs; greyed when a draw can't happen now.
	var r := deck_rect()
	var can := deck.hand.size() < Deck.MAX_HAND and not deck.draw_pile.is_empty() and Game.can_pay(Deck.draw_cost())
	var ink := INK if can else Color(INK, 0.35)
	if not deck.draw_pile.is_empty():
		for k in range(2, -1, -1):
			var back := Rect2(r.position + Vector2(k * 4, -k * 4), r.size)
			draw_rect(back, Color(0.97, 0.95, 0.9))
			draw_rect(back, ink, false, 2.0)
	else:
		draw_rect(r, ink, false, 2.0)
	draw_string(_font, r.position + Vector2(0, r.size.y * 0.45), "Deck %d" % deck.draw_pile.size(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, ink)
	draw_string(_font, r.position + Vector2(0, r.size.y * 0.75), "Draw: %d" % Deck.draw_cost(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, ink)
	draw_string(_font, r.position + Vector2(0, r.size.y + 20), "Y / Up", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, ink)

const BAR_W := 18.0
const BAR_TOP := 64.0
const MANA_COLOR := Color(0.25, 0.45, 0.95)
const HEALTH_COLOR := Color(0.86, 0.24, 0.24)
func _draw_shredder() -> void:
	# A paper shredder: box with a slot on top and shredded strips below; greyed under SHRED_MIN cards.
	var r := shred_rect()
	var n := deck.hand.size()
	var ink := INK if n >= Deck.SHRED_MIN else Color(INK, 0.35)
	var body := Rect2(r.position + Vector2(0, r.size.y * 0.15), Vector2(r.size.x, r.size.y * 0.45))
	draw_rect(body, Color(0.97, 0.95, 0.9))
	draw_rect(body, ink, false, 2.0)
	draw_line(body.position + Vector2(10, 10), body.position + Vector2(body.size.x - 10, 10), ink, 3.0)
	for k in 6:
		var x := body.position.x + 12 + k * (body.size.x - 24) / 5.0
		draw_line(Vector2(x, body.end.y), Vector2(x + (3 if k % 2 == 0 else -3), body.end.y + r.size.y * 0.3), ink, 2.0)
	draw_string(_font, body.position + Vector2(0, body.size.y * 0.75), "Shred", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, ink)
	draw_string(_font, r.position + Vector2(-30, r.size.y + 4), "+%d%% HP / card" % roundi(Deck.PLACEHOLDER_SHRED_HEAL_FRACTION * 100), HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 60, 14, ink)
	draw_string(_font, r.position + Vector2(0, r.size.y + 20), "X / Down", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, ink)

func _draw_mana() -> void:
	# Left edge, bottom to top, no number: fills with mana and creeps up while it regenerates.
	# Faint marks every 5 mana; an ink drop on top says what it is.
	var r := mana_bar_rect()
	var fill := minf((Game.mana + Game.regen_progress()) / float(Game.MAX_MANA), 1.0)
	_draw_bar(r, fill, MANA_COLOR, 5.0 / Game.MAX_MANA)
	var c := Vector2(r.get_center().x, r.position.y - 20)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -11), c + Vector2(7, 2), c + Vector2(0, 9), c + Vector2(-7, 2)]), MANA_COLOR)
	draw_circle(c + Vector2(0, 2), 7.0, MANA_COLOR)
	draw_arc(c + Vector2(0, 2), 7.0, 0, TAU, 16, INK, 1.5)

func _draw_health() -> void:
	# Right edge, one notch per health point, the number under it and a heart on top.
	if fighter == null:
		return
	var r := health_bar_rect()
	var mx := maxi(fighter.max_health, 1)
	_draw_bar(r, clampf(float(fighter.health) / mx, 0.0, 1.0), HEALTH_COLOR, 1.0 / mx if mx <= 30 else 0.0)
	var c := Vector2(r.get_center().x, r.position.y - 20)
	draw_circle(c + Vector2(-4, -3), 5.0, HEALTH_COLOR)
	draw_circle(c + Vector2(4, -3), 5.0, HEALTH_COLOR)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -1), c + Vector2(9, -1), c + Vector2(0, 9)]), HEALTH_COLOR)
	var txt := "%d/%d" % [fighter.health, fighter.max_health]
	_draw_bold(txt, Vector2(r.end.x - 60, r.end.y + 22), 60, 16, INK, Color(1, 1, 1, 0.8))   # stays on screen

## A pen-outlined tube on paper, filled from the bottom; `notch` = fraction between tick marks (0 = none).
func _draw_bar(r: Rect2, fill: float, col: Color, notch: float) -> void:
	draw_rect(r, Color(0.99, 0.98, 0.94, 0.85))
	if fill > 0.0:
		var h := r.size.y * fill
		draw_rect(Rect2(Vector2(r.position.x, r.end.y - h), Vector2(r.size.x, h)), col)
		draw_line(Vector2(r.position.x + 4, r.end.y - h + 3), Vector2(r.position.x + 4, r.end.y - 3), Color(1, 1, 1, 0.35), 3.0)
	if notch > 0.0:
		var f := notch
		while f < 0.999:
			var y := r.end.y - r.size.y * f
			draw_line(Vector2(r.position.x, y), Vector2(r.position.x + r.size.x * 0.45, y), Color(INK, 0.45), 1.5)
			f += notch
	draw_rect(r, INK, false, 2.0)
	# Confidence: a number for now (DESIGN: no cap, benefits not designed yet).
	draw_string(_font, Vector2(r.position.x, r.position.y - 8), "Confidence %d" % Game.confidence,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)

## Mana: a tall bar on the left edge. Health: the same on the right edge (deck pile sits left of it).
func mana_bar_rect() -> Rect2:
	return Rect2(16, BAR_TOP, BAR_W, screen_size().y - BAR_TOP - 30)

func health_bar_rect() -> Rect2:
	return Rect2(screen_size().x - 16 - BAR_W, BAR_TOP, BAR_W, screen_size().y - BAR_TOP - 54)

func _draw_card_at(i: int) -> void:
	var rect := card_rect(i)
	if _shake.has(i):
		rect.position.x += sin(_shake[i] * 70.0) * 7.0
	if _dragging and i == _press_index:
		rect.position = _mouse_pos - CARD_SIZE * 0.5
	_draw_card(rect, deck.hand[i], i == selected and reward_focus < 0, false, deck.soggy_cost(i))
	if deck.is_soggy(i):
		_draw_soggy(rect, deck.soggy_left(i))
	if deck.is_frozen(i):
		_draw_frozen(rect, deck.frozen_left(i))
	if deck.burn_left(i) > 0.0:
		_draw_burning(rect, deck.burn_left(i))

## Burning: charred brown creeps up from the bottom as time runs out, a flickering flame edge on top of it.
func _draw_burning(rect: Rect2, left: float) -> void:
	var burnt := 1.0 - left / Deck.PLACEHOLDER_BURN_TIME
	var h := rect.size.y * burnt
	var top := rect.end.y - h
	draw_rect(Rect2(Vector2(rect.position.x, top), Vector2(rect.size.x, h)), Color(0.22, 0.12, 0.06, 0.3))
	var t := Time.get_ticks_msec() * 0.001
	var band := minf(top + 8.0, rect.end.y)          # flames lick only along the char line, text stays readable
	var flame := PackedVector2Array([Vector2(rect.end.x, band), Vector2(rect.position.x, band)])
	var n := 9
	for k in n + 1:
		var x := rect.position.x + rect.size.x * k / n
		var lick := (10.0 + 7.0 * sin(t * 11.0 + k * 1.9)) if k % 2 == 0 else 2.0
		flame.append(Vector2(x, top - lick))
	draw_colored_polygon(flame, Color(0.98, 0.5, 0.1, 0.55))
	draw_rect(rect, Color(0.95, 0.4, 0.08), false, 3.0 + sin(t * 17.0) * 1.0)
	_draw_bold("%d" % ceili(left), rect.position + Vector2(rect.size.x - 34, 26), 30, 22, Color(0.95, 0.4, 0.08), Color.WHITE)

## Frozen: pale-blue ice over the card, a few cracks, and the seconds until it thaws.
func _draw_frozen(rect: Rect2, left: float) -> void:
	draw_rect(rect, Color(0.62, 0.84, 1.0, 0.6))
	var ice := Color(0.3, 0.55, 0.85)
	var c := rect.get_center()
	for a in [0.4, 1.7, 2.9, 4.4, 5.5]:
		var d := Vector2.from_angle(a)
		draw_line(c + d * 8, c + d * 40, Color.WHITE, 2.0)
		draw_line(c + d * 40, c + d * 40 + d.rotated(0.7) * 14, Color.WHITE, 1.5)
	draw_rect(rect, ice, false, 3.0)
	draw_circle(c, 22, Color.WHITE)
	draw_arc(c, 22, 0, TAU, 24, ice, 2.5)
	_draw_bold("%d" % ceili(left), c + Vector2(-25, 11), 50, 30, ice)

## Soggy (Bagnata): a wet blue wash with drips running down, and the seconds until it dries. Its cost shows +1.
func _draw_soggy(rect: Rect2, left: float) -> void:
	var water := Color(0.2, 0.5, 0.9)
	draw_rect(rect, Color(0.35, 0.62, 0.95, 0.28))
	var t := Time.get_ticks_msec() * 0.001
	for k in 5:
		var x := rect.position.x + rect.size.x * (0.14 + 0.18 * k)
		var y := rect.position.y + fmod(t * 60.0 + k * 53.0, rect.size.y - 16.0)
		draw_line(Vector2(x, y), Vector2(x, y + 9), water, 2.5)
		draw_circle(Vector2(x, y + 11), 3.5, water)
	draw_rect(rect, water, false, 3.0)
	_draw_bold("%d" % ceili(left), rect.position + Vector2(rect.size.x - 34, 26), 30, 22, water, Color.WHITE)

## `reward`: a loot offer, not a hand card (true cost, never greyed). `extra`: mana added to its cost (soggy).
func _draw_card(rect: Rect2, id: String, is_selected: bool, reward := false, extra := 0) -> void:
	var data := CardLibrary.card(id)
	var free := deck.free_cards > 0 and not reward     # Cavillo: next card costs 0
	var shown_cost: int = 0 if free else data.cost + extra
	var affordable := reward or free or Game.can_pay(data.cost + extra)
	paint_card(self, rect, id, shown_cost, affordable)
	if is_selected:
		draw_rect(rect.grow(2), INK, false, 3.0)
	if aiming and is_selected:
		draw_rect(rect.grow(4), Color(0.95, 0.6, 0.1), false, 3.0)

## One card in the game's format (frame A art + cost, name, description) drawn on any canvas; `alpha` fades it.
static func paint_card(ci: CanvasItem, rect: Rect2, id: String, shown_cost: int, affordable := true, alpha := 1.0) -> void:
	var data := CardLibrary.card(id)
	var font: Font = ThemeDB.fallback_font
	var art_id: String = data.get("art", id)
	if not _art_cache.has(art_id):           # kept loaded: a texture dropped before the frame renders draws white
		_art_cache[art_id] = load("res://assets/cards/%s.png" % art_id)
	var art: Texture2D = _art_cache[art_id]
	var ink := Color(INK, alpha)
	ci.draw_texture_rect(art, Rect2(rect.position + Vector2(4, 5), rect.size), false, Color(0, 0, 0, 0.18 * alpha))
	# the card art (frame A + icon, no text) is 240x340 units; everything on top is placed in those units
	var s := rect.size.x / ART_SIZE.x
	ci.draw_texture_rect(art, rect, false, Color(1, 1, 1, alpha) if affordable else Color(0.72, 0.72, 0.72, alpha))
	# cost: the badge is in the art, grey it out when unaffordable, then the number
	var cc := rect.position + Vector2(40, 44) * s
	if not affordable:
		ci.draw_circle(cc, 23 * s, Color(0.6, 0.6, 0.6, 0.85 * alpha))
	var cost_pos := cc + Vector2(-20, 9) * s
	ci.draw_string_outline(font, cost_pos, str(shown_cost), HORIZONTAL_ALIGNMENT_CENTER, 40 * s, int(26 * s), 3, ink)
	ci.draw_string(font, cost_pos, str(shown_cost), HORIZONTAL_ALIGNMENT_CENTER, 40 * s, int(26 * s), Color(1, 1, 1, alpha))
	# name on the ribbon
	var name_w := 150.0 * s
	var name_size := int(21 * s)
	while name_size > 8 and font.get_string_size(data.name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > name_w:
		name_size -= 1
	var name_pos := rect.position + Vector2(45, 166) * s
	ci.draw_string_outline(font, name_pos, data.name, HORIZONTAL_ALIGNMENT_CENTER, name_w, name_size, 3, ink)
	ci.draw_string(font, name_pos, data.name, HORIZONTAL_ALIGNMENT_CENTER, name_w, name_size, ink)
	# description in the text box
	var text_pos := rect.position + Vector2(42, 202) * s
	ci.draw_multiline_string_outline(font, text_pos, data.text, HORIZONTAL_ALIGNMENT_LEFT, 158.0 * s, int(21 * s), 5, 1, ink)
	ci.draw_multiline_string(font, text_pos, data.text, HORIZONTAL_ALIGNMENT_LEFT, 158.0 * s, int(21 * s), 5, ink)

## Text with a thin outline of its own colour = looks bold. Outline colour defaults to the text colour.
func _draw_bold(text: String, pos: Vector2, width: float, size: int, color: Color, outline := Color(0, 0, 0, 0)) -> void:
	var oc := outline if outline.a > 0.0 else color
	draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, 3, oc)
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)

func _art(id: String) -> Texture2D:
	if not _art_cache.has(id):
		_art_cache[id] = load("res://assets/cards/%s.png" % id)
	return _art_cache[id]

func _draw_icon(id: String, c: Vector2, s: float) -> void:
	match id:
		"rage":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -30) * s, c + Vector2(20, 5) * s, c + Vector2(10, 25) * s,
				c + Vector2(-10, 25) * s, c + Vector2(-20, 5) * s, c + Vector2(-6, -8) * s]), Color(0.9, 0.25, 0.15))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5) * s, c + Vector2(9, 12) * s, c + Vector2(0, 22) * s, c + Vector2(-9, 12) * s]), Color(1, 0.75, 0.2))
		"shield":
			var pts := PackedVector2Array([c + Vector2(-24, -26) * s, c + Vector2(24, -26) * s, c + Vector2(22, 6) * s, c + Vector2(0, 30) * s, c + Vector2(-22, 6) * s])
			draw_colored_polygon(pts, Color(0.55, 0.65, 0.8))
			pts.append(pts[0])
			draw_polyline(pts, INK, 3.0)
		"greed":
			draw_rect(Rect2(c + Vector2(-26, -24) * s, Vector2(30, 42) * s), Color.WHITE)
			draw_rect(Rect2(c + Vector2(-26, -24) * s, Vector2(30, 42) * s), INK, false, 2.0)
			draw_rect(Rect2(c + Vector2(-12, -16) * s, Vector2(30, 42) * s), Color.WHITE)
			draw_rect(Rect2(c + Vector2(-12, -16) * s, Vector2(30, 42) * s), INK, false, 2.0)
			draw_circle(c + Vector2(18, 18) * s, 12 * s, Color(0.95, 0.75, 0.15))
			draw_arc(c + Vector2(18, 18) * s, 12 * s, 0, TAU, 20, Color(0.7, 0.5, 0.05), 2.0)
		"fast_boost":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -26) * s, c + Vector2(6, -26) * s, c + Vector2(6, 8) * s,
				c + Vector2(26, 14) * s, c + Vector2(26, 26) * s, c + Vector2(-10, 26) * s]), Color(0.85, 0.5, 0.1))
			for k in 3:
				draw_line(c + Vector2(-34, -12 + k * 12) * s, c + Vector2(-18, -12 + k * 12) * s, INK, 2.0)
		"palla_ombra":
			draw_circle(c, 26 * s, Color(0.45, 0.2, 0.6, 0.35))
			draw_circle(c, 18 * s, Color(0.18, 0.06, 0.26))
		"anatrasportele":
			draw_circle(c + Vector2(-4, 8) * s, 20 * s, Color(1, 0.85, 0.2))
			draw_circle(c + Vector2(12, -14) * s, 12 * s, Color(1, 0.85, 0.2))
			draw_colored_polygon(PackedVector2Array([c + Vector2(22, -16) * s, c + Vector2(34, -12) * s, c + Vector2(22, -8) * s]), Color(1, 0.5, 0.1))
			draw_circle(c + Vector2(14, -17) * s, 2.5 * s, INK)
