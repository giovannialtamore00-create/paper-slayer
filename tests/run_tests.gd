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
