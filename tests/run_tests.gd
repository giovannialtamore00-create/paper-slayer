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
	await _test_mana()
	await _test_deck_basics()
	await _test_card_effects()
	await _test_not_enough_mana()
	await _test_aim_race()
	await _test_mouse_drag_teleport()
	await _test_controller_aim()
	await _test_palla_ombra()
	await _test_mana_regen()
	_test_card_art()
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

func _test_card_art() -> void:
	print("card art")
	for id in CardLibrary.ids():
		var tex = load("res://assets/cards/%s.png" % id)
		_check(tex is Texture2D, "card art loads: " + id)
