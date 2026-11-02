extends SceneTree
## Playtest bot (not part of the test suite): plays Law and History rooms like a so-so player and logs what happens.
## Fighter: walks in (pathfinding), goes for the nearest mob, snip combo when close, dashes when hurt.
## Card player: buys a card when the hand is small, plays an affordable card every ~2 s (Ordine on the nearest mob).
## Capped: PER_ROOM_CAP frames per room, MAX_DEATHS per room. Headless and silent:
##   $G --headless --path . --fixed-fps 60 -s res://tests/playtest_bot.gd

const PER_ROOM_CAP := 60 * 90          # 90 s of game time per room
const MAX_DEATHS := 2
const TOTAL_CAP := 60 * 60 * 15        # 15 min of game time overall

var _main: Node
var d: Dungeon
var f: Fighter
var _frames_total := 0
var _astar: AStarGrid2D
var _astar_floor := -1
var _log: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _say(s: String) -> void:
	print(s)
	_log.append(s)

func _run() -> void:
	_main = load("res://scenes/level_1.tscn").instantiate()
	root.add_child(_main)
	await _frames(3)
	d = _main.get_node("Dungeon")
	f = d.fighter
	var deaths_total := 0
	for fi in [1, 2]:
		var arrive: Vector2i = LevelData.FLOORS[0].stairs[0].arrive if fi == 1 else LevelData.FLOORS[1].stairs.filter(func(s): return s.to == 2)[0].arrive
		d.go_to_floor(fi, arrive)
		await _frames(3)
		for r in LevelData.FLOORS[fi].rooms:
			if not r.has("mobs"):
				continue
			deaths_total += await _play_room(r)
			if _frames_total > TOTAL_CAP:
				break
	_say("TOTAL: %.0f s game time, %d deaths, fighter HP %d/%d, deck %d, played %d" % [_frames_total / 60.0, deaths_total,
		f.health, f.max_health, _main.deck.draw_pile.size(), _main.deck.played.size()])
	FileAccess.open("user://playtest_bot.log", FileAccess.WRITE).store_string("\n".join(_log))
	quit()

func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		_frames_total += 1

func _release_all() -> void:
	for a in ["fighter_left", "fighter_right", "fighter_up", "fighter_down", "fighter_attack_1", "fighter_dash"]:
		Input.action_release(a)

func _nav() -> AStarGrid2D:
	if _astar_floor != d.floor_index:
		_astar = AStarGrid2D.new()
		_astar.region = Rect2i(Vector2i(-1, -1), d.view.size + Vector2i(2, 2))
		_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_astar.update()
		for y in range(-1, d.view.size.y + 1):
			for x in range(-1, d.view.size.x + 1):
				_astar.set_point_solid(Vector2i(x, y), not d.view.walkable.has(Vector2i(x, y)))
		_astar_floor = d.floor_index
	return _astar

## One step of movement toward a world point (path around furniture).
func _step_toward(goal: Vector2) -> void:
	var from := FloorView.tile_at(f.global_position)
	var to := FloorView.tile_at(goal)
	var path := _nav().get_id_path(from, to) if _nav().is_in_boundsv(from) and _nav().is_in_boundsv(to) else []
	var wp := goal
	if path.size() > 2:
		wp = FloorView.tile_center(path[1])
	var dir := (wp - f.global_position).normalized()
	for a in ["fighter_left", "fighter_right", "fighter_up", "fighter_down"]:
		Input.action_release(a)
	if dir.x < -0.2: Input.action_press("fighter_left", -dir.x)
	if dir.x > 0.2: Input.action_press("fighter_right", dir.x)
	if dir.y < -0.2: Input.action_press("fighter_up", -dir.y)
	if dir.y > 0.2: Input.action_press("fighter_down", dir.y)

func _play_room(r: Dictionary) -> int:
	var hp_start := f.health
	var start_frames := _frames_total
	var deaths := 0
	var hits_taken := 0
	var damage_taken := 0
	var played := 0
	var refused := {}
	var hp_cb := func(h, _mx): pass
	var dmg_cb := func(amount): hits_taken += 1; damage_taken += amount
	if f.has_signal("damaged"):
		f.damaged.connect(dmg_cb)
	var card_t := 0
	var low_mana_frames := 0
	var target_tile := Vector2i(-1, -1)
	var best := 1e9
	for t in d.view.walkable:
		if d.view.room_of.get(t, "") == r.id:
			var dist: float = Vector2(t).distance_to(Vector2(r.rect.get_center()))
			if dist < best:
				best = dist
				target_tile = t
	var was_dead := false
	while _frames_total - start_frames < PER_ROOM_CAP:
		if d.cleared.has(r.id):
			break
		if f.dead:
			if not was_dead:
				deaths += 1
				was_dead = true
			_release_all()
			await _frames(1)
			if deaths > MAX_DEATHS:
				break
			continue
		was_dead = false
		var mobs: Array = d.view.living_mobs(r.id)
		var in_room: bool = d.room_at(f.global_position) == r.id
		if not in_room or mobs.is_empty():
			_step_toward(FloorView.tile_center(target_tile))
		else:
			var near: Node2D = mobs[0]
			for m in mobs:
				if m.global_position.distance_to(f.global_position) < near.global_position.distance_to(f.global_position):
					near = m
			var dist: float = near.global_position.distance_to(f.global_position)
			if dist > 55.0:
				_step_toward(near.global_position)
			else:
				for a in ["fighter_left", "fighter_right", "fighter_up", "fighter_down"]:
					Input.action_release(a)
				var dir := (near.global_position - f.global_position).normalized()
				f.facing = dir
				if _frames_total % 8 == 0:
					Input.action_press("fighter_attack_1")
				else:
					Input.action_release("fighter_attack_1")
			if f.health <= f.max_health * 0.3 and _frames_total % 90 == 0:
				Input.action_press("fighter_dash")
			else:
				Input.action_release("fighter_dash")
			# card player
			card_t += 1
			var game = root.get_node("Game")
			if game.mana <= 2:
				low_mana_frames += 1
			if card_t >= 120:
				card_t = 0
				var res := _card_turn(near)
				if res == "played":
					played += 1
				elif res != "":
					refused[res] = refused.get(res, 0) + 1
		await _frames(1)
	_release_all()
	if f.has_signal("damaged") and f.damaged.is_connected(dmg_cb):
		f.damaged.disconnect(dmg_cb)
	var secs := (_frames_total - start_frames) / 60.0
	var status := "CLEARED" if d.cleared.has(r.id) else "NOT CLEARED"
	_say("%s [%s] %s in %.0f s | hits taken %d (%d dmg), deaths %d | cards played %d, refused %s | low mana %.0f s" %
		[r.name, LevelData.FLOORS[d.floor_index].name, status, secs, hits_taken, damage_taken, deaths, played, refused, low_mana_frames / 60.0])
	if not d.cleared.has(r.id):
		for m in d.view.living_mobs(r.id):          # move on like a player who gave up; the bot needs the next room
			m.take_damage(9999)
		await _frames(5)
	return deaths

## B's turn: buy a card if the hand is small, else play the first card that works. Returns "played", a refusal, or "".
func _card_turn(near: Node2D) -> String:
	var ui = _main.get_node("Cards/CardHand")
	var deck = _main.deck
	var game = root.get_node("Game")
	if deck.hand.size() < 3 and game.mana >= _main.deck.draw_cost() + 2:
		ui.buy_draw()
		return ""
	for i in deck.hand.size():
		var id: String = deck.hand[i]
		if _cl().play_cost(id, {"fighter": f, "deck": deck}) > game.mana:
			continue
		var kind: String = _cl().target_kind(id)
		var ctx := {}
		if kind == "enemy":
			ctx["target"] = near.global_position
		elif kind == "map":
			continue                                   # the bot doesn't teleport
		elif kind == "played":
			continue
		var res = ui.try_play(i, ctx)
		if res == 0:
			return "played"
		var why: String = _cl().refusal(id, ctx.merged({"fighter": f, "deck": deck})) if res == 2 else str(res)
		return why if why != "" else "refused"
	return "no affordable card" if not deck.hand.is_empty() else "empty hand"

## Card scripts can't be named here (this script compiles before the Game autoload exists): load at run time.
func _cl() -> Script:
	return load("res://scripts/cards/card_library.gd")
