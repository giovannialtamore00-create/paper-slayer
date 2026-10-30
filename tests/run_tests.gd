extends SceneTree
## Headless test runner. Run (from the project folder):
##   Godot_console.exe --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd
## --fixed-fps makes frames run as fast as possible, not in real time. Exit code 1 = a test failed.

const MAX_FRAMES := 600   # cap per test

var _failures := 0
var _main: Node

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await _test_setup()
	await _test_fighter_moves()
	await _test_fighter_api()
	await _test_snip_combo()
	await _test_dash()
	await _test_mana()
	await _test_deck_basics()
	await _test_card_effects()
	await _test_not_enough_mana()
	await _test_aim_race()
	await _test_mouse_drag_teleport()
	await _test_controller_aim()
	await _test_palla_ombra()
	await _test_mana_regen()
	_test_level_layout()
	await _test_level_walkthrough()
	await _test_level_card_teleport()
	await _test_level_camera_above_cards()
	await _test_level_dummies()
	print("RESULT: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(1 if _failures else 0)

func _check(ok: bool, name: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_failures += 1

func _frames(n: int) -> void:
	for i in mini(n, MAX_FRAMES):
		await physics_frame

func _load_main() -> Fighter:
	if _main:
		_main.queue_free()
		await process_frame
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(2)
	return _main.get_node("Fighter")

func _test_setup() -> void:
	print("setup")
	_check(root.has_node("Game") and root.has_node("InputSetup"), "autoloads present")
	for a in ["fighter_left", "fighter_attack", "fighter_dash", "fighter_ability", "cards_play", "cards_cursor_up", "restart"]:
		_check(InputMap.has_action(a), "action " + a)
	var master := AudioServer.get_bus_index("Master")
	_check(AudioServer.is_bus_mute(master), "sound muted by default")
	_check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(master)), 0.3), "volume 30%")

func _test_fighter_moves() -> void:
	print("fighter movement")
	var f := await _load_main()
	var start := f.global_position
	Input.action_press("fighter_right")
	await _frames(30)
	Input.action_release("fighter_right")
	_check(f.global_position.x > start.x + 100, "moves right (%.0f px)" % (f.global_position.x - start.x))
	Input.action_press("fighter_left")
	await _frames(400)
	Input.action_release("fighter_left")
	_check(f.global_position.x > 24 and f.global_position.x < 70, "stopped by left wall (x=%.0f)" % f.global_position.x)

func _test_fighter_api() -> void:
	print("fighter API")
	var f := await _load_main()
	f.take_damage(3)
	_check(f.health == 7, "take 3 damage -> 7")
	f.damage_reduction = 1
	f.take_damage(3)
	_check(f.health == 5, "damage reduction 1 -> 5")
	f.heal_full()
	_check(f.health == f.max_health, "heal_full")
	f.equip("weapon", "gummy_sword")
	_check(f.equipment.get("weapon") == "gummy_sword", "equip weapon")
	f.add_ability("palla_ombra")
	f.add_ability("palla_ombra")
	_check(f.abilities.size() == 1, "ability added once")
	f.teleport_to(Vector2(900, 200))
	_check(f.global_position == Vector2(900, 200), "teleport")
	f.damage_reduction = 0
	f.take_damage(99)
	_check(f.dead, "dies at 0 hp")

func _enemy_at(pos: Vector2) -> Node2D:
	var e: Node2D = load("res://tests/fake_enemy.gd").new()
	e.global_position = pos
	_main.add_child(e)
	return e

func _test_snip_combo() -> void:
	print("snip combo (Square / J)")
	var f := await _load_main()
	var c := Vector2(640, 360)
	f.teleport_to(c)
	f.facing = Vector2.RIGHT
	var front := _enemy_at(c + Vector2(60, 0))
	var behind := _enemy_at(c + Vector2(-60, 0))
	var side := _enemy_at(c + Vector2(0, 70))
	var far := _enemy_at(c + Vector2(150, 0))
	await _press("fighter_attack")
	_check(f.combo_step == 1 and f.is_attacking(), "snip 1 starts at once")
	_check(front.hits == 1 and behind.hits == 0 and side.hits == 0 and far.hits == 0, "snip hits only the enemy in front")
	await _frames(10)
	await _press("fighter_attack")
	_check(f.combo_step == 2 and front.hits == 2 and behind.hits == 0, "snip 2 continues the combo")
	await _frames(10)
	await _press("fighter_attack")
	_check(f.combo_step == 3, "third press = spin cut")
	_check(front.hits == 3 and behind.hits == 1 and side.hits == 1 and far.hits == 0, "spin cut hits all around, not far away")
	await _frames(20)
	_check(f.combo_step == 0, "combo ends after the spin cut")
	await _press("fighter_attack")
	_check(f.combo_step == 1, "next press starts a new combo")
	await _frames(45)
	_check(f.combo_step == 0, "combo resets when the window runs out")
	await _press("fighter_attack")
	await _press("fighter_attack")    # pressed mid-swing: buffered
	await _frames(10)
	_check(f.combo_step == 2 and front.hits == 6, "press during a swing is buffered, not lost")
	await _frames(45)
	f.attack_damage = 2
	var before: int = front.damage_taken
	await _press("fighter_attack")
	_check(front.damage_taken - before == 2, "snip deals attack_damage (cards change it)")

func _test_dash() -> void:
	print("dash (Cross / Space)")
	var f := await _load_main()
	var c := Vector2(640, 360)
	f.teleport_to(c)
	f.facing = Vector2.RIGHT
	await _press("fighter_dash")
	await _frames(15)
	_check(absf(f.global_position.x - c.x - Fighter.PLACEHOLDER_DASH_DISTANCE) < 2.0 and absf(f.global_position.y - c.y) < 1.0,
		"dash covers its distance in the facing direction (%.0f px)" % (f.global_position.x - c.x))
	var p := f.global_position
	await _press("fighter_dash")
	await _frames(10)
	_check(f.global_position == p, "cooldown blocks a second dash right away")
	await _frames(30)
	Input.action_press("fighter_up")
	await _press("fighter_dash")
	await _frames(8)
	Input.action_release("fighter_up")
	_check(p.y - f.global_position.y > Fighter.PLACEHOLDER_DASH_DISTANCE, "dash goes where the stick points (%.0f px up)" % (p.y - f.global_position.y))
	await _frames(30)
	f.teleport_to(Vector2(70, 360))
	f.facing = Vector2.LEFT
	await _press("fighter_dash")
	await _frames(15)
	_check(f.global_position.x > 40 and f.global_position.x < 50, "dash stops at the wall (x=%.0f)" % f.global_position.x)
	await _frames(30)
	f.teleport_to(c)
	await _press("fighter_attack")
	_check(f.is_attacking(), "attacking")
	await _press("fighter_dash")
	_check(not f.is_attacking() and f.combo_step == 0 and f.is_dashing(), "dash cancels the attack")
	var snips := [0]
	f.snipped.connect(func(_s, _h): snips[0] += 1)
	await _press("fighter_attack")    # mid-dash
	_check(snips[0] == 0, "no snip while dashing")
	await _frames(15)
	_check(snips[0] == 1, "snip pressed mid-dash comes out when the dash ends")
	f.take_damage(99)
	await _frames(40)
	_check(not f.dash(), "dead fighter cannot dash")

func _test_level_dummies() -> void:
	print("level 1: training dummies")
	var d := await _load_level()
	var dummies := d.view.get_children().filter(func(n): return n is TrainingDummy)
	_check(dummies.size() == 3, "3 training dummies in the ground floor hall")
	var dummy: TrainingDummy = dummies[0]
	d.fighter.teleport_to(dummy.global_position + Vector2(-50, 0))
	d.fighter.facing = Vector2.RIGHT
	await _press("fighter_attack")
	_check(dummy.hits == 1 and dummy.damage_taken == 1, "snip hits a dummy")
	d.go_to_floor(1, LevelData.FLOORS[0].stairs[0].arrive)
	await _frames(2)
	_check(d.view.get_children().filter(func(n): return n is TrainingDummy).is_empty(), "no dummies on the Law floor")

func _test_mana() -> void:
	print("shared mana")
	var game = root.get_node("Game")
	game.reset()
	_check(game.mana == 10, "starts at 10")
	_check(game.spend_mana(4) and game.mana == 6, "spend 4 -> 6")
	_check(not game.spend_mana(7) and game.mana == 6, "can't spend 7 with 6, nothing spent")
	game.add_mana(-10)
	_check(game.mana == 0, "losing mana clamps at 0")
	game.add_mana(50)
	_check(game.mana == 10, "gaining clamps at 10")

# ---------- cards ----------

## Loads main and gives Player B a known hand. Mana full.
func _cards(hand: Array, pile: Array = ["rage", "rage", "rage", "rage", "rage"]) -> Dictionary:
	var f := await _load_main()
	var game = root.get_node("Game")
	var deck = _main.deck
	deck.hand.assign(hand)
	deck.draw_pile.assign(pile)
	game.reset()
	return {"f": f, "game": game, "deck": deck, "ui": _main.hand_ui}

func _test_deck_basics() -> void:
	print("deck basics")
	await _load_main()
	var deck = _main.deck
	_check(deck.hand.size() == 4, "4 cards drawn at start")
	_check(deck.draw_pile.size() == 12, "12 left in deck (16 total)")
	var c := await _cards(["greed", "fast_boost", "rage", "rage"])
	var r = c.deck.play(2, {"fighter": c.f})
	_check(r == 0 and c.game.mana == 7, "play Rage: pays 3 mana")
	_check(c.deck.hand.size() == 4 and c.deck.draw_pile.size() == 4, "played card gone, drew 1 after")
	c.deck.play(0, {"fighter": c.f})
	c.deck.play(0, {"fighter": c.f})
	_check(c.game.mana == 3, "several cards in a row while mana lasts (7-2-2=3)")
	c.deck.add_card("heal")
	_check("heal" in c.deck.draw_pile, "fighter can add a card to the deck")

func _test_card_effects() -> void:
	print("card effects")
	var c := await _cards(["heal", "rage", "shield", "greed", "gummy_sword", "fast_boost", "palla_ombra"], ["rage", "rage", "rage", "rage", "rage", "rage", "rage", "rage", "rage", "rage"])
	var f: Fighter = c.f
	var deck = c.deck
	f.take_damage(6)
	deck.play(deck.hand.find("heal"), {"fighter": f})
	_check(f.health == f.max_health, "Heal refills health")
	deck.play(deck.hand.find("rage"), {"fighter": f})
	_check(f.attack_damage == 2, "Rage +1 damage")
	c.game.reset()
	deck.play(deck.hand.find("shield"), {"fighter": f})
	f.take_damage(3)
	_check(f.health == f.max_health - 2, "Shield: a 3 damage hit does 2")
	var before: int = deck.hand.size()
	deck.play(deck.hand.find("greed"), {"fighter": f})
	_check(deck.hand.size() == before - 1 + 2 + 1, "Greed draws 2 (+1 for playing)")
	c.game.reset()
	deck.play(deck.hand.find("gummy_sword"), {"fighter": f})
	_check(f.equipment.get("weapon") == "gummy_sword" and f.has_node("EquipmentVisual"), "Gummy Sword equipped and drawn")
	var speed := f.move_speed
	deck.play(deck.hand.find("fast_boost"), {"fighter": f})
	_check(f.equipment.get("boots") == "fast_boots" and f.move_speed == speed + 60, "Fast Boost: boots, +60 px/s")
	c.game.reset()
	deck.play(deck.hand.find("palla_ombra"), {"fighter": f})
	_check("palla_ombra" in f.abilities and f.has_node("PallaOmbra"), "Palla ombra ability given")
	_check(not "heal" in deck.hand or deck.hand.count("heal") == 0, "played cards are gone")

func _test_not_enough_mana() -> void:
	print("not enough mana")
	var c := await _cards(["heal", "rage"])
	c.game.add_mana(-7)
	var r = c.ui.try_play(0, {})
	_check(r == 1, "Heal (4) with 3 mana is refused")
	_check(c.deck.hand == ["heal", "rage"] and c.game.mana == 3, "card stays in hand, no mana spent")

func _test_aim_race() -> void:
	print("mana lost while aiming")
	var c := await _cards(["anatrasportele"])
	var f: Fighter = c.f
	var start := f.global_position
	c.ui.activate(0)
	_check(c.ui.aiming, "Anatrasportele starts aiming, nothing paid yet")
	_check(c.game.mana == 10, "mana untouched while aiming")
	c.game.add_mana(-9)
	var r = c.ui.confirm_aim(Vector2(300, 200))
	_check(r == 1 and c.deck.hand == ["anatrasportele"], "fighter used mana: card not played, stays in hand")
	_check(f.global_position == start, "fighter not teleported")

func _mouse(type: String, pos: Vector2, pressed := false) -> void:
	var ev: InputEventMouse
	if type == "move":
		ev = InputEventMouseMotion.new()
	else:
		ev = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
	ev.position = pos
	ev.global_position = pos
	root.push_input(ev, true)
	await _frames(2)

func _test_mouse_drag_teleport() -> void:
	print("mouse: drag Anatrasportele onto the map")
	var c := await _cards(["rage", "anatrasportele"])
	var card_center: Vector2 = c.ui.card_rect(1).get_center()
	await _mouse("button", card_center, true)
	await _mouse("move", card_center + Vector2(0, -40))
	await _mouse("move", Vector2(900, 200))
	await _mouse("button", Vector2(900, 200), false)
	_check(c.f.global_position == Vector2(900, 200), "fighter teleported to drop spot (%s)" % c.f.global_position)
	_check(c.deck.hand.size() == 2 and c.game.mana == 8, "card gone, drew 1, paid 2")
	var rage_center: Vector2 = c.ui.card_rect(0).get_center()
	await _mouse("button", rage_center, true)
	await _mouse("button", rage_center, false)
	_check(c.f.attack_damage == 2, "click plays an instant card")

func _press(action: String) -> void:
	Input.action_press(action)
	await _frames(1)
	Input.action_release(action)
	await _frames(1)

func _test_controller_aim() -> void:
	print("controller: aim and confirm")
	var c := await _cards(["shield", "anatrasportele"])
	var start: Vector2 = c.f.global_position
	await _press("cards_right")
	_check(c.ui.selected == 1, "D-pad right selects next card")
	await _press("cards_play")
	_check(c.ui.aiming, "A starts aiming")
	Input.action_press("cards_cursor_right")
	await _frames(30)
	Input.action_release("cards_cursor_right")
	await _press("cards_play")
	_check(c.f.global_position.x > start.x + 250, "A confirms: fighter teleported right (%.0f px)" % (c.f.global_position.x - start.x))
	await _press("cards_left")
	await _press("cards_play")
	_check(c.f.damage_reduction == 1, "A plays the selected instant card")

func _test_palla_ombra() -> void:
	print("Palla ombra")
	var c := await _cards(["palla_ombra"])
	var f: Fighter = c.f
	c.deck.play(0, {"fighter": f})
	var enemy: Node2D = load("res://tests/fake_enemy.gd").new()
	enemy.global_position = f.global_position + Vector2(200, 0)
	_main.add_child(enemy)
	await _press("fighter_ability")
	await _frames(30)
	_check(enemy.hits == 1, "Triangle shoots, ball hits enemy")
	await _press("fighter_ability")
	await _frames(30)
	_check(enemy.hits == 1, "second shot blocked by cooldown")
	await _frames(540)
	await _press("fighter_ability")
	await _frames(30)
	_check(enemy.hits == 2, "ready again after 10 s")

func _test_mana_regen() -> void:
	print("mana refill")
	var c := await _cards([])
	c.game.add_mana(-5)
	await _frames(121)
	_check(c.game.mana == 6, "+1 mana after 2 s (mana=%d)" % c.game.mana)
	await _frames(600)
	_check(c.game.mana == 10, "never above 10")

# ---------- Level 1: dungeon ----------

const WALK_FRAME_CAP := 3000   # cap per walk

func _load_level() -> Dungeon:
	if _main:
		_main.queue_free()
		await process_frame
	_main = load("res://scenes/level_1.tscn").instantiate()
	root.add_child(_main)
	await _frames(2)
	return _main.get_node("Dungeon")

func _floor_view(i: int) -> FloorView:
	var v := FloorView.new()
	v.build(LevelData.FLOORS[i])
	return v

## Walkable tiles reachable from `from` (4 directions).
func _reachable(v: FloorView, from: Vector2i) -> Dictionary:
	var seen := {from: true}
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var t: Vector2i = todo.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = t + d
			if v.walkable.has(n) and not seen.has(n):
				seen[n] = true
				todo.append(n)
	return seen

func _room_target(v: FloorView, room: Dictionary) -> Vector2i:
	var c: Vector2 = Vector2(room.rect.get_center())
	var best := Vector2i(-1, -1)
	for t in v.walkable:
		if v.room_of.get(t, "") == room.id and (best.x < 0 or Vector2(t).distance_to(c) < Vector2(best).distance_to(c)):
			best = t
	return best

func _test_level_layout() -> void:
	print("level 1 layout")
	var floors := LevelData.FLOORS
	_check(floors.size() == 3, "3 floors")
	_check(floors.map(func(f): return f.rooms.size()) == [1, 4, 4], "rooms per floor: 1, 4, 4")
	_check(floors[0].rooms[0].id == "auditorium", "ground floor room is the auditorium")
	var patterns := {}
	for i in floors.size():
		var v := _floor_view(i)
		var entry: Vector2i = floors[0].start if i == 0 else floors[i - 1].stairs.filter(func(s): return s.to == i)[0].arrive
		var reach := _reachable(v, entry)
		_check(reach.size() == v.walkable.size(), "%s: every free tile reachable (%d/%d)" % [floors[i].name, reach.size(), v.walkable.size()])
		for r in floors[i].rooms:
			_check(r.obstacles.size() > 0, "%s has obstacles" % r.name)
			var ok := true
			for o in r.obstacles:
				for t in v._tiles(o[1]):
					ok = ok and v.room_of.get(t, "") == r.id
			_check(ok, "%s obstacles sit inside the room" % r.name)
			patterns[str(r.cuts) + str(r.obstacles.map(func(o): return [o[0], o[1].position - r.rect.position, o[1].size]))] = true
		for s in floors[i].stairs:
			var target := _floor_view(s.to)
			_check(target.walkable.has(s.arrive) and not s.rect.has_point(s.arrive), "%s stairs %s land on a free tile" % [floors[i].name, s.dir])
			target.free()
			_check(reach.has(s.rect.position), "%s stairs %s reachable" % [floors[i].name, s.dir])
		v.free()
	_check(patterns.size() == 9, "all 9 rooms have a different layout")

## Walks the fighter along a tile path (A*), steering with the real movement input.
## Stops early if the floor changes (stairs). Returns the rooms it passed through.
func _walk(d: Dungeon, target: Vector2i, visited: Dictionary) -> bool:
	var f := d.fighter
	var astar := AStarGrid2D.new()
	astar.region = Rect2i(Vector2i(-1, -1), d.view.size + Vector2i(2, 2))
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.update()
	for y in range(-1, d.view.size.y + 1):
		for x in range(-1, d.view.size.x + 1):
			astar.set_point_solid(Vector2i(x, y), not d.view.walkable.has(Vector2i(x, y)))
	var path := astar.get_id_path(FloorView.tile_at(f.global_position), target)
	if path.is_empty():
		return false
	var start_floor := d.floor_index
	var frames := 0
	var i := 0
	var last_pos := f.global_position
	var stuck := 0
	while i < path.size() and frames < WALK_FRAME_CAP:
		var goal := FloorView.tile_center(path[i])
		var to := goal - f.global_position
		if to.length() < 6.0:
			i += 1
			continue
		var dir := to.normalized()
		for a in ["fighter_left", "fighter_right", "fighter_up", "fighter_down"]:
			Input.action_release(a)
		if dir.x < 0: Input.action_press("fighter_left", -dir.x)
		if dir.x > 0: Input.action_press("fighter_right", dir.x)
		if dir.y < 0: Input.action_press("fighter_up", -dir.y)
		if dir.y > 0: Input.action_press("fighter_down", dir.y)
		await physics_frame
		frames += 1
		var room := d.room_at(f.global_position)
		if room != "":
			visited[room] = true
		if d.floor_index != start_floor:
			break
		stuck = stuck + 1 if f.global_position.distance_to(last_pos) < 0.5 else 0
		last_pos = f.global_position
		if stuck > 60:
			break
	for a in ["fighter_left", "fighter_right", "fighter_up", "fighter_down"]:
		Input.action_release(a)
	await _frames(2)
	return d.floor_index != start_floor or FloorView.tile_at(f.global_position) == target

func _test_level_walkthrough() -> void:
	print("level 1 walk-through (real movement)")
	var d := await _load_level()
	var visited := {}
	_check(d.floor_index == 0 and FloorView.tile_at(d.fighter.global_position) == LevelData.FLOORS[0].start, "starts in the ground floor hall")
	_check(d.camera != null and d.camera.is_current(), "camera follows the fighter")
	var route := [[0, "up"], [1, "up"], [2, "down"], [1, "down"]]
	for step in route:
		var fi: int = step[0]
		_check(d.floor_index == fi, "on %s" % LevelData.FLOORS[fi].name)
		if d.floor_index != fi:
			return
		for r in LevelData.FLOORS[fi].rooms:
			if visited.has(r.id):
				continue
			var ok := await _walk(d, _room_target(d.view, r), visited)
			_check(ok, "walked into %s" % r.name)
		var stair: Dictionary = LevelData.FLOORS[fi].stairs.filter(func(s): return s.dir == step[1])[0]
		await _walk(d, stair.rect.get_center(), visited)
		_check(d.floor_index == stair.to, "%s stairs %s -> %s" % [LevelData.FLOORS[fi].name, step[1], LevelData.FLOORS[stair.to].name])
		_check(FloorView.tile_at(d.fighter.global_position) == stair.arrive, "arrived next to the stairs")
	var all_rooms := 0
	for fl in LevelData.FLOORS:
		all_rooms += fl.rooms.size()
	_check(visited.size() == all_rooms, "visited all %d rooms (%d)" % [all_rooms, visited.size()])
	_check(d.floor_index == 0, "back on the ground floor")

func _test_level_card_teleport() -> void:
	print("level 1: card aim with a moving camera")
	var d := await _load_level()
	var ui = _main.get_node("Cards/CardHand")   # untyped: card scripts use the Game autoload
	var deck = _main.deck
	deck.draw_pile.clear()
	deck.hand.assign(["anatrasportele"])
	var f := d.fighter
	var aim_screen := Vector2(500, 300)
	var target_world: Vector2 = ui.to_world(aim_screen)
	_check(target_world.distance_to(aim_screen) > 100.0, "camera has moved the map (screen != world)")
	ui.activate(0)
	ui.confirm_aim(aim_screen)
	_check(f.global_position.distance_to(target_world) < 1.0, "teleport lands where B aimed on screen (%s vs %s)" % [f.global_position, target_world])

func _test_level_camera_above_cards() -> void:
	print("level 1: fighter centred above the card hand")
	var d := await _load_level()
	var ui = _main.get_node("Cards/CardHand")
	d.go_to_floor(1, Vector2i(28, 18))    # middle of the Law corridor, away from the map edges
	await _frames(30)
	var on_screen: Vector2 = ui.to_screen(d.fighter.global_position)
	var free_h: float = ui.hand_top()
	_check(absf(on_screen.y - free_h * 0.5) < 3.0, "fighter in the middle of the space above the cards (y=%.0f, want %.0f)" % [on_screen.y, free_h * 0.5])
	_check(absf(on_screen.x - ui.screen_size().x * 0.5) < 3.0, "fighter centred left-right (x=%.0f)" % on_screen.x)
	d.go_to_floor(1, Vector2i(28, 33))    # bottom of the Moot Court: the map must scroll so it is not under the cards
	await _frames(30)
	var bottom_wall: Vector2 = ui.to_screen(Vector2(0, 36 * LevelData.TILE))
	_check(bottom_wall.y <= free_h + 1.0, "bottom wall of the floor shows above the cards (y=%.0f)" % bottom_wall.y)
