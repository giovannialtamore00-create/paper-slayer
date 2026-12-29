extends SceneTree
## Headless test runner. Run (from the project folder):
##   Godot_console.exe --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd
## --fixed-fps makes frames run as fast as possible, not in real time. Exit code 1 = a test failed.

const MAX_FRAMES := 600   # cap per test
const WAKE_FRAMES := 900  # a room's mobs notice her one after the other (Mob.alert_all): cap on waiting for all

var _failures := 0
var _main: Node

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await _test_setup()
	_test_sound_system()
	await _test_fighter_moves()
	await _test_hero_art()
	await _test_fighter_api()
	await _test_snip_combo()
	await _test_left_click_attack()
	await _test_hit_feel()
	await _test_hurt_cue()
	await _test_boost_fx()
	await _test_eating()
	await _test_windup()
	await _test_combat_feel()
	await _test_dash()
	await _test_attack_lunge()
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
	await _test_headset_chick()
	await _test_bidello()
	await _test_proud_mom()
	_test_mob_art()
	_test_mob_spawns()
	await _test_mob_attacks()
	_test_history_art_and_spawns()
	await _test_history_attacks()
	await _test_room_locks()
	await _test_mob_ai()
	await _test_death_respawn()
	_test_card_art()
	await _test_author_cards()
	await _test_stagista()
	await _test_two_followers()
	await _test_ruggito()
	await _test_incoraggiamento()
	await _test_rotolata_roll()
	await _test_law_cards()
	await _test_law_enemy_cards()
	await _test_history_cards()
	await _test_appello()
	await _test_weapon_slots()
	await _test_hammer()
	await _test_card_levels()
	await _test_weapon_swap()
	await _test_hammer_throw()
	await _test_terremoto()
	await _test_paper_balls()
	await _test_action_mana()
	_test_damage_categories()
	await _test_limited_buffs()
	await _test_hammer_wall()
	await _test_fighter_card_sounds()
	await _test_mob_room_sounds()
	await _test_burning_cards()
	await _test_frozen_cards()
	await _test_element_mobs()
	await _test_boss_core()
	await _test_boss_spells()
	await _test_boss_room()
	await _test_front_door()
	await _test_act_break()
	await _test_forget_cards()
	await _test_act2_start()
	_test_level2_layout()
	await _test_level2_walkthrough()
	await _test_level2_ground()
	await _test_level2_gates()
	_test_kinder_spawns()
	await _test_soggy_cards()
	await _test_kinder_car_tower()
	await _test_kinder_teddy()
	await _test_kinder_duck_bubbles()
	await _test_kinder_glue_dough()
	await _test_kinder_rooms()
	await _test_toy_chest_steals()
	await _test_toy_chest_fight()
	await _test_sala_giochi()
	_test_playground_spawns()
	await _test_playground_worms()
	await _test_playground_big_worm()
	await _test_playground_snail()
	await _test_playground_dandelion()
	await _test_playground_bucket()
	await _test_playground_rooms()
	await _test_boss_clones()
	await _test_loot_piles()
	await _test_loot_rewards()
	await _test_online_lockstep()
	await _test_online_slot_buttons()
	await _test_online_cards()
	await _test_online_same_game()
	await _test_online_same_fight()
	await _test_online_resync_and_leave()
	await _test_online_shared_fight()
	await _test_online_slow_loading_partner()
	await _test_online_host_migration()
	await _test_online_rejoin_as_guest()
	await _test_online_rejoin_from_menu()
	await _test_online_lobby()
	_test_menu_scene()
	_test_kindergarten_art()
	await _test_kinder_cards_basics()
	await _test_kinder_weapons()
	await _test_switch_cards_and_hammer_upgrades()
	await _test_weapon_upgrades()
	await _test_kinder_balloon()
	await _test_kinder_crowd_cards()
	await _test_kinder_followers()
	await _test_kinder_finding()
	await _test_birthday_party()
	await _test_card_bot()
	await _test_fighter_bot()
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
	root.get_node("Feel").enabled = false   # hit stop would shift exact frame counts; _test_hit_feel turns it on
	Mob.windup_scale = 0.0                  # attacks at the drawing's own times; _test_windup turns it on
	_check(root.has_node("Game") and root.has_node("InputSetup"), "autoloads present")
	for a in ["fighter_left", "fighter_attack_1", "fighter_dash", "fighter_ability_1", "cards_play", "cards_cursor_up", "restart"]:
		_check(InputMap.has_action(a), "action " + a)
	var master := AudioServer.get_bus_index("Master")
	_check(AudioServer.is_bus_mute(master), "sound muted by default")
	_check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(master)), 0.3), "volume 30%")

func _test_sound_system() -> void:
	print("sound system")
	var sfx = root.get_node_or_null("Sfx")
	_check(sfx != null, "Sfx autoload present")
	if sfx == null:
		return
	for a in ["sound_mute", "sound_down", "sound_up", "sound_board"]:
		_check(InputMap.has_action(a), "action " + a)
	# Nothing can bypass the mute: one bus only, every player on it.
	_check(AudioServer.bus_count == 1, "only the Master bus exists")
	var all_master := true
	var players := 0
	for p in sfx.find_children("*", "AudioStreamPlayer", true, false):
		players += 1
		all_master = all_master and p.bus == "Master"
	_check(players > 0 and all_master, "every sound player uses the Master bus (%d)" % players)
	_check(sfx.is_muted() and is_equal_approx(sfx.volume(), 0.3), "still muted at 30% after Sfx starts")
	# Sounds made in code
	_check(sfx.sounds.size() >= 15 and sfx.sounds.has("tick"), "%d sounds made in code" % sfx.sounds.size())
	var all_ok := true
	for n in sfx.sounds:
		var w: AudioStreamWAV = sfx.sounds[n]
		var secs: float = w.get_length()
		if w.data.size() == 0 or secs <= 0.0 or secs > 1.0:
			all_ok = false
			print("    bad sound ", n, " ", secs)
	_check(all_ok, "every sound has data and lasts under 1 s")
	# Soft palette: nothing loud, nothing that starts with a crack, no footsteps
	var loudest := 0.0
	var hardest := 0.0
	for n in sfx.sounds:
		var data: PackedByteArray = sfx.sounds[n].data
		var before := 0.0
		for i in data.size() / 2:
			var v := data.decode_s16(i * 2) / 32767.0
			loudest = maxf(loudest, absf(v))
			hardest = maxf(hardest, absf(v - before))
			before = v
	_check(loudest <= 0.5, "no sound is louder than half (%.2f)" % loudest)
	_check(hardest <= 0.2, "no hard clicks (biggest jump %.2f)" % hardest)
	_check(not sfx.sounds.has("step"), "no footstep sound")
	sfx._last_frame.clear()
	var skipped_before: int = sfx.skipped
	for i in 6:
		sfx.play("thud")
	_check(sfx.skipped - skipped_before == 5, "the same sound six times at once plays once")
	sfx.played.clear()
	sfx.play("snip")
	sfx.play("no_such_sound")
	_check(sfx.played == ["snip"], "play records known sounds, ignores unknown ones")
	# Mute key and volume dial
	sfx.toggle_mute()
	_check(not sfx.is_muted(), "M unmutes")
	sfx.toggle_mute()
	_check(sfx.is_muted(), "M mutes again")
	for i in 20:
		sfx.volume_down()
	_check(is_equal_approx(sfx.volume(), 0.001), "volume goes down to 0.1%, not lower")
	for i in 20:
		sfx.volume_up()
	_check(is_equal_approx(sfx.volume(), 1.0), "volume goes up to 100%")
	sfx.set_volume(0.3)
	_check(sfx.is_muted() and is_equal_approx(sfx.volume(), 0.3), "test leaves sound muted at 30%")
	_test_volume_dial(sfx)
	sfx.play_next_on_board()
	_check(sfx.board_name == "snip", "F9 sound board starts at the first sound")

## The round knob on the Options page and at the top right.
func _test_volume_dial(sfx) -> void:
	var settings = root.get_node("Settings")
	var dial = load("res://scripts/ui/volume_dial.gd").new()
	root.add_child(dial)
	var ok := true
	for v in [0.001, 0.01, 0.3, 1.0]:
		ok = ok and is_equal_approx(snappedf(dial.to_volume(dial.to_turn(v)), 0.0001), v)
	_check(ok, "dial position and volume match, 0.1% to 100%")
	var c: Vector2 = dial.size * 0.5
	var r: float = dial._radius() * 0.8
	var click := func(at: Vector2, down: bool, button := MOUSE_BUTTON_LEFT):
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.position = at
		dial._gui_input(e)
	var move := func(at: Vector2):
		var e := InputEventMouseMotion.new()
		e.position = at
		dial._gui_input(e)
	click.call(c + Vector2(0, -r), true)
	_check(not sfx.is_muted() and is_equal_approx(sfx.volume(), dial.to_volume(0.5)), "dial at the top = half a turn, sound on")
	move.call(c + Vector2.from_angle(deg_to_rad(45.0)) * r)
	_check(is_equal_approx(sfx.volume(), 1.0), "dragged to the bottom right = 100%")
	move.call(c + Vector2.from_angle(deg_to_rad(135.0)) * r)
	_check(is_equal_approx(sfx.volume(), 1.0), "dragging across the gap doesn't jump to silent")
	click.call(c, false)
	move.call(c + Vector2(0, -r))
	_check(is_equal_approx(sfx.volume(), 1.0), "released: the mouse no longer turns it")
	click.call(c, true, MOUSE_BUTTON_WHEEL_DOWN)
	_check(sfx.volume() < 1.0, "wheel down = quieter")
	click.call(c, true)
	click.call(c, false)
	_check(sfx.is_muted(), "clicking the middle turns the sound off")
	settings.set_sound(false)
	settings.set_volume(0.3)
	dial.free()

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

func _test_hero_art() -> void:
	print("hero art (Pigtails sketch)")
	var f := await _load_main()
	for set_id in ["idle", "walk", "attack"]:
		var s: Dictionary = f._hero_frames.get(set_id, {})
		_check(not s.is_empty() and s.frames.size() > 0 and s.frames.all(func(t): return t != null), "%s frames load" % set_id)
	_check(f.sprite.texture != null and f.hero_anim == "idle", "stands idle with a frame shown")
	Input.action_press("fighter_right")
	await _frames(10)
	_check(f.hero_anim == "walk" and f.body.scale.x > 0, "walks facing right")
	Input.action_release("fighter_right")
	Input.action_press("fighter_left")
	await _frames(10)
	_check(f.hero_anim == "walk" and f.body.scale.x < 0, "walks facing left (mirrored)")
	Input.action_release("fighter_left")
	await _frames(20)
	_check(f.hero_anim == "idle", "back to idle when stopped")
	var seen := {}
	await _press("fighter_attack_1")
	for i in 8:
		if f.hero_anim == "attack":
			seen[f.sprite.texture] = true
		await _frames(1)
	_check(seen.size() >= 3, "snip plays the attack frames (%d different)" % seen.size())
	await _frames(40)
	_check(f.hero_anim == "idle" and f.body.rotation == 0.0, "idle and upright after the swing")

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
	print("snip combo (Square / left click)")
	var f := await _load_main()
	var c := Vector2(640, 360)
	f.teleport_to(c)
	f.facing = Vector2.RIGHT
	var front := _enemy_at(c + Vector2(45, 0))
	var close := _enemy_at(c + Vector2(15, 25))     # beside the fighter, just outside the thin tip of the cone
	var close_behind := _enemy_at(c + Vector2(-22, 0))
	var behind := _enemy_at(c + Vector2(-60, 0))
	var side := _enemy_at(c + Vector2(0, 70))
	var far := _enemy_at(c + Vector2(150, 0))
	var game = root.get_node("Game")
	game.reset()
	await _press("fighter_attack_1")
	_check(f.combo_step == 1 and f.is_attacking(), "snip 1 starts at once")
	_check(front.hits == 1 and behind.hits == 0 and side.hits == 0 and far.hits == 0, "snip hits only the enemy in front")
	_check(close.hits == 1 and close_behind.hits == 0, "snip hits a mob right beside the fighter inside the slash, not one behind")
	_check(Fighter.PLACEHOLDER_SNIP_RANGE == 54.0, "snip range is 25% shorter (72 -> 54)")
	await _frames(10)
	await _press("fighter_attack_1")
	_check(f.combo_step == 2 and front.hits == 2 and behind.hits == 0, "snip 2 continues the combo")
	_check(game.mana == game.MAX_MANA - 1.0, "each snip costs half a mana (mana=%.1f)" % game.mana)
	await _frames(10)
	await _press("fighter_attack_1")
	_check(f.combo_step == 3, "third press = spin cut")
	_check(front.hits == 3 and behind.hits == 1 and side.hits == 1 and far.hits == 0, "spin cut hits all around, not far away")
	_check(game.mana == game.MAX_MANA - 2.0 and Fighter.PLACEHOLDER_SPIN_MANA == 1.0, "the spin cut costs 1 mana (full combo 2, mana=%.1f)" % game.mana)
	await _frames(20)
	_check(f.combo_step == 0 and f.combo_cooldown_left() > 0.0, "combo ends after the spin cut, cooldown starts")
	await _press("fighter_attack_1")
	_check(f.combo_step == 0 and front.hits == 3, "press during the cooldown is ignored")
	await _frames(40)
	await _press("fighter_attack_1")
	_check(f.combo_step == 1 and front.hits == 4, "after the cooldown a press starts a new combo")
	await _frames(45)
	_check(f.combo_step == 0, "combo resets when the window runs out")
	await _press("fighter_attack_1")
	_check(front.hits == 4, "a missed window also starts the cooldown")
	await _frames(40)
	await _press("fighter_attack_1")
	await _press("fighter_attack_1")    # pressed mid-swing: buffered
	await _frames(10)
	_check(f.combo_step == 2 and front.hits == 6, "press during a swing is buffered, not lost")
	# No mana: the third press does not spin, the combo ends and cools down.
	game.add_mana(-game.MAX_MANA)
	await _frames(6)                    # snip 2 swing over, combo window open
	await _press("fighter_attack_1")
	_check(f.combo_step == 0 and front.hits == 6 and game.mana == 0, "no mana: no spin cut, combo ends")
	_check(f.combo_cooldown_left() > 0.0, "and the cooldown starts")
	await _frames(40)
	game.add_mana(-game.MAX_MANA)
	await _press("fighter_attack_1")
	_check(f.combo_step == 0 and not f.is_attacking() and front.hits == 6, "no mana: a snip doesn't happen")
	game.add_mana(0.5)
	await _press("fighter_attack_1")
	_check(f.combo_step == 1 and front.hits == 7 and game.mana == 0.0, "half a mana is enough for a snip")
	game.reset()
	await _frames(80)
	f.attack_damage = 2
	var before: int = front.damage_taken
	await _press("fighter_attack_1")
	_check(front.damage_taken - before == 2 * Fighter.PLACEHOLDER_SCISSOR_DAMAGE, "snip deals attack_damage x scissor damage (cards change it)")

func _test_attack_lunge() -> void:
	print("attack lunge (small step forward on each swing)")
	var f := await _load_main()
	var c := Vector2(640, 360)
	f.teleport_to(c)
	f.facing = Vector2.RIGHT
	await _press("fighter_attack_1")
	var early := f.global_position.x - c.x
	await _frames(10)
	var d1 := f.global_position.x - c.x
	_check(absf(d1 - Fighter.PLACEHOLDER_SNIP_LUNGE) < 1.0 and absf(f.global_position.y - c.y) < 0.5,
		"snip steps forward %.1f px (want %.0f)" % [d1, Fighter.PLACEHOLDER_SNIP_LUNGE])
	# Even speed would move 1/5 of it per frame (0.08 s); an ease-out does far more in its first frame.
	_check(early > d1 * 0.3, "lunge is fast at the start, eases out (%.1f of %.1f px in the first frame)" % [early, d1])
	await _press("fighter_attack_1")
	await _frames(10)
	var p := f.global_position.x
	await _press("fighter_attack_1")
	var spun := f.combo_step == 3
	await _frames(14)
	_check(spun and absf(f.global_position.x - p - Fighter.PLACEHOLDER_SPIN_LUNGE) < 1.0,
		"spin cut steps farther (%.1f px)" % (f.global_position.x - p))
	await _frames(60)
	f.teleport_to(c)
	f.facing = Vector2.RIGHT
	var e := _enemy_at(c + Vector2(40, 0))
	await _press("fighter_attack_1")
	await _frames(10)
	var gap := e.global_position.x - f.global_position.x
	_check(gap >= Fighter.RADIUS + Fighter.SNIP_TARGET_RADIUS - 0.5 and e.hits == 1,
		"lunge stops short of the enemy in front (gap %.1f px)" % gap)
	e.queue_free()
	await _frames(60)
	f.teleport_to(Vector2(50, 360))
	f.facing = Vector2.LEFT
	await _press("fighter_attack_1")
	await _frames(10)
	_check(f.global_position.x > 40, "lunge stops at the wall (x=%.0f)" % f.global_position.x)
	await _frames(60)
	f.teleport_to(c)
	f.facing = Vector2.RIGHT
	await _press("fighter_attack_1")
	f.facing = Vector2.UP
	await _press("fighter_dash")
	await _frames(15)
	_check(f.global_position.x - c.x < Fighter.PLACEHOLDER_SNIP_LUNGE * 0.9, "dash cancels the lunge (%.1f px right)" % (f.global_position.x - c.x))

func _test_dash() -> void:
	print("dash (Cross / Space)")
	var f := await _load_main()
	var c := Vector2(640, 360)
	f.teleport_to(c)
	f.facing = Vector2.RIGHT
	var game = root.get_node("Game")
	game.reset()
	await _press("fighter_dash")
	_check(game.mana == game.MAX_MANA - 1, "a dash costs 1 mana")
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
	await _press("fighter_attack_1")
	_check(f.is_attacking(), "attacking")
	await _press("fighter_dash")
	_check(not f.is_attacking() and f.combo_step == 0 and f.is_dashing(), "dash cancels the attack")
	var snips := [0]
	f.snipped.connect(func(_s, _h): snips[0] += 1)
	await _press("fighter_attack_1")    # mid-dash
	_check(snips[0] == 0, "no snip while dashing")
	await _frames(15)
	_check(snips[0] == 1, "snip pressed mid-dash comes out when the dash ends")
	await _frames(60)
	game.add_mana(-game.MAX_MANA)
	_check(not f.dash() and not f.is_dashing(), "no mana: no dash")
	game.reset()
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
	await _press("fighter_attack_1")
	_check(dummy.hits == 1 and dummy.damage_taken == 1, "snip hits a dummy (deals 1)")
	d.go_to_floor(1, LevelData.FLOORS[0].stairs[0].arrive)
	await _frames(2)
	_check(d.view.get_children().filter(func(n): return n is TrainingDummy).is_empty(), "no dummies on the Law floor")

func _test_headset_chick() -> void:
	print("level 1: Headset Chick NPC")
	var d := await _load_level()
	_check(d.view.npcs.is_empty(), "no NPC on the ground floor")
	d.go_to_floor(1, LevelData.FLOORS[0].stairs[0].arrive)
	await _frames(2)
	_check(d.view.npcs.size() == 1, "Headset Chick on the Law floor")
	var chick = d.view.npcs[0]
	_check(FloorView.tile_at(chick.global_position) == Vector2i(50, 16), "chick at the end of the corridor")
	_check(not chick.is_in_group("enemies"), "chick is not an enemy")
	_check(chick.sprite.texture != null, "chick shows its idle art")
	var f0: Texture2D = chick.sprite.texture
	await _frames(10)
	_check(chick.sprite.texture != f0, "chick idle loop animates")
	var ys := []
	for i in 60:                         # one bob = 1 s = 60 frames
		await _frames(1)
		ys.append(chick.sprite.position.y)
	_check(ys.min() < -5.0 and ys.max() > -1.0, "chick bobs up and down to the beat")
	# far away: interact does nothing
	d.fighter.teleport_to(FloorView.tile_center(Vector2i(30, 18)))
	await _frames(1)
	await _press("fighter_interact")
	_check(not chick.bubble.is_showing(), "no bubble when the fighter is far")
	# walk into it from the left: it blocks
	d.fighter.teleport_to(chick.global_position + Vector2(-90, -14))
	Input.action_press("fighter_right")
	await _frames(30)
	Input.action_release("fighter_right")
	_check(d.fighter.global_position.x < chick.global_position.x - 20, "chick is solid")
	await _press("fighter_interact")
	_check(chick.bubble.is_showing() and chick.bubble.text == "ascolto la musica", "close + interact -> 'ascolto la musica'")
	d.fighter.facing = Vector2.RIGHT
	await _press("fighter_attack_1")
	_check(chick.bubble.text == "ascolto la musica", "snips do not bother the chick")

func _test_proud_mom() -> void:
	print("level 1: Proud Mom NPC")
	var d := await _load_level()
	d.go_to_floor(2, LevelData.FLOORS[1].stairs[1].arrive)
	await _frames(2)
	_check(not d.view.npcs.any(func(n): return n is ProudMom), "Proud Mom is gone from the History floor")
	_check(not LevelData.FLOORS[2].has("windows"), "her window is gone from the Statue Gallery")
	d.go_to_floor(3, d.arrival_tile(3))
	await _frames(2)
	var ms: Array = d.view.npcs.filter(func(n): return n is ProudMom)
	_check(ms.size() == 1, "Proud Mom is outside the university")
	var m = ms[0]
	var tile := FloorView.tile_at(m.global_position)
	_check(d.view.room_at(m.global_position) == "outside" and tile == Vector2i(33, 16), "in the yard, by the east wall")
	var gate: Rect2i = LevelData.FLOORS[3].gates[0]
	_check(gate.position.x == 35 and gate.size.x == 0 and gate.position.y <= 15 and gate.end.y >= 14, "a gate on the yard's east wall, up-right of her")
	_check(not d.view.floor_tiles.has(Vector2i(35, 14)) and d.view.floor_tiles.has(Vector2i(34, 14)), "the gate sits on the wall line")
	_check(LevelData.FLOORS[3].street.position.x > gate.position.x, "the street runs past the gate")
	_check(not m.is_in_group("enemies"), "not an enemy")
	_check(m is PhysicsBody2D and m.collision_layer & 1, "solid")
	var f0: Texture2D = m.sprite.texture
	await _frames(10)
	_check(m.sprite.texture != f0, "idle loop animates")
	d.fighter.teleport_to(FloorView.tile_center(Vector2i(10, 10)))
	await _frames(1)
	await _press("fighter_interact")
	_check(not m.bubble.is_showing(), "no bubble when the fighter is far")
	d.fighter.teleport_to(m.global_position + Vector2(-60, -14))
	await _frames(1)
	await _press("fighter_interact")
	_check(m.bubble.is_showing() and m.bubble.text == "Mia figlia non c'è più.", "interact -> 'Mia figlia non c'è più.'")
	await _press("fighter_interact")
	_check(m.bubble.text == "A me non è mai importato dei voti.", "again -> 'A me non è mai importato dei voti.'")
	await _press("fighter_interact")
	_check(m.bubble.text == "Volevo solo che fosse felice.", "again -> 'Volevo solo che fosse felice.'")
	await _frames(int(ProudMom.PLACEHOLDER_TALK_TIME * 60) + 5)
	_check(not m.bubble.is_showing() and m.line_index == -1, "left alone, the line times out and the dialogue resets")
	_check(not _main.has_node("ActBreak"), "a line that timed out does not start the act break")
	await _press("fighter_interact")
	_check(m.bubble.text == ProudMom.LINES[0], "talking again starts from the first line")

func _test_bidello() -> void:
	print("level 1: Bidello NPC")
	var d := await _load_level()
	d.go_to_floor(2, LevelData.FLOORS[1].stairs[1].arrive)
	await _frames(2)
	var bs: Array = d.view.npcs.filter(func(n): return n is Bidello)
	_check(bs.size() == 1, "Bidello on the History floor")
	var b = bs[0]
	_check(FloorView.tile_at(b.global_position).y == 18, "Bidello in the corridor")
	_check(not b.is_in_group("enemies"), "Bidello is not an enemy")
	_check(b is PhysicsBody2D and b.collision_layer & 1, "Bidello is solid")
	var f0: Texture2D = b.sprite.texture
	await _frames(10)
	_check(b.sprite.texture != f0, "Bidello sweep loop animates")
	# far from the fighter: he walks, turns at the end of his patrol
	d.fighter.teleport_to(FloorView.tile_center(Vector2i(28, 16)))
	var x0: float = b.position.x
	await _frames(60)
	_check(absf(b.position.x - x0) > 20.0, "Bidello walks along the corridor")
	b.dir = 1.0
	b.position.x = b.max_x - 2.0
	await _frames(10)
	_check(b.dir < 0.0 and b.sprite.scale.x < 0.0 and b.position.x <= b.max_x, "turns back and faces left at the end")
	b.position.x = b.min_x + 2.0
	await _frames(10)
	_check(b.dir > 0.0 and b.sprite.scale.x > 0.0 and b.position.x >= b.min_x, "turns back and faces right at the other end")
	d.fighter.teleport_to(FloorView.tile_center(Vector2i(40, 18)))
	await _frames(1)
	await _press("fighter_interact")
	_check(not b.bubble.is_showing(), "no bubble when the fighter is far")
	# close: line 1, interact again -> line 2, again -> quiet; stands still while talking
	b.position.x = (b.min_x + b.max_x) * 0.5
	d.fighter.teleport_to(b.global_position + Vector2(-60, -14))
	await _frames(1)
	await _press("fighter_interact")
	_check(b.bubble.is_showing() and b.bubble.text == "ho lasciato la scuola in seconda media,", "interact -> first line")
	var x1: float = b.position.x
	await _frames(120)
	_check(is_equal_approx(b.position.x, x1) and b.bubble.text == Bidello.LINES[0], "stands still on the first line (still up after 2 s)")
	await _press("fighter_interact")
	_check(b.bubble.is_showing() and b.bubble.text == "ma sono sempre stato una persona molto curiosa.", "interact again -> second line replaces the first")
	await _frames(60)
	_check(is_equal_approx(b.position.x, x1), "stands still on the second line")
	await _press("fighter_interact")
	_check(not b.bubble.is_showing(), "interact on the last line -> bubble closes")
	await _frames(30)
	_check(not is_equal_approx(b.position.x, x1), "back to sweeping after the dialogue")
	await _press("fighter_interact")
	_check(b.bubble.text == Bidello.LINES[0], "talking again starts from the first line")
	await _frames(int(Bidello.PLACEHOLDER_TALK_TIME * 60) + 5)
	_check(not b.bubble.is_showing() and b.line_index == -1, "left alone, the line times out and the dialogue resets")
	# solid: the fighter can't walk through him
	b.position.x = (b.min_x + b.max_x) * 0.5
	b.dir = 1.0
	d.fighter.teleport_to(b.global_position + Vector2(-90, -14))
	await _frames(1)
	Input.action_press("fighter_right")
	await _frames(40)
	Input.action_release("fighter_right")
	_check(d.fighter.global_position.x < b.global_position.x - 20, "fighter can't walk through the Bidello")
	# fighter standing in his way: he waits, doesn't push through
	b.position.x = (b.min_x + b.max_x) * 0.5
	b.dir = 1.0
	d.fighter.teleport_to(b.global_position + Vector2(60, -14))
	var fx: float = d.fighter.global_position.x
	await _frames(120)
	_check(b.global_position.x < d.fighter.global_position.x - 30 and absf(d.fighter.global_position.x - fx) < 10.0,
		"blocked by the fighter, he waits (no shoving)")

func _test_mana() -> void:
	print("shared mana")
	var game = root.get_node("Game")
	game.reset()
	_check(game.mana == game.MAX_MANA and game.MAX_MANA == 25, "starts full at 25")
	_check(game.spend_mana(4) and game.mana == game.MAX_MANA - 4, "spend 4")
	game.add_mana(6 - game.mana)
	_check(not game.spend_mana(7) and game.mana == 6, "can't spend 7 with 6, nothing spent")
	game.add_mana(-game.MAX_MANA)
	_check(game.mana == 0, "losing mana clamps at 0")
	game.add_mana(50)
	_check(game.mana == game.MAX_MANA, "gaining clamps at max")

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

func _test_switch_cards_and_hammer_upgrades() -> void:
	print("weapon-switch powers, hammer upgrades by hits")
	var c := await _cards([])
	var f: Fighter = c.f
	var game = c.game
	var who := {"fighter": f}
	_check(CardLibrary.SWITCH_CARDS.size() == 4 and CardLibrary.SWITCH_CARDS.keys().all(func(id): return id in CardLibrary.ids() and root.get_node("Sfx").CARD_SOUNDS.has(id)), "4 switch powers, offered as rewards, with a sound")
	CardLibrary.apply("martellone", who)
	_check(f.weapon == "martellone" and f.slancio_left == 0.0 and f.fresco_left == 0.0 and f.cover_left == 0.0, "no power on: a switch gives nothing")
	for id in CardLibrary.SWITCH_CARDS:
		CardLibrary.apply(id, who)
	await _frames(2)
	game.add_mana(-game.mana)
	CardLibrary.apply("martellone", who)
	_check(f.slancio_left == 0.0 and game.mana < 0.5, "the weapon already in hand again is not a switch")
	var base := f.weapon_damage("martellone", 10.0)
	CardLibrary.apply("forbici", who)
	_check(f.weapon != "martellone" and f.slancio_left > 0.0 and f.fresco_left > 0.0 and f.cover_left > 0.0, "a switch starts every power that is on")
	_check(game.mana >= 1.0 and game.mana < 1.5, "Resto gives back 1 mana (%.2f)" % game.mana)
	_check(is_equal_approx(f.weapon_damage("martellone", 10.0), base * Fighter.PLACEHOLDER_FRESCO_DAMAGE), "Colpo Fresco: more weapon damage")
	var hp := f.health
	f.take_damage(1)
	_check(f.health == hp and f.cover_left == 0.0, "Copertina blocks one hit")
	await _frames(int(Fighter.PLACEHOLDER_SLANCIO_TIME * 60) + 4)
	_check(f.slancio_left == 0.0 and f.fresco_left == 0.0, "the bursts end after 3 s")
	CardLibrary.apply("cambio_arma", who)
	_check(f.weapon == "martellone" and f.slancio_left > 0.0, "Cambio arma triggers them too")
	await _frames_until(func(): return not f.has_node("Effect_slancio"), int(TimedEffect.PLACEHOLDER_SWITCH_TIME * 60))
	_check(not f.has_node("Effect_slancio"), "the power itself ends after 30 s")
	# Hammer upgrades: every swing counts, hit or miss
	CardLibrary.apply("terremoto", who)
	var h: Hammer = f.get_node("Hammer")
	for i in CardLibrary.PLACEHOLDER_HAMMER_UPGRADE_HITS - 1:
		f.use_hammer_upgrades()
	_check(h.quake, "Terremoto still on after 19 hammer hits")
	f.use_hammer_upgrades()
	_check(not h.quake, "Terremoto is gone after 20 hammer hits")

func _test_deck_basics() -> void:
	print("deck basics")
	await _load_main()
	var deck = _main.deck
	_check(deck.hand.size() == 4, "4 cards drawn at start")
	_check(CardLibrary.ids().size() == 52 and deck.draw_pile.size() == 12 - 4, "B4: the deck starts with 12 cards, 8 left after the first 4")
	var themed: Array = CardLibrary.law_ids()
	_check(CardLibrary.PLACEHOLDER_STARTING_DECK.size() == 12 and CardLibrary.PLACEHOLDER_STARTING_DECK.all(
		func(id): return id in CardLibrary.ids() and (id == "panino" or not id in themed)), "B4: 12 starting cards, all generic")
	var bad := []
	for id in CardLibrary.ids():
		var cost: int = CardLibrary.card(id)["cost"]
		if cost < CardLibrary.MIN_COST or cost > CardLibrary.MAX_COST:
			bad.append("%s %d" % [id, cost])
	_check(bad.is_empty(), "B4: every card costs 3..10 %s" % str(bad))
	var c := await _cards(["greed", "fast_boost", "rage", "rage"])
	var r = c.deck.play(2, {"fighter": c.f})
	_check(r == 0 and c.game.mana == c.game.MAX_MANA - 3, "play Rage: pays 3 mana")
	_check(c.deck.hand.size() == 3 and c.deck.draw_pile.size() == 5, "played card gone, nothing drawn")
	c.deck.play(0, {"fighter": c.f})
	c.deck.play(0, {"fighter": c.f})
	_check(c.game.mana == c.game.MAX_MANA - 9, "several cards in a row while mana lasts (-3-3-3)")
	# Paid draw: 3 mana, hand max 5.
	_check(c.deck.draw_cost() == 3, "a draw costs 3 mana")
	c.game.reset()
	c.deck.hand.assign(["rage", "rage", "rage"])
	c.deck.hand_state.assign([{"burn": 0.0, "frozen": 0.0}, {"burn": 0.0, "frozen": 0.0}, {"burn": 0.0, "frozen": 0.0}])
	var pile_before: int = c.deck.draw_pile.size()
	_check(c.deck.buy_draw() == 0 and c.deck.hand.size() == 4 and c.deck.draw_pile.size() == pile_before - 1
		and c.game.mana == c.game.MAX_MANA - c.deck.draw_cost(), "buy a draw: +1 card, pays the cost")
	c.deck.buy_draw()
	var m: float = c.game.mana
	_check(c.deck.hand.size() == 5 and c.deck.buy_draw() == 1 and c.deck.hand.size() == 5 and c.game.mana == m, "hand full at 5: draw refused, nothing paid")
	_check(c.deck.draw(3) == 0, "no card effect draws past 5 either")
	c.deck.hand.assign(["rage"])
	c.deck.hand_state.assign([{"burn": 0.0, "frozen": 0.0}])
	c.game.add_mana(-c.game.mana)
	_check(c.deck.buy_draw() == 3 and c.deck.hand.size() == 1, "not enough mana: draw refused")
	c.game.reset()
	c.deck.draw_pile.clear()
	_check(c.deck.buy_draw() == 2 and c.game.mana == c.game.MAX_MANA, "empty deck: draw refused, nothing paid")
	c.deck.draw_pile.assign(["panino"])
	c.ui.buy_draw()
	_check(c.deck.hand.size() == 2, "the hand UI draw (Y / Up) buys a card")
	c.deck.draw_pile.assign(["panino"])
	var pile_center: Vector2 = c.ui.deck_rect().get_center()
	await _mouse("button", pile_center, true)
	await _mouse("button", pile_center, false)
	_check(c.deck.hand.size() == 3, "clicking the deck pile buys a card")
	# Shred the hand: min 3 cards, all go, fighter heals 20% of max health per card.
	c.deck.hand.assign(["rage", "rage"])
	c.deck.hand_state.assign([{"burn": 0.0, "frozen": 0.0}, {"burn": 0.0, "frozen": 0.0}])
	c.f.health = 10
	_check(c.deck.shred_hand(c.f) == 0 and c.deck.hand.size() == 2 and c.f.health == 10, "shred refused under 3 cards, nothing happens")
	c.deck.hand.assign(["rage", "shield", "greed"])
	c.deck.hand_state.assign([{"burn": 0.0, "frozen": 4.0}, {"burn": 2.0, "frozen": 0.0}, {"burn": 0.0, "frozen": 0.0}])
	var mana_before: int = c.game.mana
	var played_n: int = c.deck.played.size()
	c.f.health = 1
	var pile_n: int = c.deck.draw_pile.size()
	var expect: int = 1 + ceili(c.f.max_health * 0.6)
	_check(c.deck.shred_hand(c.f) == 3 and c.deck.hand.is_empty() and c.deck.hand_state.is_empty()
		and c.f.health == expect, "shred 3 cards (frozen + burning too): hand empty, +60%% health (%d -> %d)" % [1, c.f.health])
	_check(c.deck.shredded.size() == 3 and c.game.mana == mana_before and c.deck.draw_pile.size() == pile_n
		and c.deck.played.size() == played_n, "shredded cards gone for good, free, no effect, no draw")
	c.deck.hand.assign(["rage", "rage", "rage", "rage", "rage"])
	c.deck.hand_state.assign([{"burn": 0.0, "frozen": 0.0}, {"burn": 0.0, "frozen": 0.0}, {"burn": 0.0, "frozen": 0.0}, {"burn": 0.0, "frozen": 0.0}, {"burn": 0.0, "frozen": 0.0}])
	c.f.health = c.f.max_health - 1
	c.deck.shred_hand(c.f)
	_check(c.f.health == c.f.max_health, "shred heal stops at max health")
	c.deck.hand.assign(["rage", "rage", "rage"])
	c.deck.hand_state.assign([{"burn": 0.0, "frozen": 0.0}, {"burn": 0.0, "frozen": 0.0}, {"burn": 0.0, "frozen": 0.0}])
	var shred_center: Vector2 = c.ui.shred_rect().get_center()
	await _mouse("button", shred_center, true)
	await _mouse("button", shred_center, false)
	_check(c.deck.hand.is_empty() and c.deck.shredded.size() == 11, "clicking the shredder button shreds the hand")
	c.deck.add_card("panino")
	_check("panino" in c.deck.draw_pile, "fighter can add a card to the deck")

func _test_card_effects() -> void:
	print("card effects")
	var c := await _cards(["panino", "rage", "shield", "greed", "fast_boost", "palla_ombra"], ["rage", "rage", "rage", "rage", "rage", "rage", "rage", "rage", "rage", "rage"])
	var f: Fighter = c.f
	var deck = c.deck
	f.take_damage(6)
	deck.play(deck.hand.find("panino"), {"fighter": f})
	_check(f.health == f.max_health, "Panino refills health")
	deck.play(deck.hand.find("rage"), {"fighter": f})
	_check(f.attack_damage == 2, "Rage +1 damage")
	c.game.reset()
	deck.play(deck.hand.find("shield"), {"fighter": f})
	f.take_damage(3)
	_check(f.health == f.max_health - 2, "Shield: a 3 damage hit does 2")
	var before: int = deck.hand.size()
	deck.play(deck.hand.find("greed"), {"fighter": f, "deck": deck})
	var greed = f.get_node("Effect_greed")
	greed.set_physics_process(false)          # the test drives its clock
	_check(deck.hand.size() == before - 1 and f.card_level("greed") == 1 and greed.cooldown() == 10.0, "Greed: nothing drawn on play, 10 s cap")
	f.killed.emit(null)
	_check(deck.hand.size() == before, "Greed: a kill draws a card")
	f.killed.emit(null)
	_check(deck.hand.size() == before, "Greed: a second kill inside 10 s draws nothing")
	greed._physics_process(9.9)
	f.killed.emit(null)
	_check(deck.hand.size() == before, "Greed: still capped at 9.9 s")
	greed._physics_process(0.2)
	f.killed.emit(null)
	_check(deck.hand.size() == before + 1, "Greed: draws again after 10 s")
	var caps := []
	for level in [2, 3, 4, 5]:
		c.game.reset()
		deck.hand.append("greed")
		deck.play(deck.hand.size() - 1, {"fighter": f, "deck": deck})
		caps.append(greed.cooldown())
	_check(caps == [8.0, 6.0, 4.0, 2.0] and f.card_level("greed") == 5, "Greed levels 2-5 cap 8 / 6 / 4 / 2 s %s" % str(caps))
	c.game.reset()
	deck.hand.append("greed")
	var sixth: int = deck.play(deck.hand.size() - 1, {"fighter": f, "deck": deck})
	_check(sixth != 0 and "greed" in deck.hand and c.game.mana == c.game.MAX_MANA, "Greed: refused at max level, card and mana kept")
	deck.hand.assign(["panino", "panino", "panino", "panino", "panino"])
	var pile: int = deck.draw_pile.size()
	greed._physics_process(10.0)
	f.killed.emit(null)
	_check(deck.hand.size() == 5 and deck.draw_pile.size() == pile and greed.cooldown_left == 2.0, "Greed: full hand, the draw is wasted and the cap starts")
	_check(_main.progress()["greed"] == 5, "Greed level is carried to the next act / rejoin")
	deck.hand.assign(["rage", "shield", "fast_boost", "palla_ombra"])
	deck.hand_state.clear()
	c.game.reset()
	_check(not CardLibrary.CARDS.has("gummy_sword") and "gummy_sword" not in CardLibrary.ids(), "A10: the old Gummy Sword card is gone (Spada di Gomma replaces it)")
	var speed := f.move_speed
	deck.play(deck.hand.find("fast_boost"), {"fighter": f})
	_check(f.equipment.get("boots") == "fast_boots" and f.move_speed == speed + 60, "Fast Boost: boots, +60 px/s")
	c.game.reset()
	deck.play(deck.hand.find("palla_ombra"), {"fighter": f})
	_check("palla_ombra" in f.abilities and f.has_node("PallaOmbra"), "Palla ombra ability given")
	_check(not "panino" in deck.hand or deck.hand.count("panino") == 0, "played cards are gone")

func _test_not_enough_mana() -> void:
	print("not enough mana")
	var c := await _cards(["panino", "rage"])
	c.game.add_mana(3 - c.game.MAX_MANA)
	var r = c.ui.try_play(0, {})
	_check(r == 1, "Panino (4) with 3 mana is refused")
	_check(c.deck.hand == ["panino", "rage"] and c.game.mana == 3, "card stays in hand, no mana spent")

func _test_aim_race() -> void:
	print("mana lost while aiming")
	var c := await _cards(["anatrasportele"])
	var f: Fighter = c.f
	var start := f.global_position
	c.ui.activate(0)
	_check(c.ui.aiming, "Anatrasportele starts aiming, nothing paid yet")
	_check(c.game.mana == c.game.MAX_MANA, "mana untouched while aiming")
	c.game.add_mana(1 - c.game.MAX_MANA)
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
	_check(c.deck.hand.size() == 1 and c.game.mana == c.game.MAX_MANA - 3, "card gone, no draw, paid 3")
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
	_check(c.f.shield == Fighter.PLACEHOLDER_SHIELD_POOL, "A plays the selected instant card")

func _test_palla_ombra() -> void:
	print("Palla ombra")
	var c := await _cards(["palla_ombra"])
	var f: Fighter = c.f
	c.deck.play(0, {"fighter": f})
	var enemy: Node2D = load("res://tests/fake_enemy.gd").new()
	enemy.global_position = f.global_position + Vector2(200, 0)
	_main.add_child(enemy)
	await _press("fighter_ability_1")
	await _frames(30)
	_check(enemy.hits == 1, "its ability button (L2 / U) shoots, ball hits enemy")
	await _press("fighter_ability_1")
	await _frames(30)
	_check(enemy.hits == 1, "second shot blocked by cooldown")
	await _frames(540)
	await _press("fighter_ability_1")
	await _frames(30)
	_check(enemy.hits == 2, "ready again after 10 s")

func _test_mana_regen() -> void:
	print("mana refill")
	var c := await _cards([])
	c.game.add_mana(-5)
	_check(Game.PLACEHOLDER_MANA_REGEN_PER_SECOND == 1.2, "regen is 1.2 per second (B5)")
	await _frames(25)
	var p: float = c.game.regen_progress()
	_check(p > 0.4 and p < 0.6, "mana line creeps up between points (%.2f after 25 frames)" % p)
	await _frames(26)
	_check(c.game.mana == c.game.MAX_MANA - 4, "+1 mana after 0.85 s (mana=%.1f)" % c.game.mana)
	await _frames(50)
	_check(c.game.mana == c.game.MAX_MANA - 3, "+1 more after 1.68 s: 1 every 0.83 s (mana=%.1f)" % c.game.mana)
	await _frames(600)
	_check(c.game.mana == c.game.MAX_MANA, "never above max")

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
	_check(floors.size() == 4, "4 floors (ground, Law, History, outside)")
	_check(floors.map(func(f): return f.rooms.size()) == [1, 4, 4, 1], "rooms per floor: 1, 4, 4, 1")
	_check(floors[0].rooms[0].id == "auditorium", "ground floor room is the auditorium")
	var patterns := {}
	for i in floors.size():
		var v := _floor_view(i)
		var entry: Vector2i = floors[0].start
		for fl in floors:
			for s in fl.stairs:
				if i > 0 and s.to == i:
					entry = s.arrive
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
	_check(patterns.size() == 10, "all 10 rooms have a different layout")

## Walks the fighter along a tile path (A*), steering with the real movement input.
## Stops early if the floor changes (stairs). Returns the rooms it passed through.
func _walk(d: Dungeon, target: Vector2i, visited: Dictionary, blocked := []) -> bool:
	var f := d.fighter
	var astar := AStarGrid2D.new()
	astar.region = Rect2i(Vector2i(-1, -1), d.view.size + Vector2i(2, 2))
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.update()
	for y in range(-1, d.view.size.y + 1):
		for x in range(-1, d.view.size.x + 1):
			astar.set_point_solid(Vector2i(x, y), not d.view.walkable.has(Vector2i(x, y)))
	for t in blocked:                        # tiles the route must not use (e.g. a room's other doorways)
		astar.set_point_solid(t, true)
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
	_clear_all_rooms(d)   # layout walk only: no locks, no mobs (fights are tested apart)
	_check(d.camera != null and d.camera.is_current(), "camera follows the fighter")
	var route := [[0, "up"], [1, "up"], [2, "down"], [1, "down"], [0, "out"], [3, "in"]]   # last two: through the open front door and back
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

## Marks every mob room cleared and rebuilds the current floor (doors open, no mobs).
func _clear_all_rooms(d: Dungeon) -> void:
	for fl in d.floors:
		for r in fl.rooms:
			if r.has("mobs"):
				d.cleared[r.id] = true
	d.go_to_floor(d.floor_index, FloorView.tile_at(d.fighter.global_position))

# ---------- M4: Law mobs, door locks, auditorium ----------

const MOB_IDS := ["goblin_judges", "floating_gavel", "paper_hole", "appeal_ghost"]
const FIGHT_FRAME_CAP := 2400   # cap per room fight

func _test_mob_art() -> void:
	print("mob art (baked sketches)")
	for id in MOB_IDS:
		var meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/mobs/%s/meta.json" % id))
		_check(meta != null and int(meta.frames) == 48 and int(meta.fps) == 12, "%s: 48 frames at 12 fps" % id)
		var ok := true
		for i in 48:
			ok = ok and load("res://assets/mobs/%s/frame_%02d.png" % [id, i]) is Texture2D
		_check(ok, "%s: every frame loads" % id)
	for id in ["objection_shot", "legal_paper"]:
		_check(load("res://assets/mobs/%s/frame_00.png" % id) is Texture2D, "%s sprite loads" % id)

func _test_mob_spawns() -> void:
	print("Law floor mobs and doorways")
	var law: Dictionary = LevelData.FLOORS[1]
	var v := _floor_view(1)
	var counts := []
	for r in law.rooms:
		counts.append(r.mobs.size())
		var ok := true
		for m in r.mobs:
			ok = ok and v.walkable.has(m[1]) and v.room_of.get(m[1], "") == r.id
		_check(ok, "%s mobs stand on free tiles inside the room" % r.name)
		_check(v.doorway_tiles(r.id).size() == 4, "%s has one 4-tile doorway" % r.name)
	_check(counts == [5, 5, 5, 5], "mobs per Law room: 5 each (%s)" % [counts])
	var kinds := {}
	for r in law.rooms:
		for m in r.mobs:
			kinds[m[0]] = true
	_check(kinds.size() == 4, "all 4 Law mob kinds placed")
	_check(v.living_mobs("law_courtroom").size() == 5, "Courtroom spawns 5 Goblin Judges")
	v.free()
	var cleared := {"law_courtroom": true}
	var v2 := FloorView.new()
	v2.build(law, cleared)
	_check(v2.living_mobs("law_courtroom").is_empty() and v2.living_mobs("law_library").size() == 5, "cleared rooms spawn no mobs")
	v2.free()
	var g := _floor_view(0)
	_check(g.doorway_tiles("auditorium").size() == 4, "auditorium has one 4-tile doorway")
	g.free()

## Law floor corridor, one mob placed `gap` tiles left of the fighter, activated. Returns [dungeon, mob].
func _mob_duel(id: String, gap: int) -> Array:
	var d := await _load_level()
	_clear_all_rooms(d)
	d.go_to_floor(1, Vector2i(26, 18))
	await _frames(2)
	var mob := FloorView.make_mob(id)
	mob.position = FloorView.tile_center(Vector2i(26 - gap, 18))
	d.view.add_child(mob)
	await _frames(1)
	mob.activate(d.fighter)
	return [d, mob]

func _test_mob_attacks() -> void:
	print("mob attacks (sketch timing)")
	# Goblin Judges: OBJECTION! word hits and pushes the fighter away.
	var duel := await _mob_duel("goblin_judges", 5)
	var d: Dungeon = duel[0]
	var mob: Mob = duel[1]
	var f := d.fighter
	var x0 := f.global_position.x
	await _frames(84)   # 1.4 s: the word is out
	_check(mob.bubble.is_showing() and mob.bubble.text == "OBJECTION!", "Goblin Judges shout OBJECTION!")
	_check(d.view.get_children().any(func(n): return n is MobShot), "Goblin Judges fire the word")
	await _frames(60)
	_check(f.health == f.max_health - GoblinJudges.PLACEHOLDER_SHOT_DAMAGE, "the word hurts (%d)" % f.health)
	_check(f.global_position.x > x0 + 20.0, "the word pushes the fighter back (%.0f px)" % (f.global_position.x - x0))
	# Floating Gavel: flies over, slams, ring hurts.
	duel = await _mob_duel("floating_gavel", 2)
	d = duel[0]
	mob = duel[1]
	f = d.fighter
	await _frames(98)   # 1.63 s: winding up over the fighter
	_check(f.health == f.max_health, "no damage before the slam")
	_check(mob.global_position.distance_to(f.global_position) < FloatingGavel.PLACEHOLDER_SLAM_RADIUS, "Gavel hovers over the fighter")
	await _frames(10)
	_check(f.health == f.max_health - FloatingGavel.PLACEHOLDER_SLAM_DAMAGE, "the slam hurts (%d)" % f.health)
	await _frames(4)
	_check(mob.bubble.text == "ORDER!" and mob.bubble.is_showing(), "Gavel shouts ORDER!")
	# Dashing away during the wind-up dodges the slam.
	duel = await _mob_duel("floating_gavel", 2)
	d = duel[0]
	f = d.fighter
	await _frames(84)   # 1.4 s: winding up
	f.dash(Vector2.RIGHT)
	await _frames(30)
	_check(f.health == f.max_health, "a dash out of the ring dodges the slam")
	# Paper Hole: slides under the sheet, opens, pulls and hurts in the middle; can't be cut while hidden.
	duel = await _mob_duel("paper_hole", 3)
	d = duel[0]
	mob = duel[1]
	f = d.fighter
	f.teleport_to(f.global_position + Vector2(0, 40))   # off its straight line: the pull has to bend it
	await _frames(100)  # 1.67 s: sucking
	var gap0 := mob.global_position.distance_to(f.global_position)
	await _frames(20)
	_check(mob.global_position.distance_to(f.global_position) < gap0, "the Hole pulls the fighter in")
	await _frames(25)
	_check(f.health < f.max_health, "the Hole's middle hurts (%d)" % f.health)
	await _frames(70)   # ~3.6 s: closed, under the sheet
	var hp: int = mob.health
	mob.take_damage(1)
	_check(not mob.can_be_hit() and mob.health == hp, "the Hole can't be cut while under the sheet")
	# Appeal Ghost: throws 3 papers; beaten once, it comes back at half health.
	duel = await _mob_duel("appeal_ghost", 6)
	d = duel[0]
	mob = duel[1]
	f = d.fighter
	await _frames(100)  # 1.67 s: papers out
	_check(d.view.get_children().filter(func(n): return n is MobShot).size() == 3, "Appeal Ghost throws 3 papers")
	_check(mob.bubble.text == "I appeal...", "Appeal Ghost says I appeal...")
	await _frames(60)
	_check(f.health < f.max_health, "a paper hits (%d)" % f.health)
	var beaten := [false]
	mob.defeated.connect(func(_m): beaten[0] = true)
	mob.take_damage(mob.max_health)
	_check(not beaten[0] and mob.health == ceili(mob.max_health * 0.5), "first defeat: it appeals, back at half health")
	mob.take_damage(99)
	_check(mob.health == ceili(mob.max_health * 0.5), "can't be hit while appealing")
	await _frames(int(AppealGhost.PLACEHOLDER_APPEAL_TIME * 60) + 2)
	mob.take_damage(99)
	_check(beaten[0], "second defeat is final")

# ---------- A6: kindergarten mob art (K01-K13, tools/bake_kindergarten.sh) ----------

const KINDERGARTEN_MOB_IDS := ["wind_up_car", "block_tower", "torn_teddy", "rubber_duck", "bubble_bottle",
	"glue_bottle", "play_dough", "worms", "big_worm", "snail", "dandelion", "sand_bucket", "toy_chest"]
const KINDERGARTEN_PROP_IDS := ["soap_bubble", "glue_puddle", "dough_half", "dirt_clod", "worm_hole", "seed",
	"sand_castle"]

func _test_kindergarten_art() -> void:
	print("Kindergarten mob art")
	for id in KINDERGARTEN_MOB_IDS:
		var meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/mobs/%s/meta.json" % id))
		_check(meta != null and int(meta.frames) == 48, "%s: 48 frames" % id)
		var ok := true
		for i in 48:
			ok = ok and load("res://assets/mobs/%s/frame_%02d.png" % [id, i]) is Texture2D
		_check(ok, "%s: every frame loads" % id)
		_check(meta != null and meta.size[0] > 20 and meta.size[1] > 20, "%s: frames are not empty" % id)
	for id in KINDERGARTEN_PROP_IDS:
		var tex = load("res://assets/mobs/%s/frame_00.png" % id)
		_check(tex is Texture2D and tex.get_width() > 8 and tex.get_height() > 8, "%s sprite loads, not empty" % id)

# ---------- M5: History mobs ----------

const HISTORY_MOB_IDS := ["pencil_knight", "foot_monster", "spinning_globe", "tombstone", "revisionist", "emperor_bust"]

func _test_history_art_and_spawns() -> void:
	print("History mob art and rooms")
	for id in HISTORY_MOB_IDS:
		var meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/mobs/%s/meta.json" % id))
		_check(meta != null and int(meta.frames) == 48, "%s: 48 frames" % id)
		var ok := true
		for i in 48:
			ok = ok and load("res://assets/mobs/%s/frame_%02d.png" % [id, i]) is Texture2D
		_check(ok, "%s: every frame loads" % id)
		var spawned := FloorView.make_mob(id)
		_check(spawned != null, "%s can be spawned" % id)
		if spawned:
			spawned.free()
	for id in ["continent_chunk", "skeleton_hand", "mini_bust"]:
		_check(load("res://assets/mobs/%s/frame_00.png" % id) is Texture2D, "%s sprite loads" % id)
	var hist: Dictionary = LevelData.FLOORS[2]
	var v := _floor_view(2)
	var counts := []
	var kinds := {}
	for r in hist.rooms:
		counts.append(r.mobs.size())
		var ok := true
		for m in r.mobs:
			kinds[m[0]] = true
			ok = ok and v.walkable.has(m[1]) and v.room_of.get(m[1], "") == r.id
		_check(ok, "%s mobs stand on free tiles inside the room" % r.name)
		_check(v.doorway_tiles(r.id).size() == 4, "%s has one 4-tile doorway" % r.name)
	_check(counts == [5, 5, 5, 5], "mobs per History room: 5 each (%s)" % [counts])
	_check(kinds.size() == 6, "all 6 History mob kinds placed")
	v.free()
	_check(LevelData.FLOORS[0].rooms[0].unlock_when_cleared == [1, 2], "auditorium waits for Law and History")

func _shots(d: Dungeon) -> Array:
	return d.view.get_children().filter(func(n): return n is MobShot)

func _test_history_attacks() -> void:
	print("History mob attacks (sketch timing)")
	# Pencil Knight: charges in a line, runs the fighter over (damage + push), leaves a graphite line.
	var duel := await _mob_duel("pencil_knight", 6)
	var d: Dungeon = duel[0]
	var mob: Mob = duel[1]
	var f := d.fighter
	var x0 := f.global_position.x
	await _frames(70)   # 1.17 s
	_check(mob.bubble.text == "CHAAARGE!" and mob.bubble.is_showing(), "Pencil Knight shouts CHAAARGE!")
	_check(f.health == f.max_health, "no damage before the charge")
	await _frames(50)   # 2.0 s
	_check(mob.charges == 1, "Pencil Knight charges once per loop")
	_check(f.health == f.max_health - PencilKnight.PLACEHOLDER_CHARGE_DAMAGE, "the charge hurts (%d)" % f.health)
	_check(f.global_position.x > x0 + 20.0, "the charge pushes the fighter (%.0f px)" % (f.global_position.x - x0))
	var lines := d.view.get_children().filter(func(n): return n is PencilKnight.GraphiteLine)
	_check(lines.size() == 1 and lines[0].points.size() > 10, "the lance draws a graphite line")
	await _frames(170)  # 4.83 s: faded, before the next charge
	_check(lines.size() == 1 and not is_instance_valid(lines[0]), "the graphite line fades")
	# Foot Monster: hops, leaps out of reach, shadow under the fighter, stomp hurts.
	duel = await _mob_duel("foot_monster", 3)
	d = duel[0]
	mob = duel[1]
	f = d.fighter
	await _frames(100)  # 1.67 s: in the air
	var hp: int = mob.health
	mob.take_damage(1)
	_check(mob.is_airborne() and mob.health == hp, "Foot Monster can't be cut in the air")
	await _frames(17)   # 1.95 s
	_check(mob.global_position.distance_to(f.global_position) < 20.0, "its shadow is under the fighter")
	_check(f.health == f.max_health, "no damage before the stomp")
	await _frames(20)   # 2.28 s
	_check(mob.stomps == 1 and f.health == f.max_health - FootMonster.PLACEHOLDER_STOMP_DAMAGE, "the stomp hurts (%d)" % f.health)
	_check(mob.bubble.text == "SEE BELOW!", "Foot Monster says SEE BELOW!")
	duel = await _mob_duel("foot_monster", 3)
	d = duel[0]
	f = d.fighter
	await _frames(120)  # 2.0 s: shadow locked
	f.dash(Vector2.RIGHT)
	await _frames(20)
	_check(duel[1].stomps == 1 and f.health == f.max_health, "a dash out of the shadow dodges the stomp")
	# Spinning Globe: flings 3 continent chunks.
	duel = await _mob_duel("spinning_globe", 6)
	d = duel[0]
	mob = duel[1]
	f = d.fighter
	await _frames(115)  # 1.92 s
	_check(_shots(d).size() == 3, "Spinning Globe flings 3 chunks")
	_check(mob.bubble.text == "THE WORLD IS FLAT!", "Globe says THE WORLD IS FLAT!")
	await _frames(60)
	_check(f.health < f.max_health, "a chunk hits (%d)" % f.health)
	# Tombstone: slams, a line of 4 skeleton hands toward the fighter; the one under the fighter hurts.
	duel = await _mob_duel("tombstone", 4)
	d = duel[0]
	mob = duel[1]
	f = d.fighter
	await _frames(100)  # 1.67 s
	var hands := d.view.get_children().filter(func(n): return n is Tombstone.SkeletonHand)
	_check(mob.slams == 1 and hands.size() == 4, "Tombstone slam raises 4 skeleton hands (%d)" % hands.size())
	_check(hands.all(func(h): return absf(h.global_position.y - mob.global_position.y) < 2.0 and h.global_position.x > mob.global_position.x), "the hands rise in a line toward the fighter")
	_check(mob.bubble.text == "REST IN PIECES!", "Tombstone says REST IN PIECES!")
	await _frames(70)
	_check(f.health == f.max_health - Tombstone.PLACEHOLDER_HAND_DAMAGE, "a hand hurts the fighter once (%d)" % f.health)
	await _frames(90)
	_check(not d.view.get_children().any(func(n): return n is Tombstone.SkeletonHand), "the hands sink back")
	# Emperor Bust: summons 2 mini-busts that run at the fighter; at most 4; one hit kills one.
	duel = await _mob_duel("emperor_bust", 6)
	d = duel[0]
	var bust: EmperorBust = duel[1]
	f = d.fighter
	await _frames(106)  # 1.77 s
	_check(bust.alive_minis().size() == 2, "Emperor Bust summons 2 mini-busts")
	_check(bust.bubble.text == "KNEEL, PEASANT!", "Bust says KNEEL, PEASANT!")
	await _frames(90)
	_check(f.health < f.max_health, "a mini-bust runs into the fighter (%d)" % f.health)
	for i in 4:
		bust._on_event("summon")
	_check(bust.alive_minis().size() == EmperorBust.PLACEHOLDER_MAX_MINIS, "never more than %d mini-busts" % EmperorBust.PLACEHOLDER_MAX_MINIS)
	var mini: MiniBust = bust.alive_minis()[0]
	mini.take_damage(1)
	_check(bust.alive_minis().size() == EmperorBust.PLACEHOLDER_MAX_MINIS - 1, "one hit kills a mini-bust")
	bust.take_damage(bust.max_health)
	await _frames(2)
	_check(not d.view.get_children().any(func(n): return n is MiniBust), "mini-busts go with their emperor")
	# Revisionist: walks to the nearest obstacle of its room and rubs it off; it comes back on a room reset.
	d = await _load_level()
	_clear_all_rooms(d)
	d.go_to_floor(2, Vector2i(41, 12))
	await _frames(2)
	f = d.fighter
	var rev := FloorView.make_mob("revisionist") as Revisionist
	rev.room_id = "hist_maps"
	rev.position = FloorView.tile_center(Vector2i(35, 7))
	d.view.add_child(rev)
	await _frames(1)
	rev.activate(f)
	var ped := Rect2i(32, 7, 1, 1)
	_check(d.view.obstacle_bodies.has(ped) and not d.view.walkable.has(ped.position), "pedestal is solid before")
	await _frames(150)  # 2.5 s
	_check(rev.erases == 1 and d.view.erased.has(ped), "Revisionist erases the nearest pedestal")
	_check(not d.view.obstacle_bodies.has(ped) and d.view.walkable.has(ped.position), "the erased pedestal is walkable")
	_check(rev.bubble.text == "THAT NEVER HAPPENED!", "Revisionist says THAT NEVER HAPPENED!")
	_check(f.health == f.max_health, "the Revisionist never hurts")
	var walls_before: int = LevelData.FLOORS[2].rooms.filter(func(r): return r.id == "hist_maps")[0].obstacles.size()
	_check(d.view.erasable_obstacles("hist_maps").size() == walls_before - 1, "only the room's obstacles are erasable (no walls, no pits)")
	_check(d.view.erasable_obstacles("hist_crypt").all(func(o): return o.kind != "pit"), "pits can't be erased")
	d.go_to_floor(2, Vector2i(41, 12))   # same rebuild as a room reset after dying
	await _frames(2)
	_check(d.view.erased.is_empty() and d.view.obstacle_bodies.has(ped), "erased obstacles come back when the room resets")

## Fights the room's mobs with real snips until none are left (fighter can't be hurt; capped).
func _fight_room(d: Dungeon, room_id: String) -> bool:
	var f := d.fighter
	var frames := 0
	while not d.view.living_mobs(room_id).is_empty() and frames < FIGHT_FRAME_CAP:
		var mob: Mob = d.view.living_mobs(room_id)[0]
		f.teleport_to(mob.global_position + Vector2(-30, 0))
		f.facing = Vector2.RIGHT
		root.get_node("Game").add_mana(5)   # this bot checks rooms, not mana: swings always paid
		f.attack()
		await physics_frame
		frames += 1
	# The teleports above can leave the fighter inside furniture: back to a free tile of the room.
	for r in LevelData.FLOORS[d.floor_index].rooms:
		if r.id == room_id:
			f.teleport_to(FloorView.tile_center(_room_target(d.view, r)))
	return d.view.living_mobs(room_id).is_empty()

func _test_room_locks() -> void:
	print("room locks, clearing the Law floor, auditorium unlock")
	var d := await _load_level()
	var f := d.fighter
	f.damage_reduction = 99   # these tests check doors, not damage
	_check(d.view.is_locked("auditorium"), "auditorium is locked at the start")
	var aud: Dictionary = LevelData.FLOORS[0].rooms[0]
	var ok := await _walk(d, _room_target(d.view, aud), {})
	_check(not ok and d.room_at(f.global_position) != "auditorium", "can't walk into the locked auditorium")
	var locked := []
	d.room_locked.connect(func(id): locked.append(id))
	var room_cleared := []
	d.room_cleared.connect(func(id): room_cleared.append(id))
	for fi in [1, 2]:
		d.go_to_floor(fi, LevelData.FLOORS[fi - 1].stairs.filter(func(s): return s.to == fi)[0].arrive)
		for npc in d.view.npcs:   # the sweeping Bidello can stand nose to nose with the scripted walk
			npc.process_mode = Node.PROCESS_MODE_DISABLED
			npc.position = Vector2(-5000, -5000)
		await _frames(2)
		for npc in d.view.npcs:   # doors only: a walking NPC (Bidello) can block the bot head-on in the corridor
			npc.queue_free()
		d.view.npcs.clear()
		for r in LevelData.FLOORS[fi].rooms:
			var mobs := d.view.living_mobs(r.id)
			_check(mobs.all(func(m): return not m.active), "%s mobs wait until you come in" % r.name)
			await _walk(d, _room_target(d.view, r), {})
			_check(d.view.is_locked(r.id) and r.id in locked, "walking into %s locks it" % r.name)
			await _frames_until(func(): return d.view.living_mobs(r.id).all(func(m): return m.active), WAKE_FRAMES)
			_check(d.view.living_mobs(r.id).all(func(m): return m.active), "%s mobs wake up" % r.name)
			var corridor := Vector2i(r.rect.get_center().x, 18)
			ok = await _walk(d, corridor, {})
			_check(not ok and d.room_at(f.global_position) == r.id, "can't leave %s while mobs live" % r.name)
			_check(await _fight_room(d, r.id), "beat every mob in %s" % r.name)
			await _frames(2)
			_check(not d.view.is_locked(r.id) and d.cleared.has(r.id) and r.id in room_cleared, "%s unlocks when cleared" % r.name)
			ok = await _walk(d, corridor, {})
			_check(ok, "walk out of %s" % r.name)
		_check(d.is_floor_cleared(fi), "%s floor cleared" % LevelData.FLOORS[fi].name)
		if fi == 1:
			d.go_to_floor(0, LevelData.FLOORS[0].start)
			await _frames(2)
			_check(d.view.is_locked("auditorium"), "auditorium still locked with only the Law floor cleared")
	var stair: Dictionary = LevelData.FLOORS[2].stairs.filter(func(s): return s.dir == "down")[0]
	await _walk(d, stair.rect.get_center(), {})
	stair = LevelData.FLOORS[1].stairs.filter(func(s): return s.dir == "down")[0]
	await _walk(d, stair.rect.get_center(), {})
	_check(d.floor_index == 0 and not d.view.is_locked("auditorium"), "auditorium unlocked after the Law and History floors")
	ok = await _walk(d, _room_target(d.view, aud), {})
	_check(ok and d.room_at(f.global_position) == "auditorium", "walk into the Great Auditorium")
	d.go_to_floor(1, LevelData.FLOORS[0].stairs[0].arrive)
	await _frames(2)
	_check(LevelData.FLOORS[1].rooms.all(func(r): return d.view.living_mobs(r.id).is_empty() and not d.view.is_locked(r.id)), "cleared rooms stay cleared")

## Test goblin on the Law floor: `speed` raised so the test is short, its place in a room list sets its temper.
func _test_goblin(d: Dungeon, tile: Vector2i, index: int, spd := 200.0) -> Mob:
	var m := FloorView.make_mob("goblin_judges")
	m.room_id = "law_courtroom"
	m.spawn_index = index
	m.position = FloorView.tile_center(tile)
	d.view.add_child(m)
	m.speed = spd
	return m

func _test_mob_ai() -> void:
	print("mob AI: staggered noticing, line of sight, personal space, cowards, tall and low obstacles")
	var d := await _load_level()
	var f := d.fighter
	f.damage_reduction = 99
	d.go_to_floor(1, LevelData.FLOORS[0].stairs.filter(func(s): return s.to == 1)[0].arrive)
	await _frames(2)
	_check(FloorView.is_tall("shelf") and FloorView.is_tall("column") and FloorView.is_tall("easel") and not FloorView.is_tall("desk")
		and not FloorView.is_tall("bench") and not FloorView.is_tall("kid_table"), "shelves, columns, easels are tall; desks, benches, kid tables are low")
	# staggered noticing: the room's 5 mobs wake one by one, nearest first
	var court := d.view.living_mobs("law_courtroom")
	f.teleport_to(FloorView.tile_center(Vector2i(16, 12)))
	await _frames(3)
	_check(d.view.is_locked("law_courtroom") and court.all(func(m): return m.is_alerted()) and court.filter(func(m): return m.active).size() <= 1,
		"the room locks: every mob is alerted, but at most one is awake at once (%d)" % court.filter(func(m): return m.active).size())
	var woke := {}
	for i in WAKE_FRAMES:
		for m in court:
			if is_instance_valid(m) and m.active and not woke.has(m):
				woke[m] = i
		if woke.size() == court.size():
			break
		await physics_frame
	var times := woke.values()
	times.sort()
	var gaps_ok := true
	for k in range(1, times.size()):
		gaps_ok = gaps_ok and times[k] - times[k - 1] >= int(Mob.PLACEHOLDER_NOTICE_GAP * 60) - 2
	_check(woke.size() == 5 and gaps_ok, "they wake one after the other, %.1f s apart or more (frames %s)" % [Mob.PLACEHOLDER_NOTICE_GAP, str(times)])
	var nearest: Mob = court[0]
	for m in court:
		if m.global_position.distance_to(f.global_position) < nearest.global_position.distance_to(f.global_position):
			nearest = m
	_check(woke[nearest] == times[0], "the nearest mob notices her first")
	for m in get_nodes_in_group("enemies"):
		m.queue_free()
	await _frames(2)
	d.view.unlock_room("law_courtroom")
	d.view.no_lock["law_library"] = true
	# a hit wakes a mob at once
	f.teleport_to(FloorView.tile_center(Vector2i(16, 12)))
	var sleepy := _test_goblin(d, Vector2i(8, 12), 2)
	await _frames(2)
	sleepy.alert(f, 5.0)
	sleepy.take_damage(1)
	_check(sleepy.active, "a hit wakes a mob at once")
	sleepy.queue_free()
	# line of sight: a shelf hides her, so the mob behind it notices her later
	f.teleport_to(FloorView.tile_center(Vector2i(34, 5)))   # between two shelves
	var hidden := _test_goblin(d, Vector2i(31, 5), 2)
	var seen := _test_goblin(d, Vector2i(35, 8), 2)
	await _frames(2)
	_check(not hidden.sees(f.global_position) and seen.sees(f.global_position), "a shelf hides her from the mob behind it")
	var low := _test_goblin(d, Vector2i(14, 5), 2)
	await _frames(2)
	_check(low.sees(FloorView.tile_center(Vector2i(14, 1))) and low.sees(FloorView.tile_center(Vector2i(22, 5))), "a desk does not hide her")
	low.queue_free()
	hidden.alert(f, 1.0)
	seen.alert(f, 1.0)
	await _frames(30)
	_check(seen.notice_left < hidden.notice_left - 0.2, "with no line of sight it notices her slower (%.2f vs %.2f s left)" % [seen.notice_left, hidden.notice_left])
	hidden.queue_free()
	seen.queue_free()
	await _frames(2)
	# shots: fly over a desk, stop at a shelf
	var shot := MobShot.new()
	shot.setup("", Vector2(400, 0), 1, 0.0, f)
	shot.position = FloorView.tile_center(Vector2i(11, 2))
	d.view.add_child(shot)
	await _frames(70)
	_check(is_instance_valid(shot) and shot.position.x > FloorView.tile_center(Vector2i(20, 2)).x, "a mob shot flies over the judge's desk")
	if is_instance_valid(shot):
		shot.queue_free()
	shot = MobShot.new()
	shot.setup("", Vector2(400, 0), 1, 0.0, f)
	shot.position = FloorView.tile_center(Vector2i(31, 5))
	d.view.add_child(shot)
	var gone_at := -1.0
	for i in 60:
		await physics_frame
		if not is_instance_valid(shot):
			break
		gone_at = shot.position.x
	_check(not is_instance_valid(shot) and gone_at < FloorView.tile_center(Vector2i(33, 5)).x, "a mob shot stops at a bookshelf (last seen x %.0f)" % gone_at)
	var ball := PaperBall.new()
	ball.direction = Vector2.RIGHT
	ball.distance = 400.0
	ball.position = FloorView.tile_center(Vector2i(10, 2))
	d.view.add_child(ball)
	await _frames(40)
	_check(not is_instance_valid(ball) or ball.position.x > FloorView.tile_center(Vector2i(20, 2)).x, "her paper ball flies over a desk too")
	var ball2 := PaperBall.new()
	ball2.direction = Vector2.RIGHT
	ball2.distance = 400.0
	ball2.position = FloorView.tile_center(Vector2i(31, 5))
	d.view.add_child(ball2)
	var ball_x := 0.0
	for i in 40:
		await physics_frame
		if not is_instance_valid(ball2):
			break
		ball_x = ball2.position.x
	_check(not is_instance_valid(ball2) and ball_x < FloorView.tile_center(Vector2i(33, 5)).x, "her paper ball stops at a bookshelf")
	# personal space: 5 mobs dropped on one spot spread out, overlapping only a little
	f.teleport_to(FloorView.tile_center(Vector2i(16, 12)))
	var pack := []
	for k in 5:
		pack.append(_test_goblin(d, Vector2i(10, 8), 2))   # same temper: only the spacing differs
	await _frames(2)
	for m in pack:
		m.activate(f)
	await _frames(120)
	var closest := INF
	for a in pack.size():
		for b in range(a + 1, pack.size()):
			closest = minf(closest, pack[a].global_position.distance_to(pack[b].global_position))
	var gap: float = (pack[0].body_radius * 2.0) * Mob.PLACEHOLDER_BODY_OVERLAP
	_check(closest >= gap - 2.0 and closest < pack[0].body_radius * 2.0 + 30.0,
		"5 mobs on one spot spread out: closest pair %.0f px (no closer than %.0f, bodies %.0f)" % [closest, gap, pack[0].body_radius * 2.0])
	for m in pack:
		m.queue_free()
	await _frames(2)
	# cowards hang back while a braver one goes in; aggressive ones walk faster
	var bold := _test_goblin(d, Vector2i(15, 4), 1)        # the aisle between the benches, below the judge's bench
	var coward := _test_goblin(d, Vector2i(17, 4), 0)
	_check(bold.is_bold() and coward.is_coward() and not _test_goblin(d, Vector2i(6, 8), 4).is_coward(), "the same kind of mob can be aggressive, normal or a coward")
	await _frames(2)
	for m in get_nodes_in_group("enemies"):
		if m != bold and m != coward:
			m.queue_free()
	f.teleport_to(FloorView.tile_center(Vector2i(16, 13)))
	bold.activate(f)
	coward.activate(f)
	await _frames(300)
	var db := bold.global_position.distance_to(f.global_position)
	var dc := coward.global_position.distance_to(f.global_position)
	_check(dc > db + 80.0 and dc >= bold.keep_distance + Mob.PLACEHOLDER_COWARD_STANDOFF - 60.0,
		"the coward stays further back (%.0f px) than the aggressive one (%.0f px)" % [dc, db])
	bold.queue_free()
	coward.queue_free()
	await _frames(2)

func _test_death_respawn() -> void:
	print("fighter death and respawn")
	var d := await _load_level()
	var f := d.fighter
	d.go_to_floor(1, LevelData.FLOORS[0].stairs[0].arrive)
	await _frames(2)
	var court: Dictionary = LevelData.FLOORS[1].rooms[0]
	f.damage_reduction = 99
	await _walk(d, _room_target(d.view, court), {})
	_check(d.view.is_locked("law_courtroom"), "Courtroom locked")
	var hurt: Mob = d.view.living_mobs("law_courtroom")[0]
	hurt.take_damage(2)
	f.damage_reduction = 0
	f.take_damage(999)
	_check(f.dead, "fighter dies")
	await _frames(int(Dungeon.PLACEHOLDER_RESPAWN_DELAY * 60) + 4)
	_check(not f.dead and f.health == f.max_health, "back with full health")
	_check(d.floor_index == 1 and FloorView.tile_at(f.global_position) == LevelData.FLOORS[0].stairs[0].arrive, "back at the Law stairs")
	var mobs := d.view.living_mobs("law_courtroom")
	_check(not d.view.is_locked("law_courtroom"), "Courtroom doors open again")
	_check(mobs.size() == 5 and mobs.all(func(m): return m.health == m.max_health and not m.active), "Courtroom mobs reset to full health")
	_check(not d.cleared.has("law_courtroom"), "Courtroom is not cleared")

func _test_level_card_teleport() -> void:
	print("level 1: card aim with a moving camera")
	var d := await _load_level()
	var ui = _main.get_node("Cards/CardHand")   # untyped: card scripts use the Game autoload
	var deck = _main.deck
	deck.draw_pile.clear()
	deck.hand.assign(["anatrasportele"])
	var f := d.fighter
	var target_world := f.global_position + Vector2(200, -20)      # open corridor floor
	var aim_screen: Vector2 = ui.to_screen(target_world)
	_check(target_world.distance_to(aim_screen) > 100.0, "camera has moved the map (screen != world)")
	ui.activate(0)
	ui.confirm_aim(aim_screen)
	_check(f.global_position.distance_to(target_world) < 1.0, "teleport lands where B aimed on screen (%s vs %s)" % [f.global_position, target_world])
	# no teleporting out of the map, into walls, onto furniture or through a locked door
	var game = root.get_node("Game")
	for bad in [Vector2(-400, -400), FloorView.tile_center(Vector2i(3, 3)), FloorView.tile_center(Vector2i(28, 10))]:
		deck.hand.assign(["anatrasportele"])
		game.reset()
		var before := f.global_position
		ui.activate(0)
		ui.confirm_aim(ui.to_screen(bad))
		_check(f.global_position == before and deck.hand == ["anatrasportele"] and game.mana == game.MAX_MANA,
			"teleport to %s refused (outside the map / void / locked auditorium): card stays, no mana spent" % bad)
	var wall_edge := Vector2(f.global_position.x, 24 * 48 + 4)           # 4 px inside the corridor's top wall line
	deck.hand.assign(["anatrasportele"])
	ui.activate(0)
	ui.confirm_aim(ui.to_screen(wall_edge))
	var tile_ok: bool = d.view.walkable.has(FloorView.tile_at(f.global_position))
	_check(f.global_position.distance_to(wall_edge) < 60.0 and f.global_position.y >= 24 * 48 + Fighter.RADIUS and tile_ok,
		"aiming at a wall edge lands on free floor next to it (%s)" % f.global_position)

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

# ---------- M6: the author's first 5 cards ----------

func _fake_enemy(at: Vector2) -> Node2D:
	var e: Node2D = load("res://tests/fake_enemy.gd").new()
	e.global_position = at
	_main.add_child(e)
	return e

## F1: the Stagista follower card (one follower at a time, Mudino counts).
func _test_stagista() -> void:
	print("Stagista (follower)")
	_check("stagista" in CardLibrary.ids(), "Stagista is in the deck list")
	_check(ResourceLoader.exists("res://assets/cards/stagista.png"), "Stagista card art exists")
	var c := await _cards(["stagista", "mudino", "stagista"])
	var f: Fighter = c.f
	var game = c.game
	var before: float = game.mana
	_check(c.deck.play(0, {"fighter": f}) == 0, "Stagista card plays")
	_check(game.mana == before - CardLibrary.PLACEHOLDER_COST_STAGISTA, "costs %d mana" % CardLibrary.PLACEHOLDER_COST_STAGISTA)
	var s = Follower.of(f)
	_check(s is Stagista and s.literate, "a literate Stagista joins the fighter")
	await _frames(2)
	_check(s.sprite.texture != null and s.sprite.texture.get_width() > 20, "she is drawn with her baked frames")
	_check(s.health == ceili(f.max_health / 2.0) and s.max_health == s.health, "she has half the fighter's health (%d of %d)" % [s.health, f.max_health])
	f.teleport_to(f.global_position + Vector2(250, 0))
	await _frames(10)
	_check(s.moving and s.sprite.texture in s._sets.walk.frames, "walking: walk frames")
	await _frames(90)
	_check(s.global_position.distance_to(f.global_position) < 80.0, "she follows the fighter (%.0f px)" % s.global_position.distance_to(f.global_position))
	_check(not s.moving and s.sprite.texture in s._sets.idle.frames, "standing: idle frames")
	_check(s.talk_min == 15.0 and s.talk_max == 60.0, "talks every 15-60 s")
	var said := {}
	for i in 30:
		s.talk_left = 0.01
		await _frames(1)
		said[s.bubble.text] = true
	_check(said.keys().all(func(t): return t in Stagista.LINES) and said.size() == 3, "she says only her 3 lines %s" % [said.keys()])
	_check(c.deck.play(0, {"fighter": f}) == 0 and Follower.all_of(f).size() == 2, "Mudino joins her: 2 followers")
	var mana: float = game.mana
	_check(c.deck.play(0, {"fighter": f}) == 2 and c.deck.hand.size() == 1 and game.mana == mana, "a third follower is refused (max 2), no mana spent")
	s.take_damage(s.max_health)
	await _frames(1)
	_check(Follower.all_of(f).size() == 1 and Follower.of(f) is Mudino, "at 0 health she dies, Mudino stays")
	_check(c.deck.play(0, {"fighter": f}) == 0 and Follower.all_of(f).size() == 2, "a free spot: the Stagista can come again")

## Followers: max 2, half the fighter's health, never aimed at but hurt by mob attacks in the area.
func _test_two_followers() -> void:
	print("Two followers + follower health")
	var c := await _cards(["stagista", "mudino", "ruggito", "ruggito", "incoraggiamento", "stagista"])
	var f: Fighter = c.f
	c.game.mana = c.game.MAX_MANA
	c.deck.play(0, {"fighter": f})
	c.deck.play(0, {"fighter": f})
	var list := Follower.all_of(f)
	_check(list.size() == 2 and list[0] is Stagista and list[1] is Mudino, "Stagista and Mudino both follow")
	_check(list.all(func(fo): return fo.max_health == ceili(f.max_health / 2.0)), "each has half the fighter's health")
	_check(CardLibrary.refusal("stagista", {"fighter": f}) == "Already has 2 followers", "a third is refused")
	c.game.mana = c.game.MAX_MANA
	_check(c.deck.play(0, {"fighter": f}) == 0 and "ruggito" in list[0].powers and not "ruggito" in list[1].powers, "Ruggito goes to the first follower")
	_check(c.deck.play(0, {"fighter": f}) == 0 and "ruggito" in list[1].powers, "a second Ruggito goes to the other one")
	_check(CardLibrary.refusal("ruggito", {"fighter": f}) == "Already has it", "both have Ruggito: refused")
	c.game.mana = c.game.MAX_MANA
	_check(c.deck.play(0, {"fighter": f}) == 0 and "incoraggiamento" in list[0].powers, "Incoraggiamento goes to the literate Stagista")
	f.teleport_to(f.global_position + Vector2(200, 0))
	await _frames(90)
	_check(list[0].global_position.distance_to(list[1].global_position) > 45.0, "the second walks behind the first, not on top of it (%.0f px)" % list[0].global_position.distance_to(list[1].global_position))
	list[0].take_damage(1)
	_check(list[0].health_bar != null and list[0].health == list[0].max_health - 1, "hurt: it loses health, its bar shows")
	list[1].take_damage(99)
	await _frames(1)
	_check(Follower.all_of(f).size() == 1 and CardLibrary.refusal("stagista", {"fighter": f}) == "", "at 0 health Mudino dies: a spot is free")
	for fo in Follower.all_of(f):
		fo.queue_free()
	# In a real room: the Gavel still goes for the fighter; its slam ring hurts a follower standing in it.
	var duel := await _mob_duel("floating_gavel", 2)
	var d: Dungeon = duel[0]
	var gavel: Mob = duel[1]
	f = d.fighter
	var near := Mudino.new()
	near.set_fighter(f)
	f.get_parent().add_child(near)
	var away := Mudino.new()
	away.set_fighter(f)
	f.get_parent().add_child(away)
	var hp0: int = near.health
	for i in 108:                           # 1.8 s: wind-up over the fighter, then the slam
		near.global_position = gavel.global_position
		away.global_position = gavel.global_position + Vector2(FloatingGavel.PLACEHOLDER_SLAM_RADIUS + 80, 0)
		await _frames(1)
	_check(gavel.target == f and gavel.global_position.distance_to(f.global_position) < FloatingGavel.PLACEHOLDER_SLAM_RADIUS, "the Gavel still aims at the fighter")
	_check(gavel.slams >= 1 and near.health == hp0 - FloatingGavel.PLACEHOLDER_SLAM_DAMAGE, "its slam hurts the follower in the ring (%d -> %d)" % [hp0, near.health])
	_check(away.health == away.max_health, "a follower outside the ring is not hurt")
	# A shot flying into a follower hits it and is used up; the fighter is not hurt.
	var shot := MobShot.new()
	shot.setup("", Vector2.ZERO, 1, 0.0, f)
	d.view.add_child(shot)
	shot.global_position = away.global_position
	var fhp: int = f.health
	await _frames(2)
	_check(away.health == away.max_health - 1 and not is_instance_valid(shot) and f.health == fhp, "a shot hits the follower in its way, not the fighter")
	near.queue_free()
	away.queue_free()

## F2: Ruggito, a follower power: roars now and every 10 s, nearby enemies walk away and don't attack.
func _test_ruggito() -> void:
	print("Ruggito (follower power)")
	_check(ResourceLoader.exists("res://assets/cards/ruggito.png"), "Ruggito card art exists")
	var c := await _cards(["ruggito", "mudino", "ruggito"])
	var f: Fighter = c.f
	_check(c.deck.play(0, {"fighter": f}) == 2 and c.deck.hand.size() == 3, "no follower: Ruggito refused, stays in hand")
	c.deck.play(1, {"fighter": f})
	var pet = Follower.of(f)
	await _frames(2)
	var near: Mob = FloorView.make_mob("goblin_judges")
	near.position = pet.global_position + Vector2(150, 0)
	var far: Mob = FloorView.make_mob("goblin_judges")
	far.position = pet.global_position + Vector2(Follower.PLACEHOLDER_ROAR_RADIUS + 200, 0)
	_main.add_child(near)
	_main.add_child(far)
	await _frames(1)
	near.activate(f)
	var roars := []
	pet.roared.connect(func(n): roars.append(n))
	_check(c.deck.play(0, {"fighter": f}) == 0 and "ruggito" in pet.powers, "Ruggito plays on Mudino")
	_check(roars.size() == 1 and pet.bubble.text == Follower.PLACEHOLDER_ROAR_LINE, "it roars at once (\"%s\")" % pet.bubble.text)
	_check(near.is_scared() and not far.is_scared(), "the near enemy is scared, the far one is not")
	far.queue_free()
	var d0 := near.global_position.distance_to(f.global_position)
	var shots := 0
	for i in 100:   # goblin shoots at 1.36 s of its loop; the scare lasts 2 s
		await _frames(1)
		shots += root.find_children("*", "MobShot", true, false).size()
	_check(near.global_position.distance_to(f.global_position) > d0 + 40.0, "the scared enemy walks away (%.0f -> %.0f px)" % [d0, near.global_position.distance_to(f.global_position)])
	_check(shots == 0 and not near.bubble.is_showing(), "the scared enemy does not attack or shout")
	_check(c.deck.play(0, {"fighter": f}) == 2, "a second Ruggito is refused (already has it)")
	await _frames(300)
	await _frames(305)
	_check(roars.size() == 2, "it roars again after 10 s")
	var boss: Mob = FloorView.make_mob("goblin_judges")
	boss.is_boss = true
	boss.scare(2.0)
	_check(not boss.is_scared(), "bosses are not scared")
	boss.free()
	pet.take_damage(Follower.PLACEHOLDER_HEALTH)
	await _frames(1)
	c.deck.hand.assign(["ruggito"])
	c.deck.hand_state.clear()
	_check(c.deck.play(0, {"fighter": f}) == 2, "the follower died: power gone, Ruggito needs a new follower")

## F3: Incoraggiamento, a power for literate followers: cheers each fighter kill, +1 confidence.
func _test_incoraggiamento() -> void:
	print("Incoraggiamento (literate follower power) + confidence")
	_check(ResourceLoader.exists("res://assets/cards/incoraggiamento.png"), "Incoraggiamento card art exists")
	var c := await _cards(["incoraggiamento", "mudino", "incoraggiamento"])
	var f: Fighter = c.f
	var game = c.game
	_check(game.confidence == 0, "confidence starts at 0")
	_check(c.deck.play(0, {"fighter": f}) == 2, "no follower: refused")
	c.deck.play(1, {"fighter": f})
	_check(c.deck.play(0, {"fighter": f}) == 2 and c.deck.hand.size() == 2, "Mudino is not literate: refused, stays in hand")
	Follower.of(f).take_damage(Follower.PLACEHOLDER_HEALTH)
	await _frames(1)
	CardLibrary.apply("stagista", {"fighter": f})
	var s = Follower.of(f)
	_check(c.deck.play(0, {"fighter": f}) == 0 and "incoraggiamento" in s.powers, "plays on the Stagista")
	_check(Follower.ENCOURAGEMENT_WORDS.all(func(w): return w in s.lines), "her lines now include %s" % [Follower.ENCOURAGEMENT_WORDS])
	_check(Follower.GIFT_WORDS.all(func(w): return w not in s.lines), "gift mode words stay off")
	_check(c.deck.play(0, {"fighter": f}) == 2, "a second Incoraggiamento is refused")
	# A snip kill: she cheers, +1 confidence.
	f.facing = Vector2.RIGHT
	var mob: Mob = FloorView.make_mob("goblin_judges")
	mob.position = f.global_position + Vector2(40, 0)
	_main.add_child(mob)
	await _frames(1)
	mob.activate(f)
	mob.health = 1
	f.attack()
	await _frames(2)
	_check(not is_instance_valid(mob) or mob.is_queued_for_deletion(), "the fighter's snip kills the enemy")
	_check(game.confidence == 1, "a fighter kill gives +1 confidence (%d)" % game.confidence)
	_check(s.bubble.is_showing() and s.bubble.text in Follower.ENCOURAGEMENT_WORDS, "she cheers \"%s\"" % s.bubble.text)
	# Card kills don't count (DESIGN "Killer"): Sentenza and Pioggia graffette.
	var m2: Mob = FloorView.make_mob("goblin_judges")
	m2.position = f.global_position + Vector2(200, 0)
	_main.add_child(m2)
	await _frames(1)
	m2.activate(f)
	m2.execute()
	await _frames(1)
	var m3: Mob = FloorView.make_mob("goblin_judges")
	m3.position = f.global_position + Vector2(200, 60)
	_main.add_child(m3)
	await _frames(1)
	m3.activate(f)
	m3.health = 1
	_check(PaperClipRain.drop_on_screen(f) >= 1, "paper clips fall")
	await _frames(40)
	_check(not is_instance_valid(m3), "the clip kills the enemy")
	_check(game.confidence == 1, "Sentenza and Pioggia graffette kills give no confidence (%d)" % game.confidence)

func _test_author_cards() -> void:
	print("author's cards: Mudino, Devastazione, Rilassamento, Pioggia graffette")
	_check(CardLibrary.new_ids().all(func(id): return id in CardLibrary.ids()), "the 5 author's cards are in the deck list")
	# Mudino: a pet follows the fighter and says its lines; it is a follower (one at a time).
	var c := await _cards(["mudino"])
	var f: Fighter = c.f
	c.deck.play(0, {"fighter": f})
	var pets := _main.get_children().filter(func(n): return n is Mudino)
	_check(pets.size() == 1, "Mudino summons a pet")
	f.teleport_to(f.global_position + Vector2(250, 0))
	await _frames(90)
	_check(pets[0].global_position.distance_to(f.global_position) < 80.0, "the pet follows the fighter (%.0f px)" % pets[0].global_position.distance_to(f.global_position))
	pets[0].talk_left = 0.01
	await _frames(2)
	_check(pets[0].bubble.is_showing() and pets[0].bubble.text in Mudino.LINES, "the pet says \"%s\"" % pets[0].bubble.text)
	c.deck.hand.assign(["mudino"])
	c.deck.hand_state.clear()
	_check(c.deck.play(0, {"fighter": f}) == 0, "a second Mudino fits (max 2 followers)")
	c.deck.hand.assign(["mudino"])
	c.deck.hand_state.clear()
	_check(c.deck.play(0, {"fighter": f}) == 2 and c.deck.hand == ["mudino"], "a third Mudino is refused (max 2), stays in hand")
	# Devastazione: for 15 s hits reach twice as far (pierce through to enemies behind).
	c = await _cards(["devastazione"])
	f = c.f
	f.facing = Vector2.RIGHT
	var near := _fake_enemy(f.global_position + Vector2(50, 0))
	var far := _fake_enemy(f.global_position + Vector2(100, 0))
	f.attack()
	await _frames(80)
	_check(near.hits == 1 and far.hits == 0, "normal snip: only the near enemy")
	c.game.reset()
	c.deck.play(0, {"fighter": f})
	f.attack()
	_check(c.game.mana == c.game.MAX_MANA - CardLibrary.PLACEHOLDER_COST_DEVASTAZIONE, "hits cost no mana (only the card was paid)")
	await _frames(80)
	_check(near.hits == 2 and far.hits == 1, "Devastazione: the snip pierces to the enemy behind")
	c.game.reset()                  # full: no refill can hide a payment
	for i in 3:                     # a full combo, spin cut included
		f.attack()
		await _frames(10)
	_check(near.hits == 5 and c.game.mana == c.game.MAX_MANA, "Devastazione: the spin cut costs no mana")
	var eff: TimedEffect = f.get_node("Effect_devastazione")
	_check(is_equal_approx(eff.time_left + 80.0 / 60.0, TimedEffect.PLACEHOLDER_DEVASTAZIONE_TIME) or eff.time_left > 13.0, "lasts 15 s (%.1f left)" % eff.time_left)
	eff.time_left = 0.02   # skip to the end
	await _frames(3)
	_check(f.reach_multiplier == 1.0 and not f.has_node("Effect_devastazione"), "after 15 s hits are normal again")
	# Rilassamento: standing still gives +1 mana per second (on top of the normal +1 per second).
	c = await _cards(["rilassamento"])
	f = c.f
	c.deck.play(0, {"fighter": f})
	c.game.add_mana(-c.game.MAX_MANA)
	await _frames(180)  # 3 s still
	var still_gain: float = c.game.mana
	_check(still_gain >= 5, "standing still 3 s: +%d mana (3 card + 3 normal)" % still_gain)
	c.game.add_mana(-c.game.MAX_MANA)
	Input.action_press("fighter_right")
	await _frames(180)  # 3 s walking
	Input.action_release("fighter_right")
	_check(c.game.mana <= 4, "walking: only the normal regen, 3 s x 1.2 (+%d)" % c.game.mana)
	f.get_node("Effect_rilassamento").time_left = 0.02
	await _frames(3)
	_check(not f.has_node("Effect_rilassamento"), "Rilassamento ends after its time")
	# Pioggia graffette: a clip falls on every enemy on screen, 50 damage each; off-screen ones are spared.
	c = await _cards(["pioggia_graffette"])
	f = c.f
	var a := _fake_enemy(f.global_position + Vector2(-150, 40))
	var b := _fake_enemy(f.global_position + Vector2(180, -60))
	var off := _fake_enemy(f.global_position + Vector2(5000, 0))
	c.deck.play(0, {"fighter": f})
	_check(_main.get_children().filter(func(n): return n is PaperClipRain).size() == 2, "2 paper clips fall (2 enemies on screen)")
	_check(a.hits == 0, "no damage before the clip lands")
	await _frames(30)
	_check(a.damage_taken == PaperClipRain.PLACEHOLDER_DAMAGE and b.damage_taken == PaperClipRain.PLACEHOLDER_DAMAGE, "each clip impales for %d" % PaperClipRain.PLACEHOLDER_DAMAGE)
	_check(off.hits == 0, "enemies off screen are not hit")
	await _frames(40)
	_check(not _main.get_children().any(func(n): return n is PaperClipRain), "the clips vanish")

func _test_rotolata_roll() -> void:
	print("Rotolata roll")
	var d := await _load_level()
	_clear_all_rooms(d)
	var f := d.fighter
	d.go_to_floor(2, Vector2i(37, 7))     # Map Room, left of the big map table (tiles 39-42)
	await _frames(2)
	var x0 := f.global_position.x
	f.dash(Vector2.RIGHT)
	await _frames(20)
	_check(f.global_position.x < 39 * LevelData.TILE, "a dash is stopped by the table")
	f.teleport_to(FloorView.tile_center(Vector2i(37, 7)))
	await _press("fighter_ability_1")
	_check(not f.is_rolling(), "no roll without the card")
	CardLibrary.apply("rotolata", {"fighter": f})
	_check("rotolata" in f.abilities and f.has_node("Rotolata"), "Rotolata gives the roll ability")
	var mob := FloorView.make_mob("tombstone")
	mob.position = FloorView.tile_center(Vector2i(38, 7))
	d.view.add_child(mob)
	await _frames(1)
	f.facing = Vector2.RIGHT
	await _press("fighter_ability_1")
	_check(f.is_rolling(), "its ability button (L2 / U) rolls")
	await _frames(40)
	_check(not f.is_rolling() and FloorView.tile_at(f.global_position).x >= 43, "the roll passes under the table (tile %s)" % FloorView.tile_at(f.global_position))
	_check(mob.health == mob.max_health - Fighter.PLACEHOLDER_ROLL_DAMAGE, "the roll hurts the enemy it passes, once (%d)" % mob.health)
	_check(f.collision_mask == Fighter.LAYER_WALLS | Fighter.LAYER_LOW, "after the roll tables block again")
	await _press("fighter_ability_1")
	_check(not f.is_rolling(), "roll on cooldown")
	# Columns still stop it: Museum Hall column at tile (13, 4).
	d.go_to_floor(2, Vector2i(11, 4))
	await _frames(2)
	f.get_node("Rotolata").cooldown_left = 0.0
	f.facing = Vector2.RIGHT
	f.get_node("Rotolata").do_roll(Vector2.RIGHT)
	await _frames(40)
	_check(f.global_position.x < 13 * LevelData.TILE, "a column stops the roll")

# ---------- M7: Law cards ----------

func _test_law_cards() -> void:
	print("Law cards: Risarcimento, Cavillo, Obiezione, Prova, Condono, Panino")
	var ids := CardLibrary.ids()
	_check(CardLibrary.law_ids().size() == 11 and CardLibrary.law_ids().all(func(id): return id in ids), "the 11 Law cards are in the deck list")
	_check("panino" in ids and not "heal" in ids, "Panino al Prosciutto replaces Heal in the deck")
	# Risarcimento: for 10 s, health lost comes back as mana.
	var c := await _cards(["risarcimento"])
	var f: Fighter = c.f
	c.deck.play(0, {"fighter": f})
	c.game.add_mana(-5)
	var m0: float = c.game.mana
	f.take_damage(3)
	_check(c.game.mana == m0 + 3, "Risarcimento: 3 damage taken = +3 mana (%d -> %d)" % [m0, c.game.mana])
	f.get_node("Effect_risarcimento").time_left = 0.02
	await _frames(3)
	m0 = c.game.mana
	f.take_damage(2)
	_check(c.game.mana == m0, "after 10 s damage gives no mana")
	# Cavillo: the next card costs 0, the one after costs normal.
	c = await _cards(["cavillo", "rage", "rage"])
	f = c.f
	c.deck.play(0, {"fighter": f})
	_check(c.game.mana == c.game.MAX_MANA - CardLibrary.PLACEHOLDER_COST_CAVILLO, "Cavillo costs %d" % CardLibrary.PLACEHOLDER_COST_CAVILLO)
	var m1: float = c.game.mana
	c.deck.play(c.deck.hand.find("rage"), {"fighter": f})
	_check(c.game.mana == m1 and c.deck.free_cards == 0, "the next card is free")
	c.deck.play(c.deck.hand.find("rage"), {"fighter": f})
	_check(c.game.mana == m1 - CardLibrary.PLACEHOLDER_COST_RAGE, "the card after costs normal")
	# Obiezione: cancels the next hit only.
	c = await _cards(["obiezione"])
	f = c.f
	c.deck.play(0, {"fighter": f})
	f.take_damage(5)
	_check(f.health == f.max_health and f.block_hits == 0, "Obiezione cancels the next hit")
	f.take_damage(2)
	_check(f.health == f.max_health - 2, "the hit after lands")
	# Prova schiacciante: the next attack that lands deals double, then back to normal.
	c = await _cards(["prova_schiacciante"])
	f = c.f
	f.facing = Vector2.RIGHT
	var e := _fake_enemy(f.global_position + Vector2(40, 0))
	f.attack()
	await _frames(80)
	_check(e.damage_taken == 1, "a normal snip deals 1")
	c.deck.play(0, {"fighter": f})
	f.attack()
	await _frames(80)
	_check(e.damage_taken == 3, "Prova schiacciante: the next snip deals 2")
	f.attack()
	await _frames(80)
	_check(e.damage_taken == 4 and f.next_hit_multiplier == 1, "then back to 1")
	# Condono: +2 mana (no bad effects exist yet).
	c = await _cards(["condono"])
	c.game.add_mana(4 - c.game.MAX_MANA)
	c.deck.play(0, {"fighter": c.f})
	_check(c.game.mana == 4 - CardLibrary.PLACEHOLDER_COST_CONDONO + CardLibrary.PLACEHOLDER_CONDONO_MANA, "Condono: +2 mana (%d)" % c.game.mana)
	# Panino al Prosciutto: refills health like Heal did.
	c = await _cards(["panino"])
	c.f.take_damage(6)
	c.deck.play(0, {"fighter": c.f})
	_check(c.f.health == c.f.max_health, "Panino refills health")

func _mob_in_arena(id: String, at: Vector2, f: Fighter) -> Mob:
	var mob := FloorView.make_mob(id)
	mob.position = at
	_main.add_child(mob)
	await _frames(1)
	mob.activate(f)
	return mob

func _test_law_enemy_cards() -> void:
	print("Law cards on enemies: Ordine, Sentenza, Campanella, Sciopero")
	# Ordine: drop on an enemy, it freezes 3 s. On empty floor the card stays in hand.
	var c := await _cards(["ordine", "sentenza"])
	var f: Fighter = c.f
	var mob := await _mob_in_arena("goblin_judges", f.global_position + Vector2(260, 0), f)
	var r = c.deck.play(0, {"fighter": f, "target": f.global_position + Vector2(-300, 0)})
	_check(r == 2 and c.deck.hand[0] == "ordine" and c.game.mana == c.game.MAX_MANA, "Ordine on empty floor: refused, card stays, no mana spent")
	await _frames(30)
	var pos0 := mob.global_position
	var loop0 := mob.loop_t
	r = c.deck.play(0, {"fighter": f, "target": mob.global_position + Vector2(20, 10)})
	_check(r == 0 and mob.frozen_left > 2.9, "Ordine on an enemy: frozen 3 s")
	await _frames(120)
	_check(mob.global_position == pos0 and mob.loop_t == loop0, "a frozen enemy does not move or attack")
	await _frames(70)
	_check(mob.frozen_left == 0.0 and mob.loop_t != loop0, "it moves again after 3 s")
	# Sentenza: refused above 30% health, kills at once under it, with a stamp.
	r = c.deck.play(c.deck.hand.find("sentenza"), {"fighter": f, "target": mob.global_position})
	_check(r == 2 and "sentenza" in c.deck.hand, "Sentenza on a healthy enemy: refused, card stays")
	var beaten := [false]
	mob.defeated.connect(func(_m): beaten[0] = true)
	mob.health = 1
	c.game.reset()
	r = c.deck.play(c.deck.hand.find("sentenza"), {"fighter": f, "target": mob.global_position})
	_check(r == 0 and beaten[0], "Sentenza on a weak enemy: it dies at once")
	_check(_main.get_children().any(func(n): return n is VerdictStamp), "a GUILTY stamp marks the spot")
	# Sentenza beats the Appeal Ghost's appeal.
	c = await _cards(["sentenza"])
	f = c.f
	var ghost := await _mob_in_arena("appeal_ghost", f.global_position + Vector2(200, 0), f)
	ghost.health = 1
	var gone := [false]
	ghost.defeated.connect(func(_m): gone[0] = true)
	c.deck.play(0, {"fighter": f, "target": ghost.global_position})
	_check(gone[0] and not ghost.appealed, "Sentenza: no appeal for the Appeal Ghost")
	# Campanella: every enemy stops 3 s.
	c = await _cards(["campanella"])
	f = c.f
	var a := await _mob_in_arena("goblin_judges", f.global_position + Vector2(260, 0), f)
	var b := await _mob_in_arena("spinning_globe", f.global_position + Vector2(-260, 0), f)
	c.deck.play(0, {"fighter": f})
	_check(a.frozen_left > 2.9 and b.frozen_left > 2.9, "Campanella: all enemies stop 3 s")
	# Sciopero: enemies keep moving but don't attack for 5 s.
	c = await _cards(["sciopero"])
	f = c.f
	mob = await _mob_in_arena("goblin_judges", f.global_position + Vector2(300, 0), f)
	c.deck.play(0, {"fighter": f})
	await _frames(240)   # 4 s: a whole attack loop
	_check(not _main.get_children().any(func(n): return n is MobShot) and f.health == f.max_health, "Sciopero: no shots, no damage for 5 s")
	_check(mob.global_position.x < f.global_position.x + 300.0 - 10.0, "enemies on strike still walk")
	await _frames(240)
	_check(_main.get_children().any(func(n): return n is MobShot) or f.health < f.max_health, "after 5 s they attack again")

# ---------- History cards (Claude's placeholder designs, 2026-11-18) ----------

func _test_history_cards() -> void:
	print("History cards: Catapulta .. Polvere da Sparo")
	var ids := CardLibrary.ids()
	var hist := CardLibrary.history_ids()
	_check(hist.size() == CardLibrary.law_ids().size() and hist.all(func(id): return id in ids), "as many History cards as Law cards (11), all in the deck list")
	_check(hist.all(func(id): return id in CardLibrary.act1_ids()), "History cards are Act I cards (Act II forgets them)")
	_check(hist.all(func(id): return ResourceLoader.exists("res://assets/cards/%s.png" % id)), "every History card has art")
	_check(hist.all(func(id): return Sfx.CARD_SOUNDS.has(id)), "every History card has a sound")
	_check(not ResourceLoader.exists("res://assets/cards/heal.png") and not Sfx.CARD_SOUNDS.has("heal"), "Heal is gone (art, sound)")
	# Catapulta: drag anywhere, a boulder falls there and hurts what is under it.
	var c := await _cards(["catapulta"])
	var f: Fighter = c.f
	var spot := f.global_position + Vector2(300, 0)
	var e := _fake_enemy(spot + Vector2(30, 0))
	var far := _fake_enemy(spot + Vector2(400, 0))
	_check(CardLibrary.needs_target("catapulta"), "Catapulta needs a target")
	_check(c.deck.play(0, {"fighter": f, "target": spot}) == 0, "Catapulta plays on an empty spot")
	_check(e.damage_taken == 0, "the boulder is still falling")
	await _frames(60)
	_check(e.damage_taken == CardLibrary.PLACEHOLDER_CATAPULTA_DAMAGE and far.damage_taken == 0, "it lands: %d damage under it, nothing far away" % CardLibrary.PLACEHOLDER_CATAPULTA_DAMAGE)
	e.queue_free()
	far.queue_free()
	# Damnatio Memoriae: on an enemy, it loses her for 6 s.
	c = await _cards(["damnatio_memoriae"])
	f = c.f
	var mob := await _mob_in_arena("goblin_judges", f.global_position + Vector2(260, 0), f)
	var r = c.deck.play(0, {"fighter": f, "target": f.global_position + Vector2(-300, 0)})
	_check(r == 2 and c.deck.hand[0] == "damnatio_memoriae", "Damnatio on empty floor: refused, card stays")
	r = c.deck.play(0, {"fighter": f, "target": mob.global_position})
	_check(r == 0 and mob.is_lost(), "Damnatio on an enemy: it forgets her")
	# Annibale alle Porte: enemies near her panic.
	c = await _cards(["annibale"])
	f = c.f
	var near := await _mob_in_arena("goblin_judges", f.global_position + Vector2(200, 0), f)
	var away := await _mob_in_arena("spinning_globe", f.global_position + Vector2(900, 0), f)
	c.deck.play(0, {"fighter": f})
	_check(near.is_scared() and not away.is_scared(), "Annibale: near enemies panic, far ones don't")
	# Vesuvio: near enemies take damage and stop.
	c = await _cards(["vesuvio"])
	f = c.f
	near = await _mob_in_arena("goblin_judges", f.global_position + Vector2(200, 0), f)
	away = await _mob_in_arena("spinning_globe", f.global_position + Vector2(900, 0), f)
	var hp0: int = near.health
	c.deck.play(0, {"fighter": f})
	_check(near.health == hp0 - CardLibrary.PLACEHOLDER_VESUVIO_DAMAGE and near.frozen_left > 2.9, "Vesuvio: near enemy -2 health, still 3 s")
	_check(away.frozen_left == 0.0, "far enemies are untouched")
	_check(_main.get_children().any(func(n): return n is AshCloud), "an ash cloud is drawn")
	# Peste Nera: 2 damage every 2 s to enemies near her, for 8 s.
	c = await _cards(["peste_nera"])
	f = c.f
	e = _fake_enemy(f.global_position + Vector2(150, 0))
	far = _fake_enemy(f.global_position + Vector2(900, 0))
	c.deck.play(0, {"fighter": f})
	await _frames(125)
	_check(e.damage_taken == TimedEffect.PLACEHOLDER_PESTE_DAMAGE and far.damage_taken == 0, "Peste Nera: first tick after 2 s (%d)" % e.damage_taken)
	await _frames(400)
	_check(e.damage_taken == 4 * TimedEffect.PLACEHOLDER_PESTE_DAMAGE, "4 ticks in 8 s, then it stops (%d)" % e.damage_taken)
	e.queue_free()
	far.queue_free()
	# Rinascimento: heals 1 every 2 s.
	c = await _cards(["rinascimento"])
	f = c.f
	f.take_damage(5)
	var h0 := f.health
	c.deck.play(0, {"fighter": f})
	await _frames(250)
	_check(f.health == h0 + 2 * TimedEffect.PLACEHOLDER_RINASCIMENTO_HEAL, "Rinascimento: +1 health every 2 s (%d -> %d)" % [h0, f.health])
	# Testuggine: no damage, no attacks for 4 s, then back to normal.
	c = await _cards(["testuggine"])
	f = c.f
	c.deck.play(0, {"fighter": f})
	f.take_damage(5)
	_check(f.health == f.max_health and f.silenced, "Testuggine: hits do nothing, she can't attack")
	f.get_node("Effect_testuggine").time_left = 0.02
	await _frames(3)
	f.take_damage(2)
	_check(f.health == f.max_health - 2 and not f.silenced and f.damage_taken_multiplier == 1, "after 4 s hits land and she attacks again")
	# Panem et Circenses: each kill gives health and mana.
	c = await _cards(["panem_circenses"])
	f = c.f
	c.deck.play(0, {"fighter": f})
	f.take_damage(3)
	c.game.add_mana(-5)
	var m0: int = c.game.mana
	h0 = f.health
	f.killed.emit(null)
	_check(f.health == h0 + TimedEffect.PLACEHOLDER_PANEM_HEAL and c.game.mana == m0 + TimedEffect.PLACEHOLDER_PANEM_MANA, "Panem et Circenses: a kill = +1 health, +2 mana")
	# Corsi e Ricorsi: the last 2 played cards come back on top.
	c = await _cards(["rage", "shield", "corsi_ricorsi"], ["greed"])
	f = c.f
	c.deck.play(0, {"fighter": f})
	c.deck.play(0, {"fighter": f})
	c.deck.play(0, {"fighter": f})
	_check(c.deck.draw_pile == ["greed", "shield", "rage"], "Corsi e Ricorsi: the last 2 played cards are back on top, Rage drawn next %s" % str(c.deck.draw_pile))
	# Nota a piè di Pagina: draw 1, +2 mana.
	c = await _cards(["nota_pie_pagina"], ["greed"])
	f = c.f
	c.deck.play(0, {"fighter": f})
	_check(c.deck.hand == ["greed"] and c.game.mana == c.game.MAX_MANA - CardLibrary.PLACEHOLDER_COST_NOTA + CardLibrary.PLACEHOLDER_NOTA_MANA, "Nota: draws 1 card and gives +2 mana (%d)" % c.game.mana)
	# Polvere da Sparo: the next scissor hit explodes, once.
	c = await _cards(["polvere_da_sparo"])
	f = c.f
	f.facing = Vector2.RIGHT
	e = _fake_enemy(f.global_position + Vector2(40, 0))
	c.deck.play(0, {"fighter": f})
	f.attack()
	await _frames(80)
	_check(e.damage_taken == 1 + TimedEffect.PLACEHOLDER_POLVERE_DAMAGE and f.get_node_or_null("Effect_polvere_da_sparo") == null, "Polvere: the snip explodes (+%d), then it is used up (%d)" % [TimedEffect.PLACEHOLDER_POLVERE_DAMAGE, e.damage_taken])
	f.attack()
	await _frames(80)
	_check(e.damage_taken == 2 + TimedEffect.PLACEHOLDER_POLVERE_DAMAGE, "the next snip is normal")
	e.queue_free()

func _test_appello() -> void:
	print("Appello and the card UI for Law cards")
	var c := await _cards(["appello", "rage", "ordine"])
	var f: Fighter = c.f
	var ui = c.ui
	var r = c.deck.play(0, {"fighter": f, "pick": "rage"})
	_check(r == 2 and c.game.mana == c.game.MAX_MANA, "Appello with nothing played: refused")
	c.deck.play(c.deck.hand.find("rage"), {"fighter": f})
	_check(c.deck.played == ["rage"], "played cards go to the played pile")
	var m0: float = c.game.mana
	ui.activate(c.deck.hand.find("appello"))
	_check(ui.picking and ui.pick_options() == ["rage"], "Appello opens the played-card picker")
	ui.confirm_pick(0)
	_check("rage" in c.deck.hand and not "appello" in c.deck.hand, "the picked card is back in hand")
	_check(c.game.mana == m0 - CardLibrary.PLACEHOLDER_COST_APPELLO - CardLibrary.PLACEHOLDER_COST_RAGE, "Appello costs 1 + the card's cost")
	_check(c.deck.played == ["appello"], "Rage left the played pile, Appello joined it")
	# Enemy cards through the UI: aim, then confirm on the enemy.
	var mob := await _mob_in_arena("goblin_judges", f.global_position + Vector2(220, 0), f)
	ui.activate(c.deck.hand.find("ordine"))
	_check(ui.aiming, "Ordine starts aiming")
	ui.confirm_aim(ui.to_screen(mob.global_position))
	_check(mob.frozen_left > 0.0 and not "ordine" in c.deck.hand, "aim + confirm on an enemy freezes it")

# ---------- M8: hammer + paper balls ----------

func _test_weapon_slots() -> void:
	print("one weapon in hand, backpack, ability buttons, passive slot")
	var c := await _cards(["martellone", "palline_carta", "lancio_martello", "palla_ombra", "richiamo", "terremoto"])
	var f: Fighter = c.f
	var game = c.game
	_check(f.weapon == "scissors" and f.backpack.is_empty() and f.weapon_action("scissors") == "fighter_attack_1", "she starts with the scissors in hand (Square / left click)")
	_check(not f.get_node("BackGear").visible, "nothing on her back: no backpack drawn")
	_check(CardLibrary.refusal("lancio_martello", {"fighter": f}) == "Needs Martellone", "Lancio del martello refused without Martellone")
	_check(CardLibrary.refusal("terremoto", {"fighter": f}) == "Needs Martellone", "Terremoto refused without Martellone")
	_check(CardLibrary.refusal("cambio_arma", {"fighter": f}) == "No other weapon", "Cambio arma refused with an empty backpack")
	game.mana = 10
	c.deck.play(c.deck.hand.find("martellone"), {"fighter": f})
	_check(f.weapon == "martellone" and f.backpack == ["scissors"] and f.weapon_action("martellone") == "fighter_attack_1"
		and f.weapon_action("scissors") == "" and f.has_node("Hammer"), "Martellone in hand, the scissors go on her back")
	await _frames(2)
	_check(f.get_node("BackGear").visible, "the backpack shows")
	_check(CardLibrary.refusal("martellone", {"fighter": f}) == "", "a second Martellone is allowed (levels up)")
	game.mana = 10
	c.deck.play(c.deck.hand.find("palline_carta"), {"fighter": f})
	_check(f.weapon == "palline" and f.backpack == ["scissors", "martellone"] and f.has_node("PaperBallGun") and f.has_node("Hammer"),
		"Palline di carta in hand, two weapons on her back")
	game.mana = 10
	c.deck.play(c.deck.hand.find("palla_ombra"), {"fighter": f})
	game.mana = 10
	c.deck.play(c.deck.hand.find("lancio_martello"), {"fighter": f})
	_check(f.ability_buttons == ["palla_ombra", "lancio_martello", "", ""], "abilities fill Triangle then Circle in play order (%s)" % [f.ability_buttons])
	_check(f.ability_action("lancio_martello") == "fighter_ability_2", "Lancio del martello on Circle / L")
	var saved := f.ability_buttons.duplicate()
	f.ability_buttons.assign(["palla_ombra", "lancio_martello", "a", "b"])
	_check(CardLibrary.refusal("rotolata", {"fighter": f}) == "All 4 ability buttons are full", "a 5th ability is refused")
	f.ability_buttons.assign(saved)
	game.mana = 10
	c.deck.play(c.deck.hand.find("richiamo"), {"fighter": f})
	_check(f.passives == ["richiamo"], "Richiamo takes the passive slot")
	_check(CardLibrary.refusal("richiamo", {"fighter": f}) == "", "a second Richiamo is allowed (levels up)")
	f.passives.clear()
	f.passives.append("other")
	_check(CardLibrary.refusal("richiamo", {"fighter": f}) == "Passive slot full", "passive refused when the slot is full")

func _test_hammer() -> void:
	print("Martellone slam")
	var f := await _load_main()
	CardLibrary.apply("martellone", {"fighter": f})
	var h: Hammer = f.get_node("Hammer")
	f.facing = Vector2.RIGHT
	var e := _enemy_at(f.global_position + Vector2(85, 0))
	var behind := _enemy_at(f.global_position + Vector2(-85, 0))
	await _press("fighter_attack_1")
	_check(h.state == Hammer.State.WINDUP and f.move_factor < 1.0, "Square starts the wind-up, she slows down")
	await _frames(10)
	_check(e.hits == 0, "no damage during the wind-up")
	await _frames(26)
	_check(e.hits == 1 and e.damage_taken == f.attack_damage * Hammer.PLACEHOLDER_DAMAGE, "the slam hits in front for %.1f (snip range is %d px, enemy at 85)" % [e.damage_taken, Fighter.PLACEHOLDER_SNIP_RANGE])
	_check(behind.hits == 0, "the slam misses behind her")
	await _frames(26)
	_check(h.state == Hammer.State.READY and f.move_factor == 1.0, "ready again, full speed")
	CardLibrary.apply("forbici", {"fighter": f})
	await _press("fighter_attack_1")
	_check(f.combo_step == 1 and h.state == Hammer.State.READY, "back on the scissors: the button snips")
	await _frames(60)
	CardLibrary.apply("martellone", {"fighter": f})
	await _press("fighter_attack_1")
	f.dash(Vector2.UP)
	await _frames(30)
	_check(e.hits == 1 and h.state == Hammer.State.READY, "a dash cancels the wind-up")

func _test_card_levels() -> void:
	print("duplicate cards level up (+20% damage, timed: +1 full duration)")
	var c := await _cards(["martellone", "martellone", "terremoto", "terremoto", "palla_ombra", "palla_ombra"])
	var f: Fighter = c.f
	var game = c.game
	for id in ["martellone", "martellone", "terremoto", "terremoto", "palla_ombra", "palla_ombra"]:
		game.mana = game.MAX_MANA
		var res = c.deck.play(c.deck.hand.find(id), {"fighter": f})
		_check(res == 0, "%s played (level %d)" % [id, f.card_level(id)])
	_check(f.card_level("martellone") == 2 and f.weapon == "martellone" and f.backpack == ["scissors"], "second Martellone: level 2, still one hammer")
	_check(f.card_level("terremoto") == 2 and f.card_level("palla_ombra") == 2, "Terremoto and Palla ombra level 2")
	_check(f.level_damage("x", 3) == 3, "level 0/1: base damage")
	f.card_levels["x"] = 3
	_check(f.level_damage("x", 10) == 14 and f.level_damage("x", 3) == 5, "level 3 = +40% (10 -> 14, 3 -> 4.2 -> 5)")
	# Real slam at level 2: 3 x attack_damage -> +20%, rounded up.
	var h: Hammer = f.get_node("Hammer")
	h.quake = false
	f.facing = Vector2.RIGHT
	var e := _enemy_at(f.global_position + Vector2(85, 0))
	var base := f.attack_damage * Hammer.PLACEHOLDER_DAMAGE
	await _press("fighter_attack_1")
	await _frames(40)
	_check(e.hits == 1 and is_equal_approx(e.damage_taken, base * 1.2), "level-2 slam deals %.1f (base %.1f)" % [e.damage_taken, base])
	var ring := QuakeRing.spawn(f.get_parent(), f.global_position + Vector2(0, 400), f.level_damage("terremoto", QuakeRing.PLACEHOLDER_DAMAGE))
	_check(ring.damage == ceili(QuakeRing.PLACEHOLDER_DAMAGE * 1.2 - 0.0001), "level-2 Terremoto ring deals %d" % ring.damage)
	# Timed card: Devastazione twice = 30 s, level 2; snips +20%; used up -> level gone.
	var eff := TimedEffect.start(f, "devastazione")
	eff.time_left = 5.0
	TimedEffect.start(f, "devastazione")
	_check(is_equal_approx(eff.time_left, 5.0 + TimedEffect.PLACEHOLDER_DEVASTAZIONE_TIME) and f.card_level("devastazione") == 2, "second Devastazione adds a full 15 s (%.1f left), level 2" % eff.time_left)
	var d := _enemy_at(f.global_position + Vector2(40, 0))
	f.equip_weapon("scissors")
	f.attack()
	await _frames(26)
	var snip := f.attack_damage * Fighter.PLACEHOLDER_SCISSOR_DAMAGE
	_check(is_equal_approx(d.damage_taken, snip * 1.2), "level-2 Devastazione snip deals %.1f (base %.1f)" % [d.damage_taken, snip])
	eff.time_left = 0.02
	await _frames(3)
	_check(f.card_level("devastazione") == 0, "Devastazione over: level resets")

func _test_weapon_swap() -> void:
	print("weapons: infinite uses, swaps, levels, Forbici, Cambio arma")
	var c := await _cards(["martellone", "forbici", "cambio_arma", "forbici"])
	var f: Fighter = c.f
	var game = c.game
	var play := func(id: String) -> int:
		game.mana = game.MAX_MANA
		return c.deck.play(c.deck.hand.find(id), {"fighter": f, "deck": c.deck})
	play.call("martellone")
	var h: Hammer = f.get_node("Hammer")
	for i in 40:
		h._slam()
	_check(f.weapon == "martellone" and f.has_node("Hammer"), "40 slams: a weapon never breaks")
	play.call("forbici")
	_check(f.weapon == "scissors" and f.backpack == ["martellone"] and f.card_level("forbici") == 2, "Forbici: back to the scissors, level 2")
	play.call("cambio_arma")
	_check(f.weapon == "martellone" and f.backpack == ["scissors"] and f.card_level("martellone") == 1, "Cambio arma: a weapon from her back, no level gained")
	play.call("forbici")
	_check(f.weapon == "scissors" and f.card_level("forbici") == 3, "Forbici again: level 3")
	c.deck.reward_pool = CardLibrary.ids()
	var offers := 0
	var weapons := 0
	for i in 400:
		c.deck._next_offer()
		for id in c.deck.offer:
			offers += 1
			weapons += 1 if id in CardLibrary.WEAPON_CARD_IDS else 0
	var share := float(weapons) / offers
	_check(share > 0.15 and share < 0.25, "about 20%% of offered cards are weapons (%.0f%%)" % (share * 100.0))

func _test_hammer_throw() -> void:
	print("Lancio del martello + Richiamo")
	var f := await _load_main()
	CardLibrary.apply("martellone", {"fighter": f})
	CardLibrary.apply("lancio_martello", {"fighter": f})
	var h: Hammer = f.get_node("Hammer")
	f.facing = Vector2.RIGHT
	var e := _enemy_at(f.global_position + Vector2(200, 0))
	await _press("fighter_ability_1")
	_check(h.state == Hammer.State.AWAY, "Triangle / K throws the hammer")
	await _frames(40)
	_check(e.hits == 1, "the thrown hammer hits the enemy on its path")
	var thrown: ThrownHammer = h.flying
	_check(thrown and thrown.lying and thrown.global_position.distance_to(f.global_position) > 300, "without Richiamo it lies where it stopped (%.0f px)" % (thrown.global_position.distance_to(f.global_position) if thrown else 0.0))
	await _press("fighter_attack_1")
	_check(h.state == Hammer.State.AWAY, "the attack button does nothing while it is away")
	f.teleport_to(thrown.global_position + Vector2(10, 0))
	await _frames(2)
	_check(h.state == Hammer.State.READY and not is_instance_valid(thrown), "walking over it picks it up")
	# Richiamo: it comes back on its own, hurting again on the way.
	f.teleport_to(e.global_position - Vector2(200, 0))
	await _frames(2)
	f.add_passive("richiamo")
	f.facing = Vector2.RIGHT
	await _press("fighter_ability_1")
	await _frames(60)
	_check(e.hits == 3, "with Richiamo it hits out and back (%d hits)" % e.hits)
	_check(h.state == Hammer.State.READY, "with Richiamo it is back in her hand")

func _test_terremoto() -> void:
	print("Terremoto")
	var f := await _load_main()
	CardLibrary.apply("martellone", {"fighter": f})
	CardLibrary.apply("terremoto", {"fighter": f})
	var h: Hammer = f.get_node("Hammer")
	_check(h.quake, "Terremoto upgrades the hammer")
	f.facing = Vector2.UP
	var mob := FloorView.make_mob("goblin_judges")
	mob.position = f.global_position + Vector2(0, -150)
	_main.add_child(mob)
	await _frames(1)
	var d0 := mob.global_position.distance_to(f.global_position)
	h.swing()
	await _frames(36)
	_check(_main.get_children().any(func(n): return n is QuakeRing), "the slam makes a quake ring")
	_check(mob.health == mob.max_health - QuakeRing.PLACEHOLDER_DAMAGE, "the ring hurts an enemy the slam missed (%d/%d)" % [mob.health, mob.max_health])
	_check(mob.global_position.distance_to(f.global_position) > d0 + 30, "and knocks it back (%.0f -> %.0f px)" % [d0, mob.global_position.distance_to(f.global_position)])

## B2: every mob attack has a damage category (BALANCE §1).
func _test_damage_categories() -> void:
	print("B2: every mob attack has a damage category")
	var attacks := [
		["Goblin Judges: OBJECTION! shot", GoblinJudges.PLACEHOLDER_SHOT_DAMAGE],
		["Floating Gavel: slam", FloatingGavel.PLACEHOLDER_SLAM_DAMAGE],
		["Paper Hole: middle", PaperHole.PLACEHOLDER_CORE_DAMAGE],
		["Appeal Ghost: legal paper", AppealGhost.PLACEHOLDER_PAPER_DAMAGE],
		["Pencil Knight: charge", PencilKnight.PLACEHOLDER_CHARGE_DAMAGE],
		["Foot Monster: stomp", FootMonster.PLACEHOLDER_STOMP_DAMAGE],
		["Spinning Globe: continent chunk", SpinningGlobe.PLACEHOLDER_CHUNK_DAMAGE],
		["Tombstone: skeleton hand", Tombstone.PLACEHOLDER_HAND_DAMAGE],
		["Emperor Bust: mini-bust", MiniBust.PLACEHOLDER_DAMAGE],
		["Ember Imp: fireball", EmberImp.PLACEHOLDER_SHOT_DAMAGE],
		["Frost Imp: ice shard", FrostImp.PLACEHOLDER_SHOT_DAMAGE],
		["Book Golem: fireball", BookGolem.PLACEHOLDER_FIREBALL_DAMAGE],
		["Book Golem: lightning rune", LightningRune.PLACEHOLDER_DAMAGE],
		["Book Golem: page storm", PageStorm.PLACEHOLDER_DAMAGE],
		["Book Golem clone: fireball", GolemClone.PLACEHOLDER_FIREBALL_DAMAGE],
		["Macchinina: run over", Mob.act2_damage(WindUpCar.PLACEHOLDER_ZOOM_DAMAGE)],
		["Torre: topple", Mob.act2_damage(BlockTower.PLACEHOLDER_TOPPLE_DAMAGE)],
		["Peluche: squeeze", Mob.act2_damage(TornTeddy.PLACEHOLDER_SQUEEZE_DAMAGE)],
		["Paperella: water jet", Mob.act2_damage(RubberDuck.PLACEHOLDER_JET_DAMAGE)],
		["Plastilina: bump", Mob.act2_damage(PlayDough.PLACEHOLDER_BUMP_DAMAGE)],
	]
	for a in attacks:
		_check(Damage.category(a[1]) != "", "%s = %s (%d)" % [a[0], Damage.category(a[1]), a[1]])
	_check(Damage.category(Damage.HEAVY + 3) == "Heavy" and Damage.category(0) == "", "5 and up is Heavy, 0 is no category")

## B3: every lasting buff has a limit (BALANCE §2).
func _test_limited_buffs() -> void:
	print("B3: limited buffs")
	var f := await _load_main()
	var game = root.get_node("Game")
	f.max_health = 100
	f.heal_full()
	# Shield: 10 hits softened by 1, then it breaks.
	var broke := [0]
	f.shield_broken.connect(func(): broke[0] += 1)
	CardLibrary.apply("shield", {"fighter": f})
	for i in Fighter.PLACEHOLDER_SHIELD_POOL:
		f.take_damage(3)
	_check(f.health == 100 - 2 * Fighter.PLACEHOLDER_SHIELD_POOL, "Shield: each of 10 hits of 3 does 2")
	_check(f.shield == 0 and broke[0] == 1, "the shield breaks after 10 hits")
	f.take_damage(3)
	_check(f.health == 100 - 2 * Fighter.PLACEHOLDER_SHIELD_POOL - 3, "a broken shield blocks nothing")
	f.heal_full()
	# Rage, way 1: ends after 5 s without fighting.
	var dmg := f.attack_damage
	CardLibrary.apply("rage", {"fighter": f})
	_check(f.attack_damage == dmg + 1, "Rage: +1 damage")
	await _frames(int(Fighter.PLACEHOLDER_RAGE_IDLE_END * 60) - 10)
	_check(f.attack_damage == dmg + 1, "still raging just before 5 s idle")
	await _frames(15)
	_check(f.attack_damage == dmg and f.rage_bonus == 0, "Rage ends after 5 s without fighting")
	# Rage, way 2: fighting all the time, it still ends after 20 s.
	CardLibrary.apply("rage", {"fighter": f})
	var t := 0
	while t < int(Fighter.PLACEHOLDER_RAGE_TIME * 60) - 60:
		f.fought()
		await _frames(60)
		t += 60
	_check(f.attack_damage == dmg + 1, "fighting keeps Rage going (%.0f s)" % (t / 60.0))
	f.fought()
	await _frames(80)
	_check(f.attack_damage == dmg, "Rage ends after 20 s in total, even while fighting")
	f.take_damage(1)
	f.heal_full()
	# Abilities and passives with a use count, Fast Boost with a duration.
	CardLibrary.apply("palla_ombra", {"fighter": f})
	await _frames(2)
	var po: PallaOmbra = f.get_node("PallaOmbra")
	for i in CardLibrary.PLACEHOLDER_PALLA_OMBRA_USES:
		po.cooldown_left = 0.0
		po.shoot()
	await _frames(2)
	_check(not "palla_ombra" in f.abilities and not "palla_ombra" in f.ability_buttons, "Palla ombra is gone after 5 shots")
	CardLibrary.apply("rotolata", {"fighter": f})
	await _frames(2)
	var ro: Rotolata = f.get_node("Rotolata")
	for i in CardLibrary.PLACEHOLDER_ROTOLATA_USES:
		game.reset()
		ro.cooldown_left = 0.0
		ro.do_roll(Vector2.RIGHT if i % 2 == 0 else Vector2.LEFT)
		await _frames(30)
	_check(not "rotolata" in f.abilities, "Rotolata is gone after 10 rolls")
	CardLibrary.apply("richiamo", {"fighter": f})
	for i in CardLibrary.PLACEHOLDER_HAMMER_UPGRADE_HITS:
		f.use_ability("richiamo")
	_check(not "richiamo" in f.passives, "Richiamo is gone after 20 hits, its slot is free")
	var speed := f.move_speed
	CardLibrary.apply("fast_boost", {"fighter": f})
	_check(f.move_speed == speed + CardLibrary.PLACEHOLDER_BOOTS_SPEED, "Fast Boost: faster")
	f.get_node("Effect_fast_boost").time_left = 0.01   # skip its 30 s
	await _frames(2)
	_check(f.move_speed == speed and not f.equipment.has("boots"), "Fast Boost ends: boots off, speed back")
	game.reset()

## B1: roll, hammer slam, hammer throw and paper ball each cost 1 mana; with 0 mana they don't happen.
func _test_action_mana() -> void:
	print("B1: swings and dodges cost mana")
	var f := await _load_main()
	var game = root.get_node("Game")
	CardLibrary.apply("martellone", {"fighter": f})
	CardLibrary.apply("lancio_martello", {"fighter": f})
	CardLibrary.apply("palline_carta", {"fighter": f})
	await _frames(2)
	var h: Hammer = f.get_node("Hammer")
	var gun: PaperBallGun = f.get_node("PaperBallGun")
	game.reset()
	_check(f.roll(Vector2.RIGHT) and game.mana == Game.MAX_MANA - 1, "a roll costs 1 mana")
	await _frames(60)
	f.equip_weapon("martellone")
	game.reset()
	_check(h.swing() and game.mana == Game.MAX_MANA - Fighter.PLACEHOLDER_HEAVY_MANA, "a hammer slam costs 1.5 mana")
	await _frames(60)
	f.equip_weapon("palline")
	game.reset()
	gun.charging = true
	_check(gun.release() != null and game.mana == Game.MAX_MANA - 0.5, "a paper ball costs half a mana")
	await _frames(30)
	game.reset()
	f.equip_weapon("martellone")
	_check(h.throw() and game.mana == Game.MAX_MANA - Fighter.PLACEHOLDER_HEAVY_MANA, "a hammer throw costs 1.5 mana")
	h.catch()
	await _frames(30)
	game.add_mana(-Game.MAX_MANA)
	_check(not f.roll(Vector2.RIGHT), "no mana: no roll")
	_check(not h.swing(), "no mana: no hammer slam")
	_check(not h.throw(), "no mana: no hammer throw")
	gun.charging = true
	_check(gun.release() == null, "no mana: no paper ball")
	game.reset()

func _test_paper_balls() -> void:
	print("Palline di carta")
	var f := await _load_main()
	CardLibrary.apply("palline_carta", {"fighter": f})
	var gun: PaperBallGun = f.get_node("PaperBallGun")
	f.facing = Vector2.RIGHT
	var e := _enemy_at(f.global_position + Vector2(320, 0))
	var balls := []
	gun.shot.connect(func(b): balls.append(b))
	await _press("fighter_attack_1")
	_check(balls.size() == 1 and is_equal_approx(balls[0].distance, PaperBallGun.PLACEHOLDER_MIN_DISTANCE), "a tap shoots a short ball (%.0f px)" % (balls[0].distance if balls else 0.0))
	await _frames(40)
	_check(e.hits == 0, "the short ball does not reach 320 px")
	Input.action_press("fighter_attack_1")
	await _frames(70)
	_check(gun.charging and gun.charge == 1.0 and balls.size() == 1, "holding charges, nothing shot yet")
	Input.action_release("fighter_attack_1")
	await _frames(1)
	_check(balls.size() == 2 and is_equal_approx(balls[1].distance, PaperBallGun.PLACEHOLDER_MAX_DISTANCE), "release shoots a full-charge ball (%.0f px)" % (balls[1].distance if balls.size() > 1 else 0.0))
	var y0: float = balls[1].global_position.y
	await _frames(40)
	_check(e.hits == 1 and e.damage_taken == f.attack_damage * PaperBallGun.PLACEHOLDER_MAX_DAMAGE, "it flies straight and hits for %.1f" % e.damage_taken)
	_check(not is_instance_valid(balls[1]), "the ball stops at the first enemy")
	_check(is_equal_approx(y0, f.global_position.y - Fighter.HERO_PIVOT * 0.5), "no arc: shot level from her hand")

func _test_hammer_wall() -> void:
	print("thrown hammer stops at walls")
	var d := await _load_level()
	_clear_all_rooms(d)
	var f := d.fighter
	d.go_to_floor(2, Vector2i(11, 4))     # Museum Hall, left of the column at tile (13, 4)
	await _frames(2)
	CardLibrary.apply("martellone", {"fighter": f})
	CardLibrary.apply("lancio_martello", {"fighter": f})
	var h: Hammer = f.get_node("Hammer")
	f.facing = Vector2.RIGHT
	h.throw()
	await _frames(30)
	_check(h.flying and h.flying.lying and h.flying.global_position.x < 13 * LevelData.TILE, "the column stops the hammer (x %.0f, column at %d)" % [h.flying.global_position.x if h.flying else -1.0, 13 * LevelData.TILE])
	d.go_to_floor(1, Vector2i(5, 5))
	await _frames(3)
	_check(h.state == Hammer.State.READY, "changing floor brings a lying hammer back to her hand")

func _test_card_art() -> void:
	print("card art")
	for id in CardLibrary.ids():
		var tex = load("res://assets/cards/%s.png" % id)
		_check(tex is Texture2D, "card art loads: " + id)

## S2: every fighter and card action makes its sound (checked through Sfx.played; sound stays muted).
func _test_fighter_card_sounds() -> void:
	print("fighter + card sounds")
	var sfx = root.get_node("Sfx")
	var c := await _cards(["panino", "rage", "shield"])
	var f: Fighter = c.f
	var ui = c.ui
	var deck = c.deck
	var heard := func(sound: String, what: String) -> void:
		_check(sound in sfx.played, "%s -> %s" % [what, sound])
		sfx.played.clear()
	sfx.played.clear()
	f.facing = Vector2.RIGHT
	f.attack()
	heard.call("snip", "snip")
	_enemy_at(f.global_position + Vector2(40, 0))
	await _frames(80)   # combo window + cooldown run out
	sfx.played.clear()
	for i in 3:
		f.attack()
		await _frames(14)
	_check("tear" in sfx.played, "snip that hits -> tear")
	heard.call("swish", "spin cut")
	await _frames(60)
	f.dash(Vector2.UP)
	heard.call("whoosh", "dash")
	await _frames(30)
	f.take_damage(1)
	heard.call("hit", "fighter hit")
	f.block_hits = 1
	f.take_damage(1)
	heard.call("ding", "Obiezione blocks a hit")
	ui.try_play(deck.hand.find("panino"), {})
	_check("flip" in sfx.played, "card played -> flip")
	heard.call("eat", "Panino played")
	f.take_element_hit(1, "ice")
	heard.call("ding", "ice hit freezes a card")
	c.game.mana = 0
	ui.try_play(0, {})
	heard.call("buzz", "card refused (no mana)")
	c.game.reset()
	ui.buy_draw()
	heard.call("flip", "card bought")
	f.take_element_hit(1, "fire")
	heard.call("crumple", "fire hit")
	deck.tick(6.0)
	heard.call("crumple", "card burned away")
	CardLibrary.apply("rotolata", {"fighter": f})
	await _frames(2)
	f.roll(Vector2.RIGHT)
	heard.call("whoosh", "roll")
	await _frames(60)
	# Hammer: slam, throw, landing, catch
	CardLibrary.apply("martellone", {"fighter": f})
	CardLibrary.apply("lancio_martello", {"fighter": f})
	var h: Hammer = f.get_node("Hammer")
	h.swing()
	await _frames(40)
	heard.call("thud", "hammer slam")
	await _frames(26)
	h.throw()
	heard.call("swish", "hammer thrown")
	await _frames(90)
	heard.call("thud", "thrown hammer lands")
	h.catch()
	heard.call("pop", "hammer back in hand")
	# Paper balls
	CardLibrary.apply("palline_carta", {"fighter": f})
	var gun: PaperBallGun = f.get_node("PaperBallGun")
	gun.charging = true
	gun.release()
	heard.call("pop", "paper ball shot")
	f.take_damage(1000)
	heard.call("tear", "fighter dies")
	_check(sfx.is_muted(), "still muted after all of it")
	var missing := []
	for lib in [CardLibrary.CARDS, CardLibrary.NEW_CARDS, CardLibrary.LAW_CARDS, CardLibrary.HAMMER_CARDS]:
		for id in lib:
			if not sfx.CARD_SOUNDS.has(id) or not sfx.sounds.has(sfx.CARD_SOUNDS[id][0]):
				missing.append(id)
	_check(missing.is_empty(), "every card has its own sound %s" % [missing])

## S3: every mob attack, mob hit / death, bubbles, doors and stairs make their sound.
func _test_mob_room_sounds() -> void:
	print("mob + room sounds")
	var sfx = root.get_node("Sfx")
	for key in sfx.MOB_SOUNDS:
		var id: String = key.split(":")[0]
		var duel := await _mob_duel(id, 3)
		duel[0].fighter.damage_reduction = 99
		sfx.played.clear()
		await _frames(250)   # one 4 s loop
		var want: String = sfx.MOB_SOUNDS[key][0]
		_check(want in sfx.played, "%s -> %s" % [key, want])
	var duel := await _mob_duel("goblin_judges", 5)
	var d: Dungeon = duel[0]
	var mob: Mob = duel[1]
	sfx.played.clear()
	await _frames(84)
	_check("blip" in sfx.played, "speech bubble -> blip")
	sfx.played.clear()
	mob.take_damage(1)
	_check("hit" in sfx.played, "mob hurt -> hit")
	mob.take_damage(1000)
	_check("crumple" in sfx.played, "mob dies -> crumple")
	var bust := await _mob_duel("emperor_bust", 3)
	await _frames(120)
	var minis: Array = bust[1].alive_minis()
	sfx.played.clear()
	if minis.size() > 0:
		minis[0].take_damage(1)
	_check(minis.size() > 0 and "pop" in sfx.played, "mini-bust smashed -> pop")
	d = bust[0]
	sfx.played.clear()
	d.room_locked.emit("x")
	_check("thud" in sfx.played, "room locks -> thud")
	sfx.played.clear()
	d.room_cleared.emit("x")
	_check("chime" in sfx.played, "room cleared -> chime")
	sfx.played.clear()
	d.go_to_floor(0, LevelData.FLOORS[0].start)
	await _frames(2)
	var stair: Dictionary = LevelData.FLOORS[0].stairs[0]
	d.view.stairs_entered.emit(stair)
	_check("flip" in sfx.played, "stairs -> flip (page turn)")
	_check(sfx.is_muted(), "still muted")

func _test_burning_cards() -> void:
	print("fire hit: the hand burns")
	var c := await _cards(["panino", "rage", "shield"])
	var f: Fighter = c.f
	var deck = c.deck
	var lost := []
	deck.card_burned.connect(func(id): lost.append(id))
	f.take_element_hit(1, "fire")
	_check(f.health == f.max_health - 1, "a fire hit still deals its damage")
	_check(deck.burn_left(0) > 4.9 and deck.burn_left(2) > 4.9, "every card in hand starts burning (5 s)")
	deck.tick(2.0)
	f.take_element_hit(1, "fire")
	_check(absf(deck.burn_left(0) - 3.0) < 0.01, "a second fire hit does not refresh the timer")
	var r = deck.play(deck.hand.find("rage"), {"fighter": f})
	_check(r == 0 and "rage" in deck.played, "a burning card can still be played in time")
	_check(deck.hand.size() == 2, "playing draws nothing")
	_check(deck.buy_draw() == 0 and deck.hand.size() == 3 and deck.burn_left(2) == 0.0, "a card drawn after is not burning")
	deck.tick(3.1)
	_check(deck.hand == ["rage"] and lost.size() == 2 and "panino" in lost and "shield" in deck.burned and deck.burned.size() == 2, "time up: the burning cards are lost, the new one stays")
	_check(not "panino" in deck.draw_pile and not "panino" in deck.played, "burned cards are gone for good")
	# Obiezione blocks the hit: nothing burns.
	c = await _cards(["panino", "rage"])
	f = c.f
	f.block_hits = 1
	f.take_element_hit(1, "fire")
	_check(c.deck.burn_left(0) == 0.0 and f.health == f.max_health, "a blocked fire hit burns nothing")
	# Real time through the hand UI.
	f.take_element_hit(1, "fire")
	await _frames(int(c.deck.PLACEHOLDER_BURN_TIME * 60) + 20)
	_check(c.deck.hand.is_empty(), "left alone, the hand burns away in real time")

func _test_frozen_cards() -> void:
	print("ice hit: a card freezes")
	var c := await _cards(["panino", "rage", "shield"])
	var f: Fighter = c.f
	var deck = c.deck
	f.take_element_hit(1, "ice")
	var frozen := func(): return range(deck.hand.size()).filter(func(i): return deck.is_frozen(i))
	_check(frozen.call().size() == 1 and f.health == f.max_health - 1, "one card frozen, damage dealt")
	var i0: int = frozen.call()[0]
	var r = deck.play(i0, {"fighter": f})
	_check(r == 3 and deck.hand.size() == 3 and c.game.mana == c.game.MAX_MANA, "a frozen card can't be played, no mana spent")
	c.ui.activate(i0)
	_check(deck.hand.size() == 3, "clicking it in the hand is refused too")
	deck.tick(3.0)
	f.take_element_hit(1, "ice")
	var now: Array = frozen.call()
	_check(now.size() == 2 and i0 in now, "a second hit freezes another card")
	var i1: int = now[0] if now[1] == i0 else now[1]
	_check(absf(deck.frozen_left(i1) - 8.0) < 0.01 and absf(deck.frozen_left(i0) - 5.0) < 0.01, "each card has its own timer")
	f.take_element_hit(1, "ice")
	f.take_element_hit(1, "ice")
	_check(frozen.call().size() == 3, "all frozen: an extra hit changes nothing")
	deck.tick(5.1)
	_check(not deck.is_frozen(i0) and deck.is_frozen(i1), "the first card thaws first")
	var id0: String = deck.hand[i0]
	r = deck.play(i0, {"fighter": f})
	_check(r == 0 and id0 in deck.played, "a thawed card plays normally")

func _test_element_mobs() -> void:
	print("placeholder fire and ice mobs")
	var c := await _cards(["panino", "rage", "shield"])
	var f: Fighter = c.f
	var fire := await _mob_in_arena("ember_imp", f.global_position + Vector2(240, 0), f)
	_check(fire is EmberImp and fire.is_in_group("enemies"), "the fire mob spawns as an enemy")
	await _frames(240)
	_check(c.deck.burn_left(0) > 0.0 and f.health < f.max_health, "its fireball hits: the hand burns")
	fire.queue_free()
	c = await _cards(["panino", "rage", "shield"])
	f = c.f
	var ice := await _mob_in_arena("frost_imp", f.global_position + Vector2(240, 0), f)
	await _frames(240)
	var n := 0
	for i in c.deck.hand.size():
		if c.deck.is_frozen(i):
			n += 1
	_check(ice is FrostImp and n == 1, "its ice shard hits: one card frozen")
	ice.take_damage(99)
	await _frames(2)
	_check(not is_instance_valid(ice), "it can be killed")
	# F7 debug spawn works in the dungeon level.
	var spawned: Mob = _main.spawn_debug_mob("ember_imp")
	_check(spawned.active and spawned.target == f, "debug spawn: active at once, targets the fighter")

func _test_boss_core() -> void:
	print("Book Golem: spawn, passives, movement, spell order, death")
	var c := await _cards(["panino", "rage", "shield"])
	var f: Fighter = c.f
	f.damage_reduction = 99
	var g: BookGolem = await _mob_in_arena("book_golem", f.global_position + Vector2(600, 0), f)
	_check(g.is_boss and g.is_in_group("enemies") and g.health == BookGolem.PLACEHOLDER_HEALTH, "the golem spawns as a boss enemy")
	_check(g.body_radius > 50.0 and Mob.shot_hits(g, g.global_position + Vector2(40, -110)), "a paper ball hits the golem anywhere on his drawing (radius %.0f)" % g.body_radius)
	_check(g.bar != null and g.bar.boss == g, "boss health bar on screen")
	_check(g._sets.idle.frames.size() == 18 and g._sets.cast.frames.size() == 13 and g._sets.teleport.frames.size() == 12, "idle / cast / teleport art loaded")
	g.take_damage(2)
	_check(is_equal_approx(g.hp, BookGolem.PLACEHOLDER_HEALTH - 1.0), "physical damage halved (2 -> 1)")
	g.take_fire_damage(2)
	_check(is_equal_approx(g.hp, BookGolem.PLACEHOLDER_HEALTH - 5.0), "fire damage doubled (2 -> 4)")
	g.freeze(5.0)
	g.strike(5.0)
	_check(g.frozen_left == 0.0 and g.strike_left == 0.0, "Ordine / Campanella / Sciopero don't stop him")
	g.hp = 3.0
	g.health = 3
	_check(CardLibrary.enemy_at(f, g.global_position, "sentenza") == null, "Sentenza can't target him even at low health")
	g.hp = BookGolem.PLACEHOLDER_HEALTH
	g.health = BookGolem.PLACEHOLDER_HEALTH
	var d0 := g.global_position.distance_to(f.global_position)
	var y0 := g.global_position.y
	await _frames(100)                    # before his first spell (he stands still while casting)
	var d1 := g.global_position.distance_to(f.global_position)
	_check(d1 < d0 - 100.0, "hovers toward the fighter (%d -> %d px)" % [d0, d1])
	_check(absf(g.global_position.y - y0) > 20.0, "drifts sideways around the fighter (%d px)" % absf(g.global_position.y - y0))
	var frames := 0
	while g.spells_cast.size() < 5 and frames < 1500:
		await physics_frame
		frames += 1
	_check(g.spells_cast == ["fireball", "clones", "page_storm", "teleport", "runes"], "casts Fireball, Clones, Page Storm, Teleport, Lightning Runes in turn (%s)" % [g.spells_cast])
	var gone := []
	g.defeated.connect(func(m): gone.append(m))
	var his_clones := g.living_clones()
	g.take_fire_damage(99)
	_check(not his_clones.is_empty() and his_clones.all(func(c): return c.popped), "his clones pop when he dies")
	_check(gone == [g] and not g.is_in_group("enemies"), "dies: defeated at once, no longer a target")
	await _frames(int(BookGolem.DEATH_TIME * 60) + 4)
	_check(not is_instance_valid(g), "collapses into pages and is gone")

func _test_boss_spells() -> void:
	print("Book Golem spells: fireball (and sending it back), Page Storm, Lightning Runes")
	var c := await _cards(["panino", "rage", "shield"])
	var f: Fighter = c.f
	var g: BookGolem = await _mob_in_arena("book_golem", f.global_position + Vector2(400, 0), f)
	g.active = false                      # holds him still (no spell of his own: the test casts them)
	var balls := g.cast_fireballs(3)
	_check(balls.size() == 3 and balls.all(func(b): return b is GolemFireball and b.is_in_group("enemies")), "a fan of 3 fireballs")
	await _frames(150)
	_check(f.health < f.max_health and c.deck.burn_left(0) > 0.0, "a fireball hits: fire, the hand burns")
	f.heal_full()
	var ball: GolemFireball = g.cast_fireballs(1)[0]
	f.facing = Vector2.RIGHT
	var frames := 0
	while is_instance_valid(ball) and ball.global_position.distance_to(f.global_position) > Fighter.PLACEHOLDER_SNIP_RANGE - 8.0 and frames < 300:
		await physics_frame
		frames += 1
	var hp0 := g.hp
	f.attack()
	_check(is_instance_valid(ball) and ball.reflected, "a snip sends the fireball back")
	await _frames(90)
	_check(is_equal_approx(g.hp, hp0 - GolemFireball.PLACEHOLDER_RETURN_DAMAGE * BookGolem.PLACEHOLDER_FIRE_TAKEN), "it hits him as fire damage, doubled (%.1f -> %.1f)" % [hp0, g.hp])
	_check(f.health == f.max_health, "the sent-back fireball doesn't hurt the fighter")
	# Page Storm: the ring hurts once going out and once coming back (boomerang); a dash through it is safe.
	f.heal_full()
	var storm := PageStorm.new()
	storm.target = f
	storm.position = f.global_position + Vector2(150, 0)
	var back := []
	storm.finished.connect(func(): back.append(true))
	_main.add_child(storm)
	await _frames(60)
	_check(f.max_health - f.health == PageStorm.PLACEHOLDER_DAMAGE and not storm.returning, "Page Storm hurts once on the way out (%d)" % (f.max_health - f.health))
	await _frames(60)
	_check(storm.returning, "the ring turns around at its widest")
	await _frames(70)
	_check(f.max_health - f.health == PageStorm.PLACEHOLDER_DAMAGE * 2, "and once more on the way back (%d)" % (f.max_health - f.health))
	_check(back == [true] and not is_instance_valid(storm), "it comes all the way back and is gone")
	f.heal_full()
	storm = PageStorm.new()
	storm.target = f
	storm.position = f.global_position + Vector2(150, 0)
	_main.add_child(storm)
	await _frames(21)
	f.dash(Vector2.RIGHT)
	await _frames(40)
	_check(f.health == f.max_health and storm.hits == 0, "dashing through the Page Storm is safe")
	await _frames(140)
	# Lightning Runes: strike after the warning, only inside the circle.
	var on := LightningRune.new()
	on.target = f
	on.position = f.global_position
	_main.add_child(on)
	var off := LightningRune.new()
	off.target = f
	off.position = f.global_position + Vector2(0, 200)
	_main.add_child(off)
	await _frames(int(LightningRune.PLACEHOLDER_WARN_TIME * 60) - 10)
	_check(f.health == f.max_health, "no damage while the rune is only a warning")
	await _frames(14)
	_check(on.hit and not off.hit and f.max_health - f.health == LightningRune.PLACEHOLDER_DAMAGE, "lightning strikes the rune under the fighter only")
	# Page Storm cast by the golem: his body comes apart, flies out and back as the ring, then he rebuilds.
	f.damage_reduction = 99
	g.active = true
	g.state = "hover"
	g.spell_index = BookGolem.SPELLS.find("page_storm")
	g.state_t = g.spell_gap
	await _frames(2)
	_check(g.state == "storm_out" and not g.can_be_hit(), "Page Storm: he comes apart, can't be hit")
	await _frames(int(BookGolem.PLACEHOLDER_TELEPORT_TIME * 60) + 2)
	_check(g.state == "storm" and not g.sprite.visible and is_instance_valid(g.storm) and g.storm.global_position == g.global_position, "his body is gone: it is the ring of pages around him")
	frames = 0
	while g.state != "hover" and frames < 400:
		await physics_frame
		frames += 1
	_check(g.state == "hover" and g.sprite.visible and g.can_be_hit() and g.storm == null, "the pages come back and he rebuilds (%d frames)" % frames)
	g.queue_free()

func _test_boss_room() -> void:
	print("Book Golem in the Great Auditorium")
	var aud: Dictionary = LevelData.FLOORS[0].rooms[0]
	_check(aud.mobs == [["book_golem", Vector2i(28, 12)]], "the auditorium holds the Book Golem")
	var d := await _load_level()
	var f := d.fighter
	f.damage_reduction = 99
	for fi in [1, 2]:
		for r in LevelData.FLOORS[fi].rooms:
			d.cleared[r.id] = true
	d.go_to_floor(0, LevelData.FLOORS[0].start)
	await _frames(2)
	var golem: Array = d.view.living_mobs("auditorium")
	_check(golem.size() == 1 and golem[0] is BookGolem and not golem[0].active, "he waits in the auditorium")
	await _walk(d, _room_target(d.view, aud), {})
	_check(d.view.is_locked("auditorium") and golem[0].active, "walking in locks the doors and wakes him")
	golem[0].take_fire_damage(99)
	await _frames(int(BookGolem.DEATH_TIME * 60) + 4)
	_check(not d.view.is_locked("auditorium") and d.cleared.has("auditorium"), "beating him opens the auditorium")

# ---------- A1: front door, outside the university ----------

## Steps physics frames until `cond` is true. Returns the frames it took (cap + 1 = never).
func _frames_until(cond: Callable, cap := MAX_FRAMES) -> int:
	for i in cap:
		if cond.call():
			return i
		await physics_frame
	return cap + 1

func _test_act_break() -> void:
	print("act break: Mom's last line -> black, typed text, ATTO II -> level 2 (Act II shell)")
	var sfx = root.get_node("Sfx")
	var game = root.get_node("Game")
	var net = root.get_node("Net")
	var loop: AudioStreamWAV = sfx.loops.get("playground")
	_check(loop != null and loop.loop_mode == AudioStreamWAV.LOOP_FORWARD and loop.get_length() >= 2.0, "'playground' sound made in code, loops")
	_check(not sfx.sounds.has("playground") and sfx.loop_name == "", "it is a background loop, silent until asked for")
	var d := await _load_level()
	current_scene = _main                      # so the scene change at the end works like in the real game
	_check(game.act == 1 and _main.progress().act == 1, "level 1 is act 1 (saved in progress)")
	d.go_to_floor(3, d.arrival_tile(3))
	await _frames(2)
	var m = d.view.npcs.filter(func(n): return n is ProudMom)[0]
	var f := d.fighter
	f.attack_damage += 2
	_main.deck.add_card("martellone")
	var cards: Array = _main.deck.owned()
	cards.sort()
	var damage := f.attack_damage
	f.teleport_to(m.global_position + Vector2(-60, -14))
	await _frames(1)
	for i in 3:
		await _press("fighter_interact")
	_check(m.bubble.text == ProudMom.LINES[2] and not _main.has_node("ActBreak"), "her 3rd line: no break yet")
	await _press("fighter_interact")
	var b = _main.get_node_or_null("ActBreak")
	_check(b != null and b.phase == ActBreak.Phase.FADE, "interact after the 3rd line -> the act break starts")
	if b == null:
		return
	_check(b.layer > _main.get_node("Cards").layer, "drawn over the game and the cards")
	var dark0: float = b.darkness()
	var at := f.global_position
	Input.action_press("fighter_right")
	await _frames(30)
	Input.action_release("fighter_right")
	_check(f.global_position == at, "inputs blocked: the fighter does not move")
	_check(b.darkness() > dark0 and b.darkness() < 1.0 and b.shown_text() == "", "fading to black, no text yet")
	_main.start_act_break()
	_check(_main.get_children().filter(func(n): return n is ActBreak).size() == 1, "only one break at a time")
	var n := await _frames_until(func(): return b.phase == ActBreak.Phase.TYPE)
	_check(n <= 40 and b.darkness() == 1.0, "black after 1 s")
	await _frames(30)
	var part: String = b.shown_text()
	_check(part.length() > 3 and part.length() < ActBreak.TEXT.length() and ActBreak.TEXT.begins_with(part), "the text types in letter by letter ('%s')" % part)
	_check(sfx.loop_name == "", "no kids yet while it types")
	n = await _frames_until(func(): return b.phase == ActBreak.Phase.HOLD)
	_check(n <= 120 and b.shown_text() == "Lascia che ti racconti...", "full text: 'Lascia che ti racconti...'")
	await _frames(int(ActBreak.PLACEHOLDER_HOLD_TIME * 60) - 10)
	_check(b.phase == ActBreak.Phase.HOLD and sfx.loop_name == "playground" and sfx._loop_player.playing, "it holds 2.5 s; kids playing far away fades in")
	_check(sfx.is_muted() and is_equal_approx(sfx.volume(), 0.3) and sfx._loop_player.bus == "Master" and AudioServer.bus_count == 1,
		"the playground sound is muted like every sound (Master bus, still muted at 30%)")
	n = await _frames_until(func(): return b.phase == ActBreak.Phase.TITLE)
	_check(n <= 80 and b.title_showing() and b.shown_text() == "" and ActBreak.TITLE == "ATTO II" and ActBreak.SUBTITLE == "L'Asilo",
		"text fades, then 'ATTO II' + 'L'Asilo'")
	_check(game.act == 1 and is_instance_valid(d), "still Act I under the title")
	n = await _frames_until(func(): return current_scene != null and current_scene.scene_file_path == "res://scenes/level_2.tscn", 200)
	_check(n >= 100 and n <= 140, "level 2 loads after the title's 2 s (%d frames)" % n)
	_main = current_scene
	if _main == null or _main.scene_file_path != "res://scenes/level_2.tscn":
		return
	await _frames(3)
	var d2: Dictionary = _main.debug_state()
	var dungeon2 = _main.get_node("Dungeon")
	_check(game.act == 2 and dungeon2.act == 2 and _main.progress().act == 2, "act 2")
	_check(dungeon2.floors == Level2Data.FLOORS and dungeon2.floor_index == 0 and _main.get_node("HUD/Floor").text == "Dentro", "the kindergarten's indoor floor")
	_check(dungeon2.room_at(_main.fighter.global_position) == "ingresso" and d2.mobs == 25, "she stands in the Ingresso; the 5 rooms' mobs wait (%d)" % d2.mobs)
	var cards2: Array = _main.deck.owned()
	cards2.sort()
	_check(cards2 == cards.filter(func(i): return i not in CardLibrary.HAMMER_ONLY_CARDS) and cards2.size() == 11 and _main.fighter.attack_damage == damage,
		"no Act I card owned: no pick, her generic cards but the hammer (11) and stats came along")
	_check(not _main.has_node("ActBreak"), "the break is over")
	_main.close_scissors_popup()                 # Act II opens with the scissors pop-up (tested in _test_act2_start)
	await _frames(2)
	at = _main.fighter.global_position
	Input.action_press("fighter_right")
	await _frames(26)
	Input.action_release("fighter_right")
	_check(_main.fighter.global_position.x > at.x + 20.0, "she can walk again")
	await _frames(80)
	_check(sfx.loop_name == "" and not sfx._loop_player.playing, "the playground sound fades out in the placeholder room")
	_check(net.scene_for_act(2) == "res://scenes/level_2.tscn" and net.scene_for_act(1) == "res://scenes/level_1.tscn", "an online rejoin picks the scene by act")
	await _load_level()
	_check(game.act == 1, "loading level 1 again is act 1")

func _test_forget_cards() -> void:
	print("forget your cards: Act I cards fade, the card player remembers one, gear stays behind")
	var game = root.get_node("Game")
	var act1: Array = CardLibrary.act1_ids()
	var starter: Array = CardLibrary.PLACEHOLDER_STARTING_DECK.duplicate()
	starter.sort()
	_check(act1.size() == 21 and "sentenza" in act1 and "vesuvio" in act1 and not CardLibrary.is_generic("sentenza"), "Act I cards = the 10 Law cards outside the starter deck + 11 History cards")
	_check(CardLibrary.is_generic("panino") and CardLibrary.is_generic("martellone") and CardLibrary.is_generic("stagista")
		and CardLibrary.is_generic("lancio_martello"), "starter, hammer and follower cards are generic")
	var deck_script = load("res://scripts/cards/deck.gd")       # loaded here, never named: see CLAUDE.md test rule
	var panel_script = load("res://scripts/story/forget_cards.gd")
	var deck = deck_script.new()
	deck.setup(CardLibrary.PLACEHOLDER_STARTING_DECK, 1, 5)
	for id in act1:
		deck.add_card(id)
		deck.add_card(id)
	deck.add_card("mudino")
	deck.played.append(deck.hand.pop_back())
	_check(deck.owned().size() == 55, "a full Act I deck: 12 starter + 20 Law + 22 History + 1 found generic card")
	_check(panel_script.options(deck) == act1, "the pick offers one of each Act I card owned")
	deck.forget(act1, "sentenza")
	var left: Array = deck.owned()
	left.sort()
	var want: Array = starter + ["mudino", "sentenza"]
	want.sort()
	_check(left == want, "33 cards -> 14: the 12 starter cards, the generic Mudino and one Sentenza")
	_check(deck.hand.size() == 4 and deck.played.is_empty() and deck.hand_state.size() == 4, "new hand of 4, nothing played")
	var plain = deck_script.new()
	plain.setup(CardLibrary.PLACEHOLDER_STARTING_DECK, 1, 5)
	_check(panel_script.options(plain).is_empty(), "no Act I card -> nothing to pick (the panel is skipped)")
	plain.forget(act1, "")
	_check(plain.owned().size() == 12, "the starter deck stays 12")
	# the whole flow in the game
	var d := await _load_level()
	current_scene = _main
	var f := d.fighter
	for id in ["cavillo", "cavillo", "sentenza", "obiezione"]:
		_main.deck.add_card(id)
	for id in ["martellone", "palla_ombra", "richiamo", "mudino"]:
		CardLibrary.apply(id, {"fighter": f})
	f.attack_damage += 2
	var damage := f.attack_damage
	game.spend_mana(9)
	_check(f.weapon == "martellone" and "palla_ombra" in f.ability_buttons and f.passives.size() == 1, "she has a weapon, an ability and a passive")
	_main.start_act_break()
	var n := await _frames_until(func(): return _main.has_node("ForgetCards"), 900)
	var p = _main.get_node_or_null("ForgetCards")
	_check(p != null and game.act == 1, "after the act title the forget panel opens (still Act I)")
	if p == null:
		return
	_check(p.layer > _main.get_node("ActBreak").layer and p.shown.size() == 16 and p.choices == ["cavillo", "obiezione", "sentenza"],
		"over the black screen: all 16 cards shown, 3 different Act I cards to pick from")
	var law_i: int = p.shown.find("cavillo")
	_check(p.phase == panel_script.Phase.INTRO and p.card_alpha(law_i) == 1.0, "first every card is shown")
	_check(not p.confirm(0), "no pick while the cards are still fading")
	n = await _frames_until(func(): return p.phase == panel_script.Phase.FADING)
	await _frames(12)
	var a: float = p.card_alpha(law_i)
	_check(a > 0.0 and a < 1.0 and p.card_alpha(p.shown.find("sentenza")) == 1.0 and p.card_alpha(p.shown.find("panino")) == 1.0,
		"the Act I cards fade one by one, generic cards stay")
	n = await _frames_until(func(): return p.phase == panel_script.Phase.PICK)
	_check(n <= 200 and p.card_alpha(law_i) == 0.0 and p.card_alpha(p.shown.find("panino")) == 1.0, "all 4 faded -> the pick")
	await _frames(120)
	_check(p.phase == panel_script.Phase.PICK and current_scene == _main, "no timer: it waits for the card player")
	await _press("cards_right")
	await _press("cards_right")
	_check(p.focus == 2, "left / right moves over the cards")
	_check(p.choice_at(p.choice_rect(1).get_center()) == 1 and p.choice_at(Vector2(5, 5)) == -1, "a click finds the card under it")
	var picks := []
	p.picked.connect(func(id): picks.append(id))
	await _press("cards_play")
	_check(picks == ["sentenza"], "play picks the card under the cursor, once")
	n = await _frames_until(func(): return current_scene != null and current_scene.scene_file_path == "res://scenes/level_2.tscn", 200)
	_main = current_scene
	if _main == null or _main.scene_file_path != "res://scenes/level_2.tscn":
		_check(false, "level 2 loads after the pick")
		return
	await _frames(3)
	left = _main.deck.owned()
	left.sort()
	want = starter.filter(func(i): return i not in CardLibrary.HAMMER_ONLY_CARDS) + ["sentenza"]
	want.sort()
	_check(game.act == 2 and left == want, "Act II deck = 11 starter (no hammer) + the remembered Sentenza (12)")
	_check(_main.deck.hand.size() == 4 and game.mana == game.MAX_MANA, "new hand of 4, mana full")
	var f2 = _main.fighter
	_check(f2.weapon == "pastellone" and f2.backpack.is_empty() and Array(f2.ability_buttons) == ["", "", "", ""] and f2.passives.is_empty()
		and not f2.has_node("Hammer"), "gear slots empty: weapon, ability and passive gone (in hand: Pastellone)")
	_check(_main.get_children().filter(func(c): return c is Mudino).is_empty() and f2.attack_damage == damage, "no pet; her stats stay")
	await _load_level()

# ---------- A5: kindergarten layout (Act II, level 2) ----------

func _load_level2() -> Dungeon:
	if _main:
		_main.queue_free()
		await process_frame
	root.get_node("Game").act = 2
	_main = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(_main)
	await _frames(2)
	return _main.get_node("Dungeon")

## A room's doorway tiles, grouped into its separate doorways.
func _doorways(v: FloorView, room_id: String) -> Array:
	var left := {}
	for t in v.doorway_tiles(room_id):
		left[t] = true
	var out := []
	while not left.is_empty():
		var group: Array[Vector2i] = []
		var todo: Array[Vector2i] = [left.keys()[0]]
		left.erase(todo[0])
		while not todo.is_empty():
			var t: Vector2i = todo.pop_back()
			group.append(t)
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if left.has(t + d):
					left.erase(t + d)
					todo.append(t + d)
		out.append(group)
	return out

func _test_level2_layout() -> void:
	print("level 2 layout (kindergarten)")
	var floors := Level2Data.FLOORS
	_check(floors.size() == 2 and floors[0].name == "Dentro" and floors[1].name == "Il Cortile", "2 floors: Dentro, Il Cortile")
	_check(floors[0].rooms.map(func(r): return r.id) == ["aula", "bagno", "mensa", "ingresso", "nanna", "sala_giochi"],
		"indoors: Aula dei Colori, Bagno, Mensa, Ingresso, Nanna, Sala Giochi")
	_check(floors[1].rooms.map(func(r): return r.id) == ["pista", "prato", "piazzetta", "sabbiera", "orto"],
		"playground: Pista, Prato, Sabbiera, Orto + the safe square")
	var free := []
	var patterns := {}
	for i in floors.size():
		var v := FloorView.new()
		v.build(floors[i])
		var entry: Vector2i = floors[0].start if i == 0 else floors[0].stairs[0].arrive
		var reach := _reachable(v, entry)
		free.append(v.walkable.size())
		_check(reach.size() == v.walkable.size(), "%s: every free tile reachable (%d/%d)" % [floors[i].name, reach.size(), v.walkable.size()])
		_check(floors[i].npcs.is_empty() and v.npcs.is_empty() and v.mobs_by_room.size() == (5 if i == 0 else 4),
			"%s: %s, NPC spots left empty" % [floors[i].name, "mobs in the 5 indoor rooms" if i == 0 else "mobs in the 4 playground areas"])
		for r in floors[i].rooms:
			var ok: bool = r.obstacles.size() > 0 and r.has("mobs") == (r.id in ["aula", "bagno", "mensa", "nanna", "sala_giochi", "pista", "prato", "sabbiera", "orto"]) and r.npcs.is_empty()
			for o in r.obstacles:
				for t in v._tiles(o[1]):
					ok = ok and v.room_of.get(t, "") == r.id
				ok = ok and (o[0] in KinderProps.KINDS or o[0] == "bench")
			for key in ["roads", "puddles", "sand"]:
				for rect in r.get(key, []):
					for t in v._tiles(rect):
						ok = ok and v.room_of.get(t, "") == r.id and (key == "sand" or v.walkable.has(t))   # sand toys sit on the sand
			_check(ok, "%s: props, roads, puddles and sand sit inside the room; roads and puddles are free" % r.name)
			var safe: bool = r.id == "ingresso" or r.id == "piazzetta"
			_check(r.has("loot") != safe and (safe or (v.piles[r.id].toys and v.room_of.get(r.loot, "") == r.id)),
				"%s: %s" % [r.name, "safe, no pile" if safe else "one toy pile"])
			patterns[str(r.obstacles.map(func(o): return [o[0], o[1].position - r.rect.position, o[1].size]))] = true
		for s in floors[i].stairs:
			var target := FloorView.new()
			target.build(floors[s.to])
			_check(target.walkable.has(s.arrive) and reach.has(s.rect.position), "%s: the door to %s is reachable and lands on a free tile" % [floors[i].name, floors[s.to].name])
			target.free()
		if i == 0:
			_check(v.is_road(Vector2i(44, 24)) and not v.is_road(Vector2i(47, 27)) and v.puddle_tiles.has(Vector2i(27, 6)) and v.puddle_tiles.has(Vector2i(50, 6)),
				"road-mat roads in the Sala Giochi, puddles in the Bagno, spills in the Mensa")
			_check(v.obstacle_bodies[Rect2i(5, 6, 3, 2)].collision_layer == Fighter.LAYER_LOW and v.obstacle_bodies[Rect2i(23, 22, 1, 2)].collision_layer == Fighter.LAYER_LOW
				and v.obstacle_bodies[Rect2i(6, 2, 1, 1)].collision_layer == Fighter.LAYER_WALLS | Fighter.LAYER_TALL, "low tables and cots: a roll goes under; easels are solid (and tall)")
			_check(v.get_children().any(func(c): return c is ColorRect and c.position == FloorView.px(Rect2i(21, 20, 18, 13)).position), "the nap room is dim")
		else:
			_check(v.is_road(Vector2i(5, 6)) and v.sand_tiles.size() == 24 * 11 and v.slides == {Vector2i(55, 8): Vector2i(62, 8)}
				and v.walkable.has(Vector2i(55, 8)) and v.walkable.has(Vector2i(62, 8)), "trike track roads, the sandbox, the slide")
		v.free()
	_check(patterns.size() == 11, "all 11 rooms have a different layout")
	_check(free[1] > free[0] * 1.5, "the playground is the biggest area (%d free tiles, indoors %d)" % [free[1], free[0]])

func _test_level2_walkthrough() -> void:
	print("level 2 walk-through (real movement, every doorway)")
	var d := await _load_level2()
	var floors := Level2Data.FLOORS
	var visited := {}
	_check(d.floor_index == 0 and d.room_at(d.fighter.global_position) == "ingresso", "starts in the Ingresso")
	_clear_all_rooms(d)                              # the walk is about the layout: every room already beaten
	await _frames(2)
	_check(d.view.barriers.is_empty() and d.view.doors[0].is_open and not d.view.doors[1].is_open,
		"all rooms beaten: nothing locked, the playground door is open, the front door is shut")
	var doorways := 0
	for step in [[0, "out"], [1, "in"]]:
		var fi: int = step[0]
		_check(d.floor_index == fi, "on %s" % floors[fi].name)
		if d.floor_index != fi:
			return
		var avoid: Array = d.view.slides.keys()
		for r in floors[fi].rooms:
			var groups := _doorways(d.view, r.id)
			for g in groups:
				if d.view.doors.any(func(door): return not door.is_open and door.rect.has_point(g[0])):
					continue                                 # the shut front door
				var others := avoid.duplicate()
				for other in groups:
					if other != g:
						others.append_array(other)
				var at_door := await _walk(d, g[0], visited, avoid)
				var seen := {}
				var inside := await _walk(d, _room_target(d.view, r), seen, others)
				visited.merge(seen)
				doorways += 1
				_check(at_door and inside and seen.has(r.id), "%s: walked in through the doorway at %s" % [r.name, g[0]])
		var stair: Dictionary = floors[fi].stairs[0]
		await _walk(d, stair.rect.get_center(), visited, avoid)
		_check(d.floor_index == stair.to and FloorView.tile_at(d.fighter.global_position) == stair.arrive,
			"%s: the door leads to %s" % [floors[fi].name, floors[stair.to].name])
	_check(visited.size() == 11 and doorways == 16, "visited all 11 rooms through all %d doorways (%d rooms)" % [doorways, visited.size()])
	_check(d.floor_index == 0 and d.room_at(d.fighter.global_position) == "sala_giochi", "back indoors, in the Sala Giochi")
	# the front door says no and shoves her back
	var front: FrontDoor = d.view.doors[1]
	d.fighter.teleport_to(FloorView.tile_center(Vector2i(10, 32)))
	Input.action_press("fighter_down")
	await _frames(26)
	Input.action_release("fighter_down")
	_check(not front.is_open and front.bubble.is_showing() and d.room_at(d.fighter.global_position) == "ingresso", "the front door stays shut")
	_check(front.bubble.text == "Sei ancora troppo piccola." and d.view.doors[0].line == FrontDoor.REFUSE_LINE,
		"it says 'Sei ancora troppo piccola.' (bubble: %s)" % front.bubble.text)

func _test_level2_ground() -> void:
	print("level 2 ground: sand, puddles, slide")
	var d := await _load_level2()
	_clear_all_rooms(d)                              # no mobs in the way
	await _frames(2)
	var f := d.fighter
	var events := {"slid": 0}
	d.slid.connect(func(): events.slid += 1)
	# puddle: she keeps sliding after she stops walking
	var dist := {}
	for spot in [["puddle", Vector2i(27, 6)], ["dry", Vector2i(30, 9)]]:
		f.teleport_to(FloorView.tile_center(spot[1]))
		Input.action_press("fighter_right")
		await _frames(8)
		Input.action_release("fighter_right")
		await _frames(1)
		var x0 := f.global_position.x
		await _frames(60)
		dist[spot[0]] = f.global_position.x - x0
	_check(dist.puddle > 20.0 and dist.puddle < 150.0 and f.velocity == Vector2.ZERO, "on a puddle she slides on after stopping (%.0f px), then stands" % dist.puddle)
	_check(absf(dist.dry) < 3.0 and not f.slippery, "on dry floor she stops almost at once (walk easing; %.1f px)" % dist.dry)
	# sand: slower walk, same dash
	d.go_to_floor(1, Vector2i(42, 3))
	await _frames(2)
	for spot in [["sand", Vector2i(12, 40)], ["grass", Vector2i(12, 33)]]:
		f.teleport_to(FloorView.tile_center(spot[1]))
		await _frames(2)
		var x0 := f.global_position.x
		Input.action_press("fighter_right")
		await _frames(30)
		Input.action_release("fighter_right")
		dist[spot[0]] = f.global_position.x - x0
		await _frames(2)
	_check(absf(dist.sand / dist.grass - Dungeon.PLACEHOLDER_SAND_SLOW) < 0.05 and is_equal_approx(f.ground_factor, 1.0),
		"sand slows her walk to x%.1f (%.0f px vs %.0f px on grass)" % [Dungeon.PLACEHOLDER_SAND_SLOW, dist.sand, dist.grass])
	f.teleport_to(FloorView.tile_center(Vector2i(12, 40)))
	await _frames(2)
	var dash0 := f.global_position
	f.dash(Vector2.RIGHT)
	await _frames_until(func(): return not f.is_dashing(), 60)
	_check(absf(f.global_position.distance_to(dash0) - Fighter.PLACEHOLDER_DASH_DISTANCE) < 2.0, "a dash on sand keeps its full distance")
	# slide: stepping on the ladder tile sends her down to the other end, one way
	f.teleport_to(FloorView.tile_center(Vector2i(53, 8)))
	Input.action_press("fighter_right")
	var n := await _frames_until(func(): return events.slid > 0, 60)
	Input.action_release("fighter_right")
	_check(events.slid == 1 and f.rooted and FloorView.tile_at(f.global_position) == Vector2i(55, 8), "walking onto the ladder tile starts the slide (%d frames)" % n)
	n = await _frames_until(func(): return not f.rooted, 60)
	_check(n <= int(Dungeon.PLACEHOLDER_SLIDE_TIME * 60) + 2 and f.global_position.distance_to(FloorView.tile_center(Vector2i(62, 8))) < 1.0,
		"she whooshes over the slide to its far end (%d frames)" % n)
	await _frames(30)
	_check(events.slid == 1 and FloorView.tile_at(f.global_position) == Vector2i(62, 8), "one way: the far end does not send her back")
	var sfx = root.get_node("Sfx")
	_check(sfx.is_muted(), "sound still muted")

func _test_level2_gates() -> void:
	print("level 2 room order (stand-in mobs)")
	var d := await _load_level2()
	_check(not d.room_done("aula") and d.room_done("ingresso") and not d.room_done("nobody_leaves"),
		"a room with no mobs counts as done, one with mobs does not")
	# stand-in mobs (one per indoor room, the Sala Giochi too) to check the order
	var floors: Array = Level2Data.FLOORS.duplicate(true)
	var spots := {"aula": Vector2i(10, 5), "bagno": Vector2i(30, 8), "mensa": Vector2i(50, 8), "nanna": Vector2i(30, 23), "sala_giochi": Vector2i(48, 27)}
	for r in floors[0].rooms:
		if spots.has(r.id):
			r["mobs"] = [["ember_imp", spots[r.id]]]
	d.floors = floors
	d.go_to_floor(0, floors[0].start)
	await _frames(2)
	var door: FrontDoor = d.view.doors[0]
	_check(d.view.is_locked("sala_giochi") and not door.is_open, "Sala Giochi locked and the playground door shut at the start")
	_check(not d.view.is_locked("aula") and not d.view.is_locked("ingresso"), "the other rooms are open")
	var order := ["aula", "bagno", "mensa", "nanna"]
	for i in order.size():
		for m in d.view.living_mobs(order[i]):
			m.take_damage(9999)
		await _frames(2)
		_check(d.cleared.has(order[i]) and d.view.is_locked("sala_giochi") == (i < 3),
			"%s cleared: Sala Giochi %s" % [order[i], "still locked" if i < 3 else "opens"])
	_check(not door.is_open, "the playground door is still shut")
	d.fighter.teleport_to(FloorView.tile_center(Vector2i(47, 22)))
	await _frames(3)
	_check(d.view.is_locked("sala_giochi"), "walking in locks it for the fight")
	for m in d.view.living_mobs("sala_giochi"):
		m.take_damage(9999)
	await _frames(2)
	_check(d.cleared.has("sala_giochi") and not d.view.is_locked("sala_giochi") and door.is_open, "Sala Giochi cleared: the playground door opens")
	d.go_to_floor(0, floors[0].start)
	await _frames(2)
	_check(d.view.doors[0].is_open and not d.view.is_locked("sala_giochi") and d.view.mobs_by_room.is_empty(), "it all stays open after the floor rebuilds")
	root.get_node("Game").act = 1

# ---------- A7: indoor kindergarten mobs ----------

const INDOOR_KINDER_MOBS := ["wind_up_car", "block_tower", "torn_teddy", "rubber_duck", "bubble_bottle", "glue_bottle", "play_dough"]
const KINDER_LINES := {"wind_up_car": "BRUM BRUM!", "block_tower": "A, B, C... CADE!", "torn_teddy": "ABBRACCIONE!",
	"rubber_duck": "QUA QUA!", "bubble_bottle": "PLOP PLOP!", "glue_bottle": "NON TI STACCHI PIÙ!", "play_dough": "UNO, ANZI DUE!"}

func _test_kinder_spawns() -> void:
	print("A7: indoor kindergarten mobs and their rooms")
	for id in INDOOR_KINDER_MOBS:
		var m := FloorView.make_mob(id)
		_check(m != null and m.mob_id == id and m.bubble_text == KINDER_LINES[id] and m.max_health > 0, "%s can be spawned, says %s" % [id, KINDER_LINES[id]])
		if m:
			m.free()
	_check(Mob.act2_health(10) == 15 and Mob.act2_damage(Damage.SMALL) == Damage.MEDIUM and Mob.act2_damage(Damage.HEAVY) == Damage.HEAVY,
		"Act II mobs: health x1.5, damage one category up")
	var want := {"aula": {"glue_bottle": 2, "play_dough": 2, "block_tower": 1}, "bagno": {"rubber_duck": 3, "bubble_bottle": 2},
		"mensa": {"block_tower": 2, "play_dough": 1, "rubber_duck": 1, "glue_bottle": 1}, "nanna": {"torn_teddy": 3, "bubble_bottle": 2}}
	var v := FloorView.new()
	v.build(Level2Data.FLOORS[0])
	for r in Level2Data.FLOORS[0].rooms:
		if not want.has(r.id):
			continue
		var got := {}
		var ok := true
		for m in r.mobs:
			got[m[0]] = got.get(m[0], 0) + 1
			ok = ok and v.walkable.has(m[1]) and v.room_of.get(m[1], "") == r.id and (m[0] != "rubber_duck" or v.puddle_tiles.has(m[1]))
		_check(got == want[r.id] and v.living_mobs(r.id).size() == 5, "%s: its 5 mobs as planned (%s)" % [r.name, got])
		_check(ok, "%s: mobs stand on free tiles inside the room, ducks on puddles" % r.name)
	v.free()

func _kinder_duel(id: String, mob_tile: Vector2i, fighter_tile: Vector2i) -> Array:
	var d := await _load_level2()
	_clear_all_rooms(d)
	d.fighter.teleport_to(FloorView.tile_center(fighter_tile))
	await _frames(2)
	var mob := FloorView.make_mob(id)
	mob.position = FloorView.tile_center(mob_tile)
	d.view.add_child(mob)
	await _frames(1)
	mob.activate(d.fighter)
	return [d, mob]

func _test_soggy_cards() -> void:
	print("A7: water hit: a card gets soggy (+1 mana)")
	var c := await _cards(["panino", "rage", "shield"])
	var f: Fighter = c.f
	var deck = c.deck
	var wet := func(): return range(deck.hand.size()).filter(func(i): return deck.is_soggy(i))
	f.take_element_hit(1, "water")
	_check(wet.call().size() == 1 and f.health == f.max_health - 1, "one card soggy, damage dealt")
	var i0: int = wet.call()[0]
	var id0: String = deck.hand[i0]
	_check(deck.soggy_cost(i0) == 1 and absf(deck.soggy_left(i0) - 6.0) < 0.01, "it costs +1 for 6 s")
	deck.tick(2.0)
	f.take_element_hit(1, "water")
	_check(wet.call().size() == 2 and absf(deck.soggy_left(i0) - 4.0) < 0.01, "a second hit soaks another card, each on its own timer")
	var mana0: float = c.game.mana
	var r = deck.play(i0, {"fighter": f})
	_check(r == 0 and c.game.mana == mana0 - CardLibrary.cost(id0) - 1, "a soggy card costs 1 more mana (%d instead of %d)" % [mana0 - c.game.mana, CardLibrary.cost(id0)])
	deck.tick(6.1)
	_check(wet.call().is_empty(), "soggy cards dry")
	f.block_hits = 1
	f.take_element_hit(1, "water")
	_check(wet.call().is_empty(), "a blocked hit soaks nothing")
	f.take_element_hit(1, "water")
	deck.free_cards = 1
	mana0 = c.game.mana
	r = deck.play(wet.call()[0], {"fighter": f})
	_check(r == 0 and c.game.mana == mana0, "Cavillo's free card stays free even soggy")

func _test_kinder_car_tower() -> void:
	print("A7: Macchinina and Torre (sketch timing)")
	# Macchinina: winds up, zooms down the road lane, runs her over, spins out at the corner, dazed.
	var duel := await _kinder_duel("wind_up_car", Vector2i(45, 24), Vector2i(49, 24))
	var d: Dungeon = duel[0]
	var car: WindUpCar = duel[1]
	var f := d.fighter
	var x0 := f.global_position.x
	var p0 := car.global_position
	await _frames(90)
	_check(car.zooms == 0 and car.global_position.distance_to(p0) < 1.0 and f.health == f.max_health, "the Macchinina winds up first: no drive, no damage")
	var on_road := [true]
	var watch := func() -> bool:
		on_road[0] = on_road[0] and d.view.is_road(FloorView.tile_at(car.global_position))
		return car.spin_outs >= 1
	await _frames_until(watch, 120)
	_check(car.zooms == 1 and f.health == f.max_health - Mob.act2_damage(WindUpCar.PLACEHOLDER_ZOOM_DAMAGE), "it zooms and runs her over (%d)" % f.health)
	_check(f.global_position.x > x0 + 20.0, "and pushes her (%.0f px)" % (f.global_position.x - x0))
	_check(car.is_dazed() and FloorView.tile_at(car.global_position) == Vector2i(51, 24), "it spins out at the lane's corner (%s)" % FloorView.tile_at(car.global_position))
	_check(car.bubble.text == KINDER_LINES.wind_up_car, "it says BRUM BRUM!")
	var hp := car.health
	p0 = car.global_position
	await _frames(60)
	car.take_damage(1)
	_check(car.is_dazed() and car.health == hp - 1 and car.global_position.distance_to(p0) < 1.0, "dazed: it sits still, free hits")
	await _frames(40)
	_check(not car.is_dazed(), "the daze ends after 1.5 s")
	f.max_health = 1000
	f.heal_full()
	var never := func() -> bool:
		on_road[0] = on_road[0] and d.view.is_road(FloorView.tile_at(car.global_position))
		return false
	await _frames_until(never, 700)
	_check(on_road[0] and car.zooms >= 3, "it only ever drives on road tiles (%d drives)" % car.zooms)
	# Torre: warning line, topples flat on her, each hit knocks a block off.
	duel = await _kinder_duel("block_tower", Vector2i(20, 16), Vector2i(21, 16))
	d = duel[0]
	var tower: BlockTower = duel[1]
	f = d.fighter
	x0 = f.global_position.x
	await _frames(100)
	_check(tower.topples == 0 and f.health == f.max_health, "the Torre warns first: no damage yet")
	await _frames(12)
	_check(tower.topples == 1 and f.health == f.max_health - Mob.act2_damage(BlockTower.PLACEHOLDER_TOPPLE_DAMAGE), "it topples on her (%d)" % f.health)
	_check(f.global_position.x > x0 + 20.0 and is_equal_approx(tower._fall(), 1.0), "she is pushed along the line, the tower lies flat")
	_check(tower.bubble.text == KINDER_LINES.block_tower and tower.bubble.is_showing(), "it says A, B, C... CADE!")
	var len4 := tower.line_length()
	tower.take_damage(1)
	_check(tower.blocks == 3 and tower.line_length() < len4, "a hit knocks a block off: shorter line (%.0f -> %.0f px)" % [len4, tower.line_length()])
	for i in 4:
		tower.take_damage(1)
	_check(tower.blocks == 1 and tower.health == tower.max_health - 5, "it keeps its last block")
	duel = await _kinder_duel("block_tower", Vector2i(20, 16), Vector2i(22, 16))
	tower = duel[1]
	f = duel[0].fighter
	tower.speed = 0.0
	f.teleport_to(tower.global_position + Vector2(100, 0))
	for i in 3:
		tower.take_damage(1)
	await _frames(115)
	_check(tower.topples == 1 and f.health == f.max_health and BlockTower.PLACEHOLDER_LINE_LENGTH + BlockTower.PLACEHOLDER_LINE_WIDTH > 100.0,
		"a 1-block tower falls short of her at 100 px (a full one would reach)")
	root.get_node("Game").act = 1

func _test_kinder_teddy() -> void:
	print("A7: Peluche (hug, mash or card to escape, dash avoids)")
	var duel := await _kinder_duel("torn_teddy", Vector2i(20, 16), Vector2i(22, 16))
	var teddy: TornTeddy = duel[1]
	var f: Fighter = duel[0].fighter
	await _frames(95)
	_check(not teddy.holding and f.health == f.max_health, "arms open first: no hug yet")
	await _frames_until(func(): return teddy.holding, 40)
	_check(teddy.holding and f.rooted and teddy.bubble.text == KINDER_LINES.torn_teddy, "the lunge catches her: held, ABBRACCIONE!")
	await _frames(65)
	_check(teddy.squeezes >= 2 and f.health == f.max_health - teddy.squeezes * Mob.act2_damage(TornTeddy.PLACEHOLDER_SQUEEZE_DAMAGE),
		"squeezed every 0.5 s (%d squeezes, health %d)" % [teddy.squeezes, f.health])
	Input.action_press("fighter_right")
	await _frames(4)
	_check(f.velocity.length() < 1.0, "she can't walk away")
	Input.action_release("fighter_right")
	for i in TornTeddy.PLACEHOLDER_MASH_TO_ESCAPE:
		_check(teddy.holding, "still held after %d presses" % i)
		Input.action_press("fighter_attack_1")
		await _frames(2)
		Input.action_release("fighter_attack_1")
		await _frames(2)
	_check(not teddy.holding and not f.rooted, "5 attack presses: she is free")
	# Player B plays any card: free at once
	duel = await _kinder_duel("torn_teddy", Vector2i(20, 16), Vector2i(22, 16))
	teddy = duel[1]
	f = duel[0].fighter
	await _frames_until(func(): return teddy.holding, 140)
	var deck = _main.deck
	deck.hand.assign(["rage"])
	var r = deck.play(0, {"fighter": f})
	_check(r == 0 and not teddy.holding and not f.rooted, "Player B plays a card: she is free")
	# killed while it hugs: she is free
	await _frames_until(func(): return teddy.holding, 300)
	_check(teddy.holding, "it catches her again on its next lunge")
	teddy.take_damage(99999)
	await _frames(2)
	_check(not f.rooted, "the teddy beaten mid-hug: she is free")
	# a dash avoids the lunge
	duel = await _kinder_duel("torn_teddy", Vector2i(20, 16), Vector2i(22, 16))
	teddy = duel[1]
	f = duel[0].fighter
	await _frames(100)
	f.dash(Vector2.RIGHT)
	await _frames(45)
	_check(teddy.lunges == 1 and not teddy.holding and not f.rooted and f.health == f.max_health, "a dash avoids the hug")
	root.get_node("Game").act = 1

func _test_kinder_duck_bubbles() -> void:
	print("A7: Paperella (jet, soggy card, puddles only) and Flacone (bubbles)")
	var duel := await _kinder_duel("rubber_duck", Vector2i(27, 6), Vector2i(33, 6))
	var d: Dungeon = duel[0]
	var duck: RubberDuck = duel[1]
	var f := d.fighter
	var deck = _main.deck
	deck.hand.assign(["rage", "rage", "rage"])
	var wet := func(): return range(deck.hand.size()).filter(func(i): return deck.is_soggy(i))
	await _frames(100)
	_check(f.health == f.max_health and wet.call().is_empty(), "the Paperella puffs up first: nothing yet")
	await _frames(30)
	_check(duck.squirts == 1 and f.health == f.max_health - Mob.act2_damage(RubberDuck.PLACEHOLDER_JET_DAMAGE), "its jet hits her (%d)" % f.health)
	_check(wet.call().size() == 1 and duck.bubble.text == KINDER_LINES.rubber_duck, "one card in B's hand is soggy, QUA QUA!")
	f.max_health = 1000
	f.heal_full()
	f.teleport_to(FloorView.tile_center(Vector2i(35, 12)))
	var on_puddle := [true]
	var p0 := duck.global_position
	var far := [0.0]
	var never := func() -> bool:
		on_puddle[0] = on_puddle[0] and d.view.puddle_tiles.has(FloorView.tile_at(duck.global_position))
		far[0] = maxf(far[0], duck.global_position.distance_to(p0))
		return false
	await _frames_until(never, 480)
	_check(on_puddle[0] and far[0] > 10.0, "8 s chasing her: it moves (%.0f px) but never leaves its puddle" % far[0])
	duel = await _kinder_duel("rubber_duck", Vector2i(27, 6), Vector2i(33, 6))
	duck = duel[1]
	f = duel[0].fighter
	deck = _main.deck
	await _frames(108)
	f.teleport_to(f.global_position + Vector2(0, 150))
	await _frames(60)
	_check(duck.squirts == 1 and f.health == f.max_health and wet.call().is_empty(), "stepping off the line dodges the jet")
	# Flacone: 3 bubbles, a touch traps her 1.5 s
	duel = await _kinder_duel("bubble_bottle", Vector2i(20, 16), Vector2i(24, 16))
	d = duel[0]
	var bottle: BubbleBottle = duel[1]
	f = d.fighter
	await _frames(125)
	var bubbles := d.view.get_children().filter(func(n): return n is SoapBubble)
	_check(bottle.blown == 3 and bubbles.size() == 3 and bottle.bubble.text == KINDER_LINES.bubble_bottle, "the Flacone blows 3 bubbles, PLOP PLOP!")
	_check(f.health == f.max_health and not f.silenced, "they are slow: nothing yet")
	await _frames_until(func(): return f.silenced, 240)
	_check(f.silenced and f.rooted and f.weapon_action("pastellone") == "", "a bubble touches her: trapped")
	var p := f.global_position
	Input.action_press("fighter_attack_1")
	Input.action_press("fighter_right")
	await _frames(6)
	Input.action_release("fighter_attack_1")
	Input.action_release("fighter_right")
	_check(not f.is_attacking() and f.combo_step == 0 and f.global_position.distance_to(p) < 1.0 and not f.dash(Vector2.RIGHT), "inside she can't attack, walk or dash")
	var n := await _frames_until(func(): return not f.silenced, 120)
	_check(n >= 70 and n <= 90 and not f.rooted and f.weapon_action("pastellone") == "fighter_attack_1" and f.health == f.max_health,
		"it pops after 1.5 s and she is free, unhurt (%d frames)" % (n + 6))
	# an attack or a dash pops a bubble
	duel = await _kinder_duel("bubble_bottle", Vector2i(8, 16), Vector2i(24, 16))
	duel[1].strike(60.0)
	d = duel[0]
	f = d.fighter
	var b := SoapBubble.new()
	b.setup(f, Vector2.ZERO)
	b.position = f.global_position + Vector2(50, 0)
	d.view.add_child(b)
	await _frames(2)
	_check(is_instance_valid(b) and not f.silenced, "a bubble 50 px away does not touch her")
	f.facing = Vector2.RIGHT
	f.attack()
	await _frames(2)
	_check(not is_instance_valid(b) and not f.silenced, "an attack pops it")
	b = SoapBubble.new()
	b.setup(f, Vector2.ZERO)
	b.position = f.global_position + Vector2(80, 0)
	d.view.add_child(b)
	await _frames(1)
	f.dash(Vector2.RIGHT)
	await _frames(14)
	_check(not is_instance_valid(b) and not f.silenced and not f.rooted, "a dash through it pops it")
	root.get_node("Game").act = 1

func _test_kinder_glue_dough() -> void:
	print("A7: Colla (glue puddle) and Plastilina (bump, split, merge)")
	var duel := await _kinder_duel("glue_bottle", Vector2i(20, 16), Vector2i(24, 16))
	var d: Dungeon = duel[0]
	var glue: GlueBottle = duel[1]
	var f := d.fighter
	var spot := f.global_position
	var puddles := func(): return d.view.get_children().filter(func(n): return n is GluePuddle)
	await _frames(100)
	_check(puddles.call().is_empty() and glue._spot.distance_to(spot) < 1.0, "the Colla aims at where she stands (shadow), no glue yet")
	await _frames(15)
	var ps: Array = puddles.call()
	_check(glue.puddles == 1 and ps.size() == 1 and ps[0].global_position.distance_to(spot) < 1.0 and f.health == f.max_health,
		"the glue lands there and does not hurt")
	_check(glue.bubble.text == KINDER_LINES.glue_bottle, "it says NON TI STACCHI PIÙ!")
	await _frames(2)
	_check(is_equal_approx(f.glue_factor, GluePuddle.PLACEHOLDER_SLOW) and not f.dash(Vector2.RIGHT), "in the glue she can't dash")
	Input.action_press("fighter_right")
	await _frames(6)
	_check(absf(f.velocity.x - f.move_speed * GluePuddle.PLACEHOLDER_SLOW) < 1.0, "and walks at x0.3 (%.0f px/s)" % f.velocity.x)
	await _frames(40)
	Input.action_release("fighter_right")
	await _frames(2)
	_check(is_equal_approx(f.glue_factor, 1.0) and f.dash(Vector2.RIGHT), "out of the puddle she walks and dashes again")
	var first_id: int = ps[0].get_instance_id()
	var n := await _frames_until(func(): return not is_instance_id_valid(first_id), 520)
	_check(n > 380 and n < 500, "the puddle dries after 8 s (%d frames more)" % n)
	# Plastilina: slides under her, pops up
	duel = await _kinder_duel("play_dough", Vector2i(20, 16), Vector2i(23, 16))
	d = duel[0]
	var dough: PlayDough = duel[1]
	f = d.fighter
	await _frames(100)
	_check(dough.global_position.distance_to(f.global_position) < 30.0 and f.health == f.max_health, "the Plastilina slides under her as a pancake")
	await _frames(25)
	_check(dough.bumps == 1 and f.health == f.max_health - Mob.act2_damage(PlayDough.PLACEHOLDER_BUMP_DAMAGE), "it pops up: bump (%d)" % f.health)
	_check(dough.global_position.distance_to(f.global_position) > 20.0 and dough.bubble.text == KINDER_LINES.play_dough, "she is pushed off, UNO, ANZI DUE!")
	# the combo's last hit splits it
	duel = await _kinder_duel("play_dough", Vector2i(21, 16), Vector2i(20, 16))
	d = duel[0]
	dough = duel[1]
	f = d.fighter
	f.max_health = 1000
	f.heal_full()
	var taken := [0]
	dough.hurt.connect(func(a): taken[0] += a)
	var doughs := func(): return d.view.get_children().filter(func(m): return m is PlayDough and not m.is_queued_for_deletion())
	f.facing = Vector2.RIGHT
	Input.action_press("fighter_right")
	for i in 2:
		f.attack()
		await _frames_until(func(): return not f.is_attacking(), 30)
		await _frames(2)
	_check(doughs.call().size() == 1, "two snips do not split it")
	f.attack()
	await _frames_until(func(): return not f.is_attacking(), 30)
	Input.action_release("fighter_right")
	var halves: Array = doughs.call()
	_check(halves.size() == 2 and halves.all(func(h): return h.is_half and not h.can_split), "the combo's last hit splits it in 2 halves that never split again")
	if halves.size() != 2:
		return
	var total: float = halves[0].health + halves[1].health
	_check(is_equal_approx(total, dough.max_health * 2 - taken[0]) and absf(halves[0].health - halves[1].health) <= 0.02,
		"each half has half its health (%.1f + %.1f)" % [halves[0].health, halves[1].health])
	_check(halves[0].global_position.distance_to(halves[1].global_position) > 30.0, "they jump apart")
	# left alone, the halves crawl together and merge back
	n = await _frames_until(func(): return doughs.call().size() == 1, 1500)
	var one: Array = doughs.call()
	_check(one.size() == 1 and not one[0].is_half and not one[0].can_split and one[0].merges == 1 and is_equal_approx(one[0].health, total),
		"touching for 1 s they merge back into one, health added up (%d frames)" % n)
	root.get_node("Game").act = 1

func _test_kinder_rooms() -> void:
	print("A7: indoor rooms lock, every mob shows its bubble, clearing them opens the Sala Giochi")
	var d := await _load_level2()
	var f := d.fighter
	f.max_health = 100000
	f.heal_full()
	var rooms: Array = Level2Data.FLOORS[0].rooms.filter(func(r): return r.has("mobs") and r.id != "sala_giochi")
	_check(d.view.is_locked("sala_giochi") and rooms.size() == 4 and rooms.all(func(r): return not d.view.is_locked(r.id)),
		"start: the 4 rooms are open, the Sala Giochi is locked")
	for k in rooms.size():
		var r: Dictionary = rooms[k]
		var said := {}
		var mobs: Array = d.view.living_mobs(r.id)
		for m in mobs:
			m.bubble.spoke.connect(func(line): said[m] = line)
		f.teleport_to(FloorView.tile_center(_room_target(d.view, r)))
		await _frames(3)
		await _frames_until(func(): return mobs.all(func(m): return m.active), WAKE_FRAMES)
		_check(d.view.is_locked(r.id) and mobs.size() == 5 and mobs.all(func(m): return m.active), "%s: walking in locks it and wakes its 5 mobs" % r.name)
		await _frames(250)
		_check(mobs.all(func(m): return said.get(m, "") == KINDER_LINES[m.mob_id]), "%s: every mob shows its bubble" % r.name)
		if r.id == "aula":
			var dough: PlayDough = mobs.filter(func(m): return m is PlayDough)[0]
			dough._split()
			await _frames(1)
			var half := dough.partner
			_check(d.view.living_mobs("aula").size() == 6 and half.room_id == "aula", "a split half joins the room's mobs")
			for m in d.view.living_mobs("aula"):
				if m != half:
					m.take_damage(99999)
			await _frames(2)
			_check(not d.cleared.has("aula") and d.view.is_locked("aula"), "the room stays locked while a half lives")
		for m in d.view.living_mobs(r.id):
			m.take_damage(99999)
		await _frames(4)
		_check(d.cleared.has(r.id) and not d.view.is_locked(r.id) and not f.rooted and not f.silenced, "%s cleared: doors open, she is free" % r.name)
		_check(d.view.is_locked("sala_giochi") == (k < 3), "Sala Giochi %s" % ("still locked" if k < 3 else "opens"))
	root.get_node("Game").act = 1

# ---------- A9: Baule Mio-Mio + Sala Giochi ----------

## Waits until `cond` is true (at most `cap` frames). Returns the frames waited.
func _until(cond: Callable, cap: int) -> int:
	var n := 0
	while not cond.call() and n < cap:
		await physics_frame
		n += 1
	return n

func _test_toy_chest_steals() -> void:
	print("A9: Baule Mio-Mio steals in order, gives back, death returns everything")
	var m := FloorView.make_mob("toy_chest")
	_check(m != null and m.mob_id == "toy_chest" and m.bubble_text == "MIO! MIO!" and not m.is_boss, "toy_chest can be spawned, says MIO! MIO!, a normal enemy (not a boss)")
	m.free()
	var duel := await _kinder_duel("toy_chest", Vector2i(46, 27), Vector2i(48, 27))
	var d: Dungeon = duel[0]
	var chest: ToyChest = duel[1]
	var f := d.fighter
	var deck = _main.deck
	root.get_node("Game").mana = 25
	for id in ["martellone", "palline_carta", "lancio_martello", "terremoto", "rotolata", "richiamo"]:
		CardLibrary.apply(id, {"fighter": f})
	f.ability_uses["rotolata"] = 7
	deck.hand.assign(["rage"])
	deck.hand_state.clear()
	_check(f.weapon == "palline" and f.backpack == ["pastellone", "martellone"] and "lancio_martello" in f.ability_buttons and "rotolata" in f.ability_buttons
		and Array(f.passives) == ["richiamo"], "she holds 2 weapons, 2 abilities, a passive; B holds 1 card")
	await _frames(80)                        # arm on its way (aim locked at 1.04 s, out at 1.6 s)
	_check(f.stolen.is_empty() and chest.grabs == 0, "lid open, arm coming: nothing stolen yet")
	await _frames(22)
	_check(chest.grabs == 1 and f.stolen.size() == 1 and f.stolen[0].id == "martellone" and f.weapon == "palline" and not f.has_node("Hammer")
		and f.health == f.max_health, "the arm reaches her: a weapon from her back stolen, no damage")
	_check(chest.bubble.text == "MIO! MIO!" and chest.bubble.is_showing(), "bubble MIO! MIO!")
	chest.strike(600.0)                      # no more grabs: the rest is checked step by step
	var got := []
	for i in 5:
		var item: Dictionary = chest.steal()
		got.append("%s:%s" % [item.kind, item.id])
	_check(got == ["weapon:palline", "ability:rotolata", "passive:richiamo", "card:rage", "basic:pastellone"],
		"then in order: the weapon in her hand, ability, passive, a card from B's hand, the Pastellone (%s)" % [got])
	_check(f.weapon == "" and f.backpack.is_empty() and not f.has_node("PaperBallGun") and f.abilities.is_empty() and f.passives.is_empty() and deck.hand.is_empty()
		and f.ability_buttons.all(func(a): return a == ""), "she has nothing left (the throw went with the hammer)")
	_check(chest.steal().is_empty() and f.stolen.size() == 6, "nothing left to steal: a grab takes nothing")
	# the slap
	f.teleport_to(chest.global_position + Vector2(34, 0))
	f.facing = Vector2.LEFT
	var h0 := chest.health
	f.attack()
	await _frames(12)
	f.attack()
	_check(chest.health == h0 - 2 * Fighter.PLACEHOLDER_SLAP_DAMAGE and f.combo_step == 1, "without the Pastellone Square is a weak slap: no combo")
	# give-back: every 4th hit while it holds something
	await _frames(100)
	chest.take_damage(1)
	_check(f.stolen.size() == 6 and not chest.is_shut(), "3 hits: it still holds everything")
	await _frames(100)
	chest.take_damage(1)
	_check(f.stolen.size() == 5 and f.weapon == "pastellone", "4th hit: it spits out the newest thing (the Pastellone)")
	h0 = chest.health
	chest.take_damage(5)
	_check(chest.is_shut() and chest.bubble.text == "NO!" and chest.health == h0, "then it shuts its lid, NO!: can't be hurt")
	await _frames(int(ToyChest.PLACEHOLDER_SHUT_TIME * 60) + 3)
	chest.take_damage(1)
	_check(not chest.is_shut() and chest.health == h0 - 1, "after 1.5 s it can be hurt again")
	chest.spit()
	_check(Array(deck.hand) == ["rage"], "a card comes back to B's hand")
	chest.spit()
	_check(Array(f.passives) == ["richiamo"] and f.ability_uses.get("richiamo", 0) == CardLibrary.PLACEHOLDER_HAMMER_UPGRADE_HITS, "the passive comes back on")
	chest.spit()
	_check("rotolata" in f.ability_buttons and f.ability_uses.get("rotolata", 0) == 7 and f.has_node("Rotolata"), "the ability comes back on its button with the uses it had (7)")
	chest.spit()
	_check(f.weapon == "pastellone" and f.backpack == ["palline"] and f.has_node("PaperBallGun"), "a weapon comes back on her back")
	chest.spit()
	_check("martellone" in f.backpack and f.has_node("Hammer") and f.get_node("Hammer").quake
		and "lancio_martello" in f.abilities, "the Martellone comes back with Terremoto and the throw")
	deck.hand.assign(["rage", "rage", "rage", "rage", "rage"])
	deck.hand_state.clear()
	var pile0: int = deck.draw_pile.size()
	deck.give_back("shield")
	_check(deck.hand.size() == 5 and deck.draw_pile.size() == pile0 + 1 and "shield" in deck.draw_pile, "hand full: a returned card goes into the deck")
	# death returns everything
	chest.steal()
	_check(f.stolen.size() == 1 and not f.owns_weapon("martellone"), "it steals a weapon again")
	var said := []
	d.view.child_entered_tree.connect(func(n): if n is SpeechBubble: said.append(n))
	chest.execute()                          # Sentenza works on it (not a boss)
	await _frames(2)
	_check(f.stolen.is_empty() and f.owns_weapon("martellone") and f.owns_weapon("palline") and f.has_node("Hammer") and f.has_node("PaperBallGun")
		and f.get_node("Hammer").quake, "beaten: everything comes back")
	_check(said.size() == 1 and said[0].text == "...va bene, giochiamo insieme.", "its last bubble: ...va bene, giochiamo insieme.")
	root.get_node("Game").act = 1

func _test_toy_chest_fight() -> void:
	print("A9: Baule Mio-Mio dodge, Obiezione, Bizze, half health")
	var duel := await _kinder_duel("toy_chest", Vector2i(46, 27), Vector2i(48, 27))
	var d: Dungeon = duel[0]
	var chest: ToyChest = duel[1]
	var f := d.fighter
	f.max_health = 1000
	f.heal_full()
	CardLibrary.apply("palline_carta", {"fighter": f})
	await _frames(72)                        # aim locked
	f.teleport_to(f.global_position + Vector2(0, -150))
	await _until(func(): return chest.grabs == 1, 60)
	_check(chest.grabs == 1 and f.stolen.is_empty(), "she steps out of the arm's line: the grab misses")
	f.block_hits = 1
	await _until(func(): return chest.grabs == 2, 300)
	_check(chest.grabs == 2 and f.stolen.is_empty() and f.block_hits == 0 and f.global_position.distance_to(chest.global_position) < ToyChest.PLACEHOLDER_GRAB_REACH,
		"Obiezione blocks a grab (she stood in reach)")
	# Bizze
	f.teleport_to(chest.global_position + Vector2(50, 0))
	var hp0 := f.health
	var h0 := chest.health
	for i in 2:
		chest.take_damage(1)
	_check(not chest.bizze, "2 quick hits: no Bizze")
	chest.take_damage(1)
	_check(chest.bizze and chest.bizze_count == 1, "3 hits in a short time: Bizze")
	await _until(func(): return f.health < hp0, 20)
	await _frames(1)
	var toys: Array = d.view.get_children().filter(func(n): return n is ToyShot)
	_check(f.health == hp0 - Mob.act2_damage(ToyChest.PLACEHOLDER_BIZZE_DAMAGE) and toys.size() == ToyChest.PLACEHOLDER_TOYS,
		"first lid slam: the shockwave hurts her, %d toys spill out in a ring" % toys.size())
	await _frames(45)
	_check(not chest.bizze and f.global_position.distance_to(chest.global_position) > 60.0, "3 slams, the Bizze ends; she was pushed away")
	var flying: Array = toys.filter(func(t): return is_instance_valid(t) and not t.is_queued_for_deletion())
	_check(not flying.is_empty() and flying.all(func(t): return t.global_position.distance_to(chest.global_position) > 100.0),
		"the toys fly outwards as projectiles (%d still flying)" % flying.size())
	# half health
	await _frames(120)
	chest.take_damage(chest.health - chest.max_health / 2)
	_check(chest.health * 2 <= chest.max_health and chest.bubble.text == "È TUTTO MIO!", "half health: È TUTTO MIO!")
	f.teleport_to(FloorView.tile_center(Vector2i(58, 31)))      # far corner, out of reach: just count the grabs
	var g0 := chest.grabs
	await _until(func(): return chest.grabs == g0 + 1, 400)
	var n := await _until(func(): return chest.grabs == g0 + 2, 150)
	_check(chest.grabs == g0 + 2 and n < 120, "it grabs twice in a row (second grab %d frames after the first)" % n)
	n = await _until(func(): return chest.grabs == g0 + 3, 400)
	_check(n > 120, "then a normal pause before the next pair (%d frames)" % n)
	chest.freeze(1.0)
	chest.strike(1.0)
	_check(chest.frozen_left > 0.0 and chest.is_on_strike() and h0 > 0, "Campanella and Sciopero work on it")
	root.get_node("Game").act = 1

func _test_sala_giochi() -> void:
	print("A9: Sala Giochi: its 5 mobs, stolen things survive her death and a rejoin, clearing opens the playground door")
	var room: Dictionary = Level2Data.FLOORS[0].rooms.filter(func(r): return r.id == "sala_giochi")[0]
	var v := FloorView.new()
	v.build(Level2Data.FLOORS[0])
	var got := {}
	var ok := true
	for m in room.mobs:
		got[m[0]] = got.get(m[0], 0) + 1
		ok = ok and v.walkable.has(m[1]) and v.room_of.get(m[1], "") == "sala_giochi" and (m[0] != "wind_up_car" or v.is_road(m[1]))
	_check(got == {"toy_chest": 1, "wind_up_car": 2, "block_tower": 1, "torn_teddy": 1} and ok, "1 Baule Mio-Mio, 2 Macchinine on the road mat, 1 Torre, 1 Peluche, on free tiles")
	v.free()
	var four := ["aula", "bagno", "mensa", "nanna"]
	var d := await _load_level2()
	var f := d.fighter
	for id in four:
		d.cleared[id] = true
	d.go_to_floor(0, Level2Data.FLOORS[0].start)
	await _frames(2)
	CardLibrary.apply("palline_carta", {"fighter": f})
	f.teleport_to(FloorView.tile_center(Vector2i(47, 22)))
	await _frames(3)
	var mobs: Array = d.view.living_mobs("sala_giochi")
	await _frames_until(func(): return mobs.all(func(m): return m.active), WAKE_FRAMES)
	_check(d.view.is_locked("sala_giochi") and mobs.size() == 5 and mobs.all(func(m): return m.active) and not d.view.doors[0].is_open,
		"walking in locks it and wakes its 5 mobs; the playground door is shut")
	var chest: ToyChest = mobs.filter(func(m): return m is ToyChest)[0]
	chest.steal()
	_check(f.stolen.size() == 1 and not f.owns_weapon("palline"), "the chest steals her weapon")
	f.take_damage(999999)
	await _until(func(): return not f.dead, 200)
	await _frames(3)
	_check(not f.dead and f.stolen.size() == 1 and not f.owns_weapon("palline") and d.view.living_mobs("sala_giochi").size() == 5,
		"she dies: the room resets, the chest still holds her weapon")
	# online rejoin: both games restart from progress()
	var p: Dictionary = bytes_to_var(var_to_bytes(_main.progress()))
	d = await _load_level2()
	_main.apply_progress(p)
	_main.fighter.set_act(2)
	await _frames(2)
	f = d.fighter
	_check(f.stolen.size() == 1 and f.stolen[0].id == "palline" and not f.owns_weapon("palline") and f.weapon == "pastellone"
		and four.all(func(id): return d.cleared.has(id)) and not d.cleared.has("sala_giochi"), "after a rejoin the weapon is still stolen")
	f.teleport_to(FloorView.tile_center(Vector2i(47, 22)))
	await _frames(3)
	f.max_health = 100000
	f.heal_full()
	chest = d.view.living_mobs("sala_giochi").filter(func(m): return m is ToyChest)[0]
	chest.take_damage(99999)
	await _frames(2)
	_check(f.stolen.is_empty() and f.owns_weapon("palline") and f.has_node("PaperBallGun"), "the new chest beaten: the weapon comes back")
	_check(d.view.is_locked("sala_giochi") and not d.view.doors[0].is_open, "the room stays locked while its other mobs live")
	for m in d.view.living_mobs("sala_giochi"):
		m.execute()
	await _frames(4)
	_check(d.cleared.has("sala_giochi") and not d.view.is_locked("sala_giochi") and d.view.doors[0].is_open, "room cleared: the playground door opens")
	# a stolen Pastellone survives the rejoin too
	f.stolen.append(f.take_weapon("pastellone"))
	p = bytes_to_var(var_to_bytes(_main.progress()))
	d = await _load_level2()
	_main.apply_progress(p)
	_main.fighter.set_act(2)
	_check(not d.fighter.owns_weapon("pastellone") and d.fighter.stolen.size() == 1, "a stolen Pastellone stays stolen after a rejoin")
	root.get_node("Game").act = 1

# ---------- A8: playground mobs ----------

const PLAYGROUND_MOBS := ["worms", "big_worm", "snail", "dandelion", "sand_bucket"]
const PLAYGROUND_LINES := {"worms": "CUCÙ!", "big_worm": "ADESSO SIAMO IN DUE!", "snail": "CON CALMA...",
	"dandelion": "ESPRIMI UN DESIDERIO!", "sand_bucket": "IL MIO CASTELLO!"}

func _test_playground_spawns() -> void:
	print("A8: playground mobs and their areas")
	for id in PLAYGROUND_MOBS:
		var m := FloorView.make_mob(id)
		_check(m != null and m.mob_id == id and m.bubble_text == PLAYGROUND_LINES[id] and m.max_health > 0, "%s can be spawned, says %s" % [id, PLAYGROUND_LINES[id]])
		if m:
			m.free()
	var want := {"pista": {"wind_up_car": 3, "block_tower": 1, "torn_teddy": 1}, "prato": {"worms": 2, "dandelion": 2, "big_worm": 1},
		"sabbiera": {"sand_bucket": 3, "worms": 1, "dandelion": 1}, "orto": {"snail": 3, "big_worm": 1, "worms": 1}}
	var v := FloorView.new()
	v.build(Level2Data.FLOORS[1])
	for r in Level2Data.FLOORS[1].rooms:
		if not want.has(r.id):
			_check(not r.has("mobs"), "%s: safe, no mobs" % r.name)
			continue
		var got := {}
		var ok := true
		for m in r.mobs:
			got[m[0]] = got.get(m[0], 0) + 1
			ok = ok and v.walkable.has(m[1]) and v.room_of.get(m[1], "") == r.id and (m[0] != "wind_up_car" or v.is_road(m[1])) \
				and (m[0] != "sand_bucket" or v.sand_tiles.has(m[1]))
		_check(got == want[r.id] and v.living_mobs(r.id).size() == 5, "%s: its 5 mobs as planned (%s)" % [r.name, got])
		_check(ok, "%s: mobs stand on free tiles inside the area, cars on roads, buckets on sand" % r.name)
	_check(v.ground_at(Vector2i(60, 13)) == "grass" and v.ground_at(Vector2i(14, 40)) == "sand" and v.ground_at(Vector2i(10, 10)) == "asphalt",
		"the floor knows grass, sand and asphalt")
	v.free()

## A playground duel: the kindergarten's playground with every room beaten, one mob of that kind, awake.
func _playground_duel(id: String, mob_tile: Vector2i, fighter_tile: Vector2i) -> Array:
	var d := await _load_level2()
	for fl in d.floors:
		for r in fl.rooms:
			if r.has("mobs"):
				d.cleared[r.id] = true
	d.go_to_floor(1, fighter_tile)
	await _frames(2)
	d.fighter.max_health = 1000
	d.fighter.heal_full()
	var mob := FloorView.make_mob(id)
	mob.position = FloorView.tile_center(mob_tile)
	d.view.add_child(mob)
	await _frames(1)
	mob.activate(d.fighter)
	return [d, mob]

func _test_playground_worms() -> void:
	print("A8: Lombrichi (3 holes, whack-a-worm, dirt clod, flowers)")
	var duel := await _playground_duel("worms", Vector2i(66, 14), Vector2i(69, 14))
	var d: Dungeon = duel[0]
	var worm: Worms = duel[1]
	var f := d.fighter
	var holes: Array = d.view.get_children().filter(func(n): return n is WormHole)
	var spots_ok := worm.hole_spots.size() == 3
	for s in worm.hole_spots:
		spots_ok = spots_ok and d.view.walkable.has(FloorView.tile_at(s)) and d.view.room_at(s) == "prato"
	_check(holes.size() == 3 and spots_ok and worm.global_position.distance_to(worm.hole_spots[0]) < 1.0, "3 holes on free grass, the worm in one of them")
	var apart := true
	for i in 3:
		apart = apart and worm.hole_spots[i].distance_to(worm.hole_spots[(i + 1) % 3]) > 60.0
	_check(apart, "the holes are apart")
	await _frames(6)
	var h1 := worm.hole_index
	var hp := worm.health
	worm.take_damage(1)
	_check(h1 != 0 and worm.global_position.distance_to(worm.hole_spots[h1]) < 1.0 and not worm.is_out() and worm.health == hp,
		"it moves to another hole; under the ground it can't be hit")
	await _frames_until(func(): return worm.loop_t >= 0.3, 60)
	worm.take_damage(1)
	_check(worm.is_out() and worm.health == hp - 1 and worm.bubble.text == PLAYGROUND_LINES.worms, "out of the hole it can be hit, and says CUCÙ!")
	await _frames_until(func(): return worm.loop_t >= 0.5, 60)
	var clods: Array = d.view.get_children().filter(func(n): return n is DirtClod)
	_check(worm.clods == 1 and clods.size() == 1 and clods[0].global_position.distance_to(f.global_position) < 1.0 and f.health == f.max_health,
		"it spits a clod at where she stands: a shadow, no damage yet")
	await _frames_until(func(): return worm.loop_t >= 1.0, 60)
	_check(f.health == f.max_health - Mob.act2_damage(Worms.PLACEHOLDER_CLOD_DAMAGE), "the clod lands on her (%d)" % (f.max_health - f.health))
	await _frames_until(func(): return worm.loop_t >= 1.3, 60)
	hp = worm.health
	worm.take_damage(1)
	_check(not worm.is_out() and worm.health == hp, "it dives again: can't be hit")
	await _frames_until(func(): return worm.loop_t >= 0.5 and worm.clods == 2, 300)
	_check(worm.hole_index != h1, "it pops out of another hole (%d -> %d)" % [h1, worm.hole_index])
	hp = f.health
	f.teleport_to(f.global_position + Vector2(0, 120))
	await _frames_until(func(): return worm.loop_t >= 1.0, 60)
	_check(f.health == hp, "stepping off the shadow dodges the clod")
	await _frames_until(func(): return worm.is_out(), 300)
	worm.take_damage(9999)
	await _frames(2)
	_check(not is_instance_valid(worm) and holes.all(func(h): return is_instance_valid(h) and h.flower), "beaten: every hole grows a flower")
	root.get_node("Game").act = 1

func _test_playground_big_worm() -> void:
	print("A8: Lombricone (touch, lunge, cut in two, minis flee)")
	var duel := await _playground_duel("big_worm", Vector2i(66, 14), Vector2i(70, 14))
	var d: Dungeon = duel[0]
	var worm: BigWorm = duel[1]
	var f := d.fighter
	var x0 := f.global_position.x
	await _frames_until(func(): return worm.loop_t >= 1.5, 120)
	_check(worm.lunges == 0 and f.health == f.max_health, "the Lombricone crawls closer and rears first: no damage")
	await _frames_until(func(): return worm.loop_t >= 1.8, 60)
	_check(worm.lunges == 1 and f.health == f.max_health - Mob.act2_damage(BigWorm.PLACEHOLDER_LUNGE_DAMAGE), "it lunges head first through her (%d)" % (f.max_health - f.health))
	_check(f.global_position.x > x0 + 20.0 and worm.bubble.text == PLAYGROUND_LINES.big_worm, "she is pushed along; ADESSO SIAMO IN DUE!")
	# its body hurts to touch
	duel = await _playground_duel("big_worm", Vector2i(66, 14), Vector2i(66, 16))
	d = duel[0]
	worm = duel[1]
	f = d.fighter
	worm.speed = 0.0
	f.teleport_to(worm.global_position + Vector2(0, 24))
	await _frames(3)
	var touch := Mob.act2_damage(BigWorm.PLACEHOLDER_TOUCH_DAMAGE)
	_check(f.health == f.max_health - touch, "touching its body hurts (%d)" % touch)
	await _frames(30)
	_check(f.health == f.max_health - touch, "not again right away")
	await _frames(40)
	_check(f.health == f.max_health - touch * 2, "again after 1 s")
	# a hit by the head does not cut it; a hit on a middle segment does
	duel = await _playground_duel("big_worm", Vector2i(66, 14), Vector2i(66, 16))
	d = duel[0]
	worm = duel[1]
	f = d.fighter
	worm.speed = 0.0
	var worms := func(): return d.view.get_children().filter(func(m): return m is BigWorm and not m.is_queued_for_deletion())
	f.teleport_to(worm.global_position + Vector2(worm.half_length() - 6.0, 30))
	await _frames(1)
	worm.take_damage(1)
	_check(worms.call().size() == 1 and worm.health == worm.max_health - 1 and worm.segments == 6, "a hit by the head only hurts it")
	f.teleport_to(worm.global_position + Vector2(0, 30))
	await _frames(1)
	var total := worm.health - 1
	worm.take_damage(1)
	await _frames(1)
	var two: Array = worms.call()
	_check(two.size() == 2 and worm.cuts == 1, "a hit on a middle segment cuts it in 2 worms")
	if two.size() != 2:
		return
	var back: BigWorm = two.filter(func(w): return w != worm)[0]
	_check(worm.segments + back.segments == 6 and worm.segments >= 2 and back.segments >= 2, "the 6 segments are shared (%d + %d)" % [back.segments, worm.segments])
	_check(worm.health + back.health == total and back.active and back.sprite.region_enabled and back.sprite.region_rect.size.x < worm._frames[0].get_width(),
		"they share its health (%d + %d), the back half has its own face and fights on" % [back.health, worm.health])
	_check(worm.bubble.text == PLAYGROUND_LINES.big_worm and worm.bubble.is_showing(), "it says ADESSO SIAMO IN DUE!")
	_check(worm.is_mini() and back.segments == 4 and not back.is_mini(), "the 2-segment piece is a mini")
	# the mini is harmless and runs away
	var hp := f.health
	back.speed = 0.0
	back.freeze(10.0)
	f.teleport_to(worm.global_position + Vector2(40, 0))
	var d0 := worm.global_position.distance_to(f.global_position)
	await _frames(60)
	_check(worm.global_position.distance_to(f.global_position) > d0 + 60.0 and f.health == hp and worm.lunges == 0, "the mini runs away and never attacks")
	# the 4-segment worm is cut once more, into 2 minis; minis are never cut
	back.frozen_left = 0.0
	f.teleport_to(back.global_position + Vector2(0, 30))
	await _frames(1)
	back.take_damage(1)
	await _frames(1)
	var all: Array = worms.call()
	_check(all.size() == 3 and all.all(func(w): return w.is_mini()), "the 4-segment worm is cut into 2 minis")
	var mini: BigWorm = all[0]
	f.teleport_to(mini.global_position + Vector2(0, 30))
	await _frames(1)
	mini.take_damage(1)
	await _frames(1)
	_check(worms.call().size() == 3, "a mini is never cut")
	root.get_node("Game").act = 1

func _test_playground_snail() -> void:
	print("A8: Lumaca (slow, slime, shell spin, bounces, puck)")
	var duel := await _playground_duel("snail", Vector2i(66, 14), Vector2i(70, 14))
	var d: Dungeon = duel[0]
	var snail: Snail = duel[1]
	var f := d.fighter
	var x0 := f.global_position.x
	var p0 := snail.global_position
	await _frames(60)
	var crawled := snail.global_position.distance_to(p0)
	_check(crawled > 12.0 and crawled < 30.0 and f.health == f.max_health, "the Lumaca is very slow (%.0f px in 1 s)" % crawled)
	await _frames_until(func(): return snail.loop_t >= 1.4, 60)
	_check(snail.is_hidden() and snail.spins == 0 and snail.bubble.text == PLAYGROUND_LINES.snail, "it says CON CALMA... and hides in its shell")
	await _frames_until(func(): return f.health < f.max_health, 80)
	_check(snail.spins == 1 and f.health == f.max_health - Mob.act2_damage(Snail.PLACEHOLDER_SHELL_DAMAGE) and snail.loop_t < Snail.STOP_AT,
		"the shell spins across the floor into her (%d)" % (f.max_health - f.health))
	await _frames(4)
	_check(f.global_position.x > x0 + 20.0, "and pushes her")
	await _frames_until(func(): return snail.loop_t >= Snail.OUT_AT, 120)
	_check(not snail.is_hidden() and not snail.is_spinning() and f.health == f.max_health - Mob.act2_damage(Snail.PLACEHOLDER_SHELL_DAMAGE),
		"it pops out again; one spin hurts once")
	var hp := snail.health
	snail.take_damage(2)
	_check(snail.health == hp - 2 and not snail.is_puck(), "out of its shell it takes damage")
	# slime trail: slippery, dries
	var blobs := func(): return d.view.get_children().filter(func(n): return n is SlimeBlob and not n.is_queued_for_deletion())
	var trail: Array = blobs.call()
	_check(trail.size() >= 3, "it leaves a slime trail (%d blobs)" % trail.size())
	if trail.is_empty():
		return
	f.teleport_to(trail[-1].global_position)
	await _frames(2)
	_check(f.slippery, "the slime is slippery")
	f.teleport_to(snail.global_position + Vector2(0, 200))
	await _frames(2)
	_check(not f.slippery, "off the slime she does not slip")
	snail.execute()
	var last_id: int = trail[-1].get_instance_id()
	var n := await _frames_until(func(): return not is_instance_id_valid(last_id), 420)
	_check(n < 400, "the slime dries (%d frames more)" % n)
	# in a corridor: it bounces off walls twice, the third wall stops it
	duel = await _kinder_duel("snail", Vector2i(20, 16), Vector2i(20, 18))
	d = duel[0]
	snail = duel[1]
	f = d.fighter
	f.max_health = 1000
	f.heal_full()
	await _frames_until(func(): return snail.spins == 1 and not snail.is_spinning(), 200)
	_check(snail.bounces == 2 and snail.loop_t < Snail.STOP_AT and snail.is_hidden(), "the shell bounces off 2 walls and stops at the third (%.2f s)" % snail.loop_t)
	_check(f.health == f.max_health - Mob.act2_damage(Snail.PLACEHOLDER_SHELL_DAMAGE), "passing her again does not hurt twice")
	# hitting the hidden shell: no damage, it slides like a puck into another mob
	duel = await _kinder_duel("snail", Vector2i(20, 16), Vector2i(22, 16))
	d = duel[0]
	snail = duel[1]
	f = d.fighter
	var other := FloorView.make_mob("glue_bottle")
	other.position = FloorView.tile_center(Vector2i(15, 16))
	d.view.add_child(other)
	await _frames_until(func(): return snail.is_hidden(), 120)
	hp = snail.health
	x0 = snail.global_position.x
	snail.take_damage(5)
	_check(snail.health == hp and snail.is_puck(), "a hit on the hidden shell does no damage")
	await _frames_until(func(): return snail.puck_hits >= 1, 60)
	_check(snail.global_position.x < x0 - 100.0 and snail.puck_hits == 1 and other.health == other.max_health - Snail.PLACEHOLDER_PUCK_DAMAGE,
		"it slides away from her like a puck and hurts the mob it runs into (%d)" % (other.max_health - other.health))
	await _frames_until(func(): return not snail.is_puck(), 80)
	await _frames_until(func(): return not snail.is_hidden(), 40)
	_check(not snail.is_hidden() and other.health == other.max_health - Snail.PLACEHOLDER_PUCK_DAMAGE and snail.health == hp,
		"the slide ends, it pops out; the other mob was hurt once")
	root.get_node("Game").act = 1

func _test_playground_dandelion() -> void:
	print("A8: Soffione (seed fan, seeds sprout on grass, max 2)")
	var duel := await _playground_duel("dandelion", Vector2i(66, 14), Vector2i(69, 14))
	var d: Dungeon = duel[0]
	var flower: Dandelion = duel[1]
	var f := d.fighter
	var seeds := func(): return d.view.get_children().filter(func(n): return n is DandelionSeed and not n.is_queued_for_deletion())
	await _frames_until(func(): return flower.loop_t >= 1.5, 120)
	_check(flower.blows == 0 and seeds.call().is_empty(), "the Soffione breathes in first")
	await _frames(4)
	var fan: Array = seeds.call()
	var dirs := fan.map(func(s): return s.velocity.angle())
	_check(flower.blows == 1 and fan.size() == Dandelion.PLACEHOLDER_SEEDS and absf(dirs.max() - dirs.min() - Dandelion.PLACEHOLDER_FAN) < 0.01,
		"it blows a wide fan of %d seeds" % fan.size())
	_check(flower.bubble_text == PLAYGROUND_LINES.dandelion, "ESPRIMI UN DESIDERIO!")
	await _frames_until(func(): return f.health < f.max_health, 140)
	_check(f.health == f.max_health - Mob.act2_damage(Dandelion.PLACEHOLDER_SEED_DAMAGE), "a seed that touches her hurts a little (%d)" % (f.max_health - f.health))
	await _frames_until(func(): return seeds.call().all(func(s): return s.landed), 200)
	var down: Array = seeds.call()
	_check(down.size() == 2 and flower.sprout_count() == 2 and down.all(func(s): return s.is_in_group("enemies") and d.view.ground_at(FloorView.tile_at(s.position)) == "grass"),
		"the seeds land: 2 stay on the grass, the others are gone")
	if down.size() != 2:
		return
	down[0].take_damage(1)
	await _frames(2)
	_check(flower.sprout_count() == 1, "a seed on the ground can be cut away")
	var most := [0]
	var watch := func(wait_for_mini: bool) -> bool:
		most[0] = maxi(most[0], flower.sprout_count())
		return wait_for_mini and flower.sprouts.size() >= 1
	var n := await _frames_until(watch.bind(true), 700)
	var minis: Array = d.view.get_children().filter(func(m): return m is Dandelion and m.is_mini)
	_check(minis.size() >= 1 and n > 500, "a seed sprouts a mini soffione after 10 s (%d frames)" % n)
	if minis.is_empty():
		return
	var mini: Dandelion = minis[0]
	_check(mini.active and mini.max_health == Mob.act2_health(Dandelion.PLACEHOLDER_MINI_HEALTH) and mini.max_health < flower.max_health
		and absf(mini.body.scale.y) < absf(flower.body.scale.y) and not mini.can_sprout(), "the mini is smaller and weaker, awake, and its seeds never sprout")
	n = await _frames_until(watch.bind(false), 600)
	_check(most[0] == 2 and flower.sprout_count() == 2, "never more than 2 minis + seeds per Soffione (%d)" % most[0])
	flower.execute()
	await _frames(3)
	_check(seeds.call().filter(func(s): return s.landed).is_empty() and is_instance_valid(mini), "Soffione beaten: its seeds on the ground are gone, the minis stay")
	# indoors (no grass): the seeds never stay
	duel = await _kinder_duel("dandelion", Vector2i(20, 16), Vector2i(23, 17))
	d = duel[0]
	flower = duel[1]
	await _frames_until(func(): return flower.blows == 1, 120)
	await _frames(200)
	_check(flower.sprout_count() == 0 and d.view.get_children().filter(func(s): return s is DandelionSeed and not s.is_queued_for_deletion()).is_empty(),
		"off the grass no seed stays")
	root.get_node("Game").act = 1

func _test_playground_bucket() -> void:
	print("A8: Secchiello (shadow, leap, slam, sand castles)")
	var duel := await _playground_duel("sand_bucket", Vector2i(16, 40), Vector2i(19, 40))
	var d: Dungeon = duel[0]
	var bucket: SandBucket = duel[1]
	var f := d.fighter
	var spot := f.global_position
	var castles := func(): return d.view.get_children().filter(func(n): return n is SandCastle and not n.is_queued_for_deletion())
	await _frames_until(func(): return bucket.loop_t >= 1.2, 120)
	var hp := bucket.health
	bucket.take_damage(1)
	_check(bucket._spot.distance_to(spot) < 1.0 and not bucket.is_airborne() and bucket.health == hp - 1 and f.health == f.max_health,
		"a shadow marks where she stands; the Secchiello can still be hit")
	await _frames_until(func(): return bucket.loop_t >= 1.5, 60)
	bucket.take_damage(1)
	_check(bucket.is_airborne() and bucket.health == hp - 1 and bucket.body.position.y < -40.0, "it leaps: in the air it can't be hit")
	await _frames_until(func(): return bucket.slams == 1, 60)
	_check(f.health == f.max_health - Mob.act2_damage(SandBucket.PLACEHOLDER_SLAM_DAMAGE) and bucket.global_position.distance_to(spot) < 12.0,
		"it slams down on the spot (%d)" % (f.max_health - f.health))
	await _frames_until(func(): return bucket.loop_t >= 2.2, 60)
	var cs: Array = castles.call()
	_check(cs.size() == 1 and bucket.castle_count() == 1 and cs[0].global_position.distance_to(spot) < 12.0, "a sand castle is left on the spot")
	if cs.is_empty():
		return
	_check(bucket.global_position.distance_to(cs[0].global_position) > 40.0 and f.global_position.distance_to(spot) > 30.0
		and bucket.bubble.text == PLAYGROUND_LINES.sand_bucket, "the bucket hopped off, she was pushed away; IL MIO CASTELLO!")
	_check(cs[0] is StaticBody2D and (cs[0].collision_layer & Fighter.LAYER_WALLS) != 0, "the castle is solid")
	# she can't walk through it
	f.teleport_to(cs[0].global_position + Vector2(-60, 0))
	bucket.freeze(5.0)
	Input.action_press("fighter_right")
	await _frames(40)
	Input.action_release("fighter_right")
	_check(f.global_position.x < cs[0].global_position.x, "she can't walk through a castle")
	cs[0].take_damage(1)
	await _frames(2)
	_check(castles.call().size() == 1, "one hit does not break it")
	cs[0].take_damage(1)
	await _frames(2)
	_check(castles.call().is_empty() and bucket.castle_count() == 0, "the second hit breaks it")
	# stepping off the shadow dodges the slam
	duel = await _playground_duel("sand_bucket", Vector2i(16, 40), Vector2i(19, 40))
	d = duel[0]
	bucket = duel[1]
	f = d.fighter
	await _frames_until(func(): return bucket.loop_t >= 1.2, 120)
	f.teleport_to(f.global_position + Vector2(0, 150))
	await _frames_until(func(): return bucket.slams == 1, 80)
	_check(f.health == f.max_health, "stepping off the shadow dodges the slam")
	# never more than 3 castles per bucket
	f.teleport_to(bucket.global_position + Vector2(0, 250))
	bucket.freeze(60.0)
	for i in 5:
		bucket._on_event("aim")
		bucket._spot = bucket.global_position + Vector2(-200 + 60 * i, -90)
		bucket.global_position = bucket._spot
		bucket._on_event("slam")
		bucket._on_event("castle")
	await _frames(2)
	_check(bucket.slams == 6 and bucket.castle_count() == SandBucket.PLACEHOLDER_MAX_CASTLES, "a bucket keeps at most 3 castles (%d after 6 slams)" % bucket.castle_count())
	root.get_node("Game").act = 1

func _test_playground_rooms() -> void:
	print("A8: playground areas lock, every mob shows its bubble, clearing all 4 clears the playground")
	var d := await _load_level2()
	var f := d.fighter
	for r in Level2Data.FLOORS[0].rooms:
		if r.has("mobs"):
			d.cleared[r.id] = true
	d.go_to_floor(1, Level2Data.FLOORS[0].stairs[0].arrive)
	await _frames(2)
	f.max_health = 100000
	f.heal_full()
	var lines := KINDER_LINES.merged(PLAYGROUND_LINES)
	var rooms: Array = Level2Data.FLOORS[1].rooms.filter(func(r): return r.has("mobs"))
	_check(rooms.size() == 4 and rooms.all(func(r): return not d.view.is_locked(r.id)) and not d.is_floor_cleared(1), "start: the 4 areas are open, not cleared")
	for k in rooms.size():
		var r: Dictionary = rooms[k]
		var said := {}
		var mobs: Array = d.view.living_mobs(r.id)
		for m in mobs:
			m.bubble.spoke.connect(func(line): said[m] = line)
		f.teleport_to(FloorView.tile_center(_room_target(d.view, r)))
		await _frames(3)
		await _frames_until(func(): return mobs.all(func(m): return m.active), WAKE_FRAMES)
		_check(d.view.is_locked(r.id) and mobs.size() == 5 and mobs.all(func(m): return m.active), "%s: walking in locks it and wakes its 5 mobs" % r.name)
		await _frames(260)
		mobs = mobs.filter(func(m): return is_instance_valid(m))
		_check(mobs.size() == 5 and mobs.all(func(m): return said.get(m, "") == lines[m.mob_id]), "%s: every mob shows its bubble" % r.name)
		var extra: Mob = null
		if r.id == "orto":
			var worm: BigWorm = mobs.filter(func(m): return m is BigWorm)[0]
			worm._cut(3)
			await _frames(1)
			extra = d.view.living_mobs("orto").filter(func(m): return m is BigWorm and m != worm)[0]
		elif r.id == "prato":
			var flower: Dandelion = mobs.filter(func(m): return m is Dandelion)[0]
			extra = flower.grow_mini(flower.global_position + Vector2(40, 0))
			await _frames(1)
		if extra:
			_check(d.view.living_mobs(r.id).has(extra) and extra.room_id == r.id and extra.active, "%s: a mob born in the fight joins the area's mobs" % r.name)
			for m in d.view.living_mobs(r.id):
				if m != extra:
					m.execute()
			await _frames(2)
			_check(not d.cleared.has(r.id) and d.view.is_locked(r.id), "%s: it stays locked while that one lives" % r.name)
		for m in d.view.living_mobs(r.id):
			m.execute()
		await _frames(4)
		_check(d.cleared.has(r.id) and not d.view.is_locked(r.id) and not f.rooted and not f.silenced, "%s cleared: the way out opens, she is free" % r.name)
	_check(d.is_floor_cleared(1), "all 4 areas beaten: the playground is cleared")
	root.get_node("Game").act = 1

func _test_act2_start() -> void:
	print("Act II start: Bimba, Pastellone in slot 1, scissors pop-up, crayon combo")
	await _load_level()
	var game = root.get_node("Game")
	var sfx = root.get_node("Sfx")
	var f1 = _main.fighter
	_check(game.act == 1 and f1.hero == "pigtails" and f1.weapon == "scissors" and f1.backpack.is_empty() and not f1.has_crayon(),
		"Act I: Pigtails, scissors in hand")
	var act1_main := _main
	_main.go_to_act(2, true)
	await _frames_until(func(): return current_scene != null and current_scene.scene_file_path == "res://scenes/level_2.tscn", 200)
	_main = current_scene
	act1_main.queue_free()                       # the test added it by hand, so the scene change left it running
	if _main == null or _main.scene_file_path != "res://scenes/level_2.tscn":
		_check(false, "level 2 loads")
		return
	await _frames(3)
	var f = _main.fighter
	_check(game.act == 2 and f.hero == "bimba" and f.sprite.texture.resource_path.contains("/hero/bimba/"), "Act II: the Bimba sprite")
	for set_id in ["idle", "walk", "attack"]:
		var s: Dictionary = f._hero_frames.get(set_id, {})
		_check(not s.is_empty() and s.frames.size() > 0 and s.frames.all(func(t): return t != null), "Bimba %s frames load" % set_id)
	_check(f.weapon == "pastellone" and f.backpack.is_empty() and f.weapon_action("pastellone") == "fighter_attack_1"
		and f.weapon_action("scissors") == "", "in hand (Square) = Pastellone, the scissors are gone")
	_check(f.collision_mask == (Fighter.LAYER_WALLS | Fighter.LAYER_LOW) and f.max_health == Fighter.PLACEHOLDER_MAX_HEALTH, "collision and stats unchanged")
	# the pop-up
	var popup = _main.get_node_or_null("ScissorsPopup")
	_check(popup != null, "the scissors pop-up opens at the very start")
	if popup == null:
		return
	_check(not _main.progress().has("intro"), "an online rejoin does not show it again")
	var at: Vector2 = f.global_position
	Input.action_press("fighter_right")
	await _frames(10)
	Input.action_release("fighter_right")
	_check(f.global_position == at, "the game waits under the pop-up")
	_check(not popup.can_close() and not popup.ask_close(), "a button does nothing before the second line is shown")
	var n := await _frames_until(func(): return popup.can_close())
	_check(n <= 80, "then 'Prendi questo invece.' and the Pastellone appear")
	await _frames(120)
	_check(is_instance_valid(popup) and _main.has_node("ScissorsPopup"), "no timer: it waits for a button")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_H
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(3)
	_check(not _main.has_node("ScissorsPopup"), "any button closes it")
	at = f.global_position
	Input.action_press("fighter_right")
	await _frames(10)
	Input.action_release("fighter_right")
	_check(f.global_position.x > at.x + 10.0 and f.hero_anim == "walk", "the game goes on: she walks")
	await _frames(5)
	# crayon combo: swipe, swipe, scarabocchio
	var c: Vector2 = f.global_position
	f.facing = Vector2.RIGHT
	var front := _enemy_at(c + Vector2(45, 0))
	var behind := _enemy_at(c + Vector2(-60, 0))
	var mob := FloorView.make_mob("goblin_judges")
	_main.get_node("Dungeon").view.add_child(mob)
	mob.global_position = c + Vector2(40, 10)
	var mob_at: Vector2 = mob.global_position
	var mob_hp: float = mob.health
	game.reset()
	sfx.played.clear()
	await _press("fighter_attack_1")
	_check(f.combo_step == 1 and front.hits == 1 and behind.hits == 0, "swipe 1 hits in front only")
	_check(is_equal_approx(front.damage_taken, f.attack_damage - Fighter.PLACEHOLDER_ATTACK_DAMAGE + Fighter.PLACEHOLDER_CRAYON_DAMAGE)
		and is_equal_approx(mob.health, mob_hp - front.damage_taken), "it deals the Pastellone's damage")
	_check(mob.global_position.distance_to(c) > mob_at.distance_to(c) + Fighter.PLACEHOLDER_CRAYON_PUSH * 0.5, "and shoves the mob away")
	var trails: Array = f.get_children().filter(func(t): return t is CutTrail)
	_check(trails.size() == 1 and trails[0].crayon, "the swipe leaves a red scribble")
	_check("scribble" in sfx.played and not "snip" in sfx.played, "it sounds like a crayon, not scissors (%s)" % [sfx.played])
	await _frames(10)
	await _press("fighter_attack_1")
	_check(f.combo_step == 2 and front.hits == 2, "swipe 2 continues the combo")
	await _frames(10)
	await _press("fighter_attack_1")
	_check(f.combo_step == 3 and front.hits == 3 and behind.hits == 1, "third press = Scarabocchio spin, hits all around")
	_check(game.mana == game.MAX_MANA - 2 * Fighter.PLACEHOLDER_HIT_MANA - Fighter.PLACEHOLDER_SPIN_MANA, "same mana as the scissor combo (mana=%.1f)" % game.mana)
	var ring: Array = f.get_children().filter(func(t): return t is CutTrail and t.kind == CutTrail.Kind.SPIN)
	_check(ring.size() == 1 and ring[0].crayon and ring[0].life == CutTrail.PLACEHOLDER_SCRIBBLE_RING_LIFE and ring[0].life > CutTrail.LIFE,
		"the spin leaves a scribble ring that fades slowly")
	await _load_level()
	_check(game.act == 1 and _main.fighter.hero == "pigtails" and _main.fighter.weapon == "scissors" and not _main.has_node("ScissorsPopup"),
		"back in Act I: Pigtails with the scissors, no pop-up")

func _test_front_door() -> void:
	print("front door: shut while the Book Golem lives, opens after; outside the university")
	var shut := _floor_view(0)
	_check(shut.doors.size() == 1 and not shut.doors[0].is_open, "a fresh ground floor has its front door shut")
	shut.free()
	var d := await _load_level()
	var f := d.fighter
	f.damage_reduction = 99
	for fi in [1, 2]:
		for r in LevelData.FLOORS[fi].rooms:
			d.cleared[r.id] = true
	d.go_to_floor(0, LevelData.FLOORS[0].start)
	await _frames(2)
	var door = d.view.doors[0]
	var out: Dictionary = LevelData.FLOORS[0].stairs.filter(func(s): return s.dir == "out")[0]
	_check(door.rect == Rect2i(26, 30, 4, 1) and not d.view.floor_tiles.has(Vector2i(25, 30)) and d.view.floor_tiles.has(Vector2i(28, 29)), "double door in the middle of the hall's bottom wall")
	_check(not door.is_open and not door.bubble.is_showing(), "shut and quiet with the golem alive (Law and History cleared)")
	var door_top := FloorView.px(door.rect).position.y
	# walking into it: bubble, pushed back, still inside
	f.teleport_to(FloorView.tile_center(Vector2i(28, 28)))
	await _frames(1)
	Input.action_press("fighter_down")
	var deepest := 0.0
	for i in 40:
		await physics_frame
		deepest = maxf(deepest, f.global_position.y)
	Input.action_release("fighter_down")
	_check(door.bubble.is_showing() and door.bubble.text == "Non sei pronta per uscire.", "walking into it -> 'Non sei pronta per uscire.'")
	_check(deepest <= door_top - Fighter.RADIUS + 1.0 and d.floor_index == 0, "the door stays shut: she never gets through")
	await _frames(26)
	_check(f.global_position.y < door_top - Fighter.RADIUS - FrontDoor.PLACEHOLDER_TOUCH_MARGIN, "she is pushed back from the door (%.0f px)" % (door_top - f.global_position.y))
	await _frames(int(FrontDoor.PLACEHOLDER_BUBBLE_TIME * 60) + 5)
	_check(not door.bubble.is_showing(), "the bubble closes after 2 s")
	# interact next to it: bubble, no push
	f.teleport_to(FloorView.tile_center(Vector2i(28, 28)))
	await _frames(1)
	var before := f.global_position
	await _press("fighter_interact")
	_check(door.bubble.is_showing() and f.global_position.distance_to(before) < 1.0, "interact next to it -> the same bubble, no push")
	# debug kill of the golem
	var opened := [0]
	door.opened.connect(func(): opened[0] += 1)
	var aud: Dictionary = LevelData.FLOORS[0].rooms[0]
	await _walk(d, _room_target(d.view, aud), {})
	var golem: Mob = d.view.living_mobs("auditorium")[0]
	golem.take_fire_damage(99)
	await _frames(int(BookGolem.DEATH_TIME * 60) + 4)
	_check(d.cleared.has("auditorium") and door.is_open and opened[0] == 1, "the golem dies -> the door opens")
	_check(not door.bubble.is_showing(), "the open door says nothing")
	var ok := await _walk(d, out.rect.get_center(), {})
	_check(ok and d.floor_index == 3 and LevelData.FLOORS[3].name == "Fuori dall'Università", "walking through it leads outside the university")
	_check(FloorView.tile_at(f.global_position) == out.arrive and out.arrive == Vector2i(20, 3), "arrives at the top of the steps")
	var steps: Rect2i = LevelData.FLOORS[3].steps[0]
	_check(steps.position.y > out.arrive.y and d.view.floor_tiles.has(steps.position), "the steps lead down from there")
	var kinds: Array = LevelData.FLOORS[3].rooms[0].obstacles.map(func(o): return o[0])
	_check(kinds.count("lamp") == 2 and kinds.count("bench") == 1 and LevelData.FLOORS[3].gates.size() == 1, "two lamp posts, a bench, a gate")
	_check(d.view.mobs_by_room.is_empty() and d.view.piles.is_empty(), "no mobs, no loot outside")
	_check(d.view.doors.size() == 1 and d.view.doors[0].is_open, "the door behind her stays open")
	var yard: Dictionary = LevelData.FLOORS[3].rooms[0]
	ok = await _walk(d, _room_target(d.view, yard), {})
	_check(ok and d.room_at(f.global_position) == "outside", "walked down the steps into the yard")
	var back: Dictionary = LevelData.FLOORS[3].stairs[0]
	await _walk(d, back.rect.get_center(), {})
	_check(d.floor_index == 0 and FloorView.tile_at(f.global_position) == back.arrive, "the door leads back into the hall")
	_check(d.view.doors[0].is_open, "the front door is still open from inside")

func _test_boss_clones() -> void:
	print("Book Golem: clones, teleport between them, phase 2")
	var c := await _cards(["panino", "rage", "shield"])
	var f: Fighter = c.f
	f.damage_reduction = 99
	var g: BookGolem = await _mob_in_arena("book_golem", f.global_position + Vector2(300, 0), f)
	g.active = false                      # holds him still: the test drives his moves
	var made := g.summon_clones()
	_check(made.size() == BookGolem.PLACEHOLDER_CLONES and made.all(func(k): return k is GolemClone and k.is_in_group("enemies") and k.active), "Clones: 2 paper copies appear and wake")
	_check(made.all(func(k): return k.global_position.distance_to(g.global_position) > 100.0), "they appear around him, not on him")
	_check(g.summon_clones().is_empty(), "no more than 2 at once")
	var k0: GolemClone = made[0]
	var ball := k0.fire()
	_check(ball is GolemFireball and ball.caster == k0 and ball.element == "fire", "a clone casts a (slower) fireball")
	k0.take_damage(1)
	_check(k0.popped and not k0.is_in_group("enemies") and g.living_clones().size() == 1, "one hit pops a clone")
	await _frames(int(GolemClone.POP_TIME * 60) + 4)
	_check(not is_instance_valid(k0), "the popped clone is gone")
	var k1: GolemClone = g.living_clones()[0]
	var back := k1.fire()
	back.take_damage(1)
	await _frames(40)
	_check(not is_instance_valid(k1) or k1.popped, "a fireball sent back at a clone pops it")
	# Teleport: he vanishes, comes back in a clone's place, the clone takes his.
	g.summon_clones()
	await _frames(2)
	var k2: GolemClone = g.living_clones()[0]
	var p_golem := g.global_position
	var p_clone := k2.global_position
	var spots := {}                       # he picks any living clone at random: remember where each stood
	for k in g.living_clones():
		spots[k] = k.global_position
	g.active = true
	g._start_teleport()
	await _frames(2)
	var hp0 := g.hp
	g.take_damage(10)
	_check(not g.can_be_hit() and g.hp == hp0, "can't be hit while vanished into pages")
	await _frames(int(BookGolem.PLACEHOLDER_TELEPORT_TIME * 60) + 2)
	for k in spots:
		if is_instance_valid(k) and k.home.distance_to(p_golem) < 1.0:
			k2 = k
			p_clone = spots[k]
	_check(g.teleports == 1 and g.global_position.distance_to(p_clone) < GolemClone.PLACEHOLDER_DRIFT * 2.5 and k2.home.distance_to(p_golem) < 1.0, "comes back where the clone was, the clone takes his place")
	await _frames(int(BookGolem.PLACEHOLDER_TELEPORT_TIME * 60) + 2)
	_check(g.state == "hover" and g.can_be_hit(), "back in the fight")
	# Escape: the fighter stays right next to him while a clone is up -> he teleports away.
	f.teleport_to(g.global_position + Vector2(-60, 0))
	g.state_t = 0.0
	var frames := 0
	while g.teleports < 2 and frames < 120:
		f.teleport_to(g.global_position + Vector2(-60, 0))
		await physics_frame
		frames += 1
	_check(g.teleports == 2, "standing too close makes him teleport away (%d frames)" % frames)
	# Phase 2 at half health.
	await _frames(int(BookGolem.PLACEHOLDER_TELEPORT_TIME * 120) + 4)
	g.active = false
	g.hp = g.max_health * BookGolem.PLACEHOLDER_PHASE2_AT + 0.5
	g.health = ceili(g.hp)
	g.active = true
	g.take_damage(2)
	_check(g.phase == 2 and g.living_clones().size() == BookGolem.PLACEHOLDER_PHASE2_CLONES, "phase 2 at half health: up to 3 clones at once")
	_check(g.spell_gap < BookGolem.PLACEHOLDER_SPELL_GAP and g.cast_fireballs(g.fireball_count).size() == 5 and g.rune_count == 5, "phase 2: faster spells, 5 fireballs, 5 runes")
	g.queue_free()
	for k in g.clones:
		if is_instance_valid(k):
			k.queue_free()

# ---------- online (Net lockstep, fake partner) ----------

## Autoloads by node: this script compiles before they exist.
var net: Node:
	get: return root.get_node("Net")
var input_setup: Node:
	get: return root.get_node("InputSetup")

var _links := []      # fake links Net made while reconnecting (newest last)

func _start_online(role: String, host_side := true, the_seed := 77, held := false):
	_links.clear()
	net.link_factory = func():     # never a real connection in tests
		var l = load("res://tests/fake_link.gd").new()
		l.connected = false
		_links.append(l)
		return l
	var fake = load("res://tests/fake_link.gd").new()
	fake.hold = held             # partner still loading: no answers yet
	net.start_with_link(fake, host_side, role, the_seed)
	await _load_level()
	net.code = "TEST"
	current_scene = _main      # so a rejoin's scene change replaces it
	return fake

## After Net restarted the game scene (rejoin): the new level is the current scene.
func _after_rejoin() -> void:
	await _frames(10)
	_main = current_scene

func _test_online_lockstep() -> void:
	print("online lockstep")
	var fake = await _start_online(net.ROLE_FIGHTER)
	var f: Fighter = _main.get_node("Fighter")
	_check(net.running, "level joins the online session")
	await _frames(26)
	_check(net.tick >= 15, "ticks run while the partner answers (tick %d)" % net.tick)
	fake.hold = true
	await _frames(net.PLACEHOLDER_INPUT_DELAY + 2)    # use up the answers already here
	var t: int = net.tick
	var p := f.global_position
	Input.action_press("fighter_right")
	await _frames(26)
	_check(net.tick == t and paused, "waits while the partner's input is missing")
	_check(f.global_position == p, "fighter does not move while waiting")
	fake.release()
	fake.hold = false
	await _frames(26)
	Input.action_release("fighter_right")
	_check(not paused and net.tick > t + 10, "goes on when the input arrives")
	_check(f.global_position.x > p.x + 50, "fighter player's input moves the fighter (%.0f px)" % (f.global_position.x - p.x))
	var hp := f.health
	fake.next_cmds = [{"debug": "hurt"}]
	await _frames(net.PLACEHOLDER_INPUT_DELAY + 4)
	_check(f.health == hp - 3, "partner's command runs on this game (HP %d -> %d)" % [hp, f.health])
	net._reset_session()

## M8 controls online: weapon slot 2 (held to charge), ability button 1, and buying a card as a command.
func _test_online_slot_buttons() -> void:
	print("online: attack button, ability buttons, buying a card")
	await _start_online(net.ROLE_FIGHTER)
	var f: Fighter = _main.get_node("Fighter")
	CardLibrary.apply("palline_carta", {"fighter": f})
	CardLibrary.apply("rotolata", {"fighter": f})
	var gun: PaperBallGun = f.get_node("PaperBallGun")
	var balls := []
	gun.shot.connect(func(b): balls.append(b))
	Input.action_press("fighter_attack_1")
	await _frames(70)
	_check(gun.charging and gun.charge > 0.5 and balls.is_empty(), "holding the attack button charges online (%.2f)" % gun.charge)
	Input.action_release("fighter_attack_1")
	await _frames(net.PLACEHOLDER_INPUT_DELAY + 3)
	_check(balls.size() == 1, "release shoots")
	Input.action_press("fighter_ability_1")
	await physics_frame
	Input.action_release("fighter_ability_1")
	var rolled := false
	for i in net.PLACEHOLDER_INPUT_DELAY + 6:
		await physics_frame
		rolled = rolled or f.is_rolling()
	_check(rolled, "ability button 1 rolls online")
	net._reset_session()
	await _start_online(net.ROLE_CARDS, false)
	var deck = _main.deck
	var n: int = deck.hand.size()
	_main.hand_ui.buy_draw()
	_check(deck.hand.size() == n, "buying a card is sent, not run at once")
	await _frames(net.PLACEHOLDER_INPUT_DELAY + 3)
	_check(deck.hand.size() == n + 1, "the card arrives %d ticks later" % net.PLACEHOLDER_INPUT_DELAY)
	net._reset_session()

func _test_online_cards() -> void:
	print("online card player")
	var fake = await _start_online(net.ROLE_CARDS, false)
	var f: Fighter = _main.get_node("Fighter")
	var p := f.global_position
	Input.action_press("fighter_right")
	await _frames(26)
	Input.action_release("fighter_right")
	_check(f.global_position == p, "card player's keyboard does not move the fighter")
	var deck = _main.deck
	deck.hand.assign(["shield", "rage"])
	var hand_ui = _main.hand_ui
	var res = hand_ui.try_play(0, {})
	_check(res == 0 and deck.hand.size() == 2, "a play is sent, not run at once")
	var t: int = net.tick
	while net.tick < t + net.PLACEHOLDER_INPUT_DELAY + 1:
		await physics_frame
	_check(deck.played.has("shield") and f.shield > 0, "the play runs %d ticks later on this game" % net.PLACEHOLDER_INPUT_DELAY)
	# a play from the partner whose card moved in the hand still finds it
	deck.hand.assign(["panino", "rage"])
	fake.next_cmds = [{"play": 0, "id": "rage"}]
	await _frames(net.PLACEHOLDER_INPUT_DELAY + 4)
	_check(deck.played.has("rage") and not deck.hand.has("rage"), "partner's play finds its card by name")
	# the input delay follows the connection: up at once on a slow ping, down one tick per good ping
	net._adapt_delay(300)
	_check(net.input_delay == 10, "a 300 ms ping raises the input delay to 10 ticks (now %d)" % net.input_delay)
	net._adapt_delay(2000)
	_check(net.input_delay == 10, "one slow ping alone does not raise it")
	net._adapt_delay(2000)
	_check(net.input_delay == net.PLACEHOLDER_MAX_INPUT_DELAY, "a huge ping stops at the max delay")
	for i in 7:
		net._adapt_delay(10)
	_check(net.input_delay == net.PLACEHOLDER_MAX_INPUT_DELAY - 1, "stays up while two slow pings are among the last 8, then lowers one tick")
	for i in 20:
		net._adapt_delay(10)
	_check(net.input_delay == net.PLACEHOLDER_INPUT_DELAY, "never below the minimum delay")
	net._reset_session()
	_check(net.input_delay == net.PLACEHOLDER_INPUT_DELAY, "a new session starts at the minimum delay")
	# a real wait for the partner (not a ping reading) widens the delay and stops it shrinking for a while
	net._reset_session()
	net._widen_after_stall()
	_check(net.input_delay == net.PLACEHOLDER_INPUT_DELAY + 1, "a stall adds one tick of delay")
	for i in 10:
		net._adapt_delay(10)
	_check(net.input_delay == net.PLACEHOLDER_INPUT_DELAY + 1, "the delay does not shrink right after a stall")
	for i in 20:
		net._widen_after_stall()
	_check(net.input_delay == net.PLACEHOLDER_INPUT_DELAY + net.MAX_EXTRA, "waits never push it to the maximum")
	net._extra_delay = 1
	net.input_delay = net.PLACEHOLDER_INPUT_DELAY + 1
	net._no_shrink_until = 0
	net._adapt_delay(10)
	_check(net.input_delay == net.PLACEHOLDER_INPUT_DELAY, "after the hold it shrinks again")
	net._last_frame_ms = 1000
	net._note_freeze(1016)
	_check(not net._froze, "a normal frame is not a freeze")
	net._note_freeze(1300)
	net._note_freeze(1300)
	_check(net._froze, "a window that stood still is noticed, for every tick of that frame")
	net._note_freeze(1316)
	_check(not net._froze, "and pings count again on the next frame")
	var ice: Dictionary = NetLink.ice_config('{"iceServers": [{"urls": ["turn:example.test:3478"], "username": "u", "credential": "c"}]}')
	_check(ice.iceServers.size() == 2 and str(ice.iceServers[1]["urls"]).contains("turn:"), "the relay pass is used for strict networks")
	_check(NetLink.ice_config("none").iceServers.size() == 1, "without a relay pass the direct way is still tried")

## Same seed and same inputs = same game (what keeps two screens together).
func _online_run(the_seed: int) -> Array:
	await _start_online(net.ROLE_FIGHTER, true, the_seed)
	var hand: Array = _main.deck.hand.duplicate()
	for i in 150:
		var a := "fighter_right" if (i / 40) % 2 == 0 else "fighter_down"
		Input.action_press(a)
		if i % 25 == 0:
			Input.action_press("fighter_attack_1")
		await physics_frame
		Input.action_release(a)
		Input.action_release("fighter_attack_1")
	var out := [hand, _main.state_hash(), net.tick]
	net._reset_session()
	return out

func _test_online_same_game() -> void:
	print("online: same seed + inputs = same game")
	var a := await _online_run(4242)
	var b := await _online_run(4242)
	var c := await _online_run(999)
	_check(a[0] == b[0], "same seed deals the same hand")
	_check(a[0] != c[0], "another seed deals another hand")
	_check(a[2] == b[2] and a[1] == b[1], "same state after 150 ticks (tick %d)" % a[2])

func _test_online_resync_and_leave() -> void:
	print("online: resync and partner leaving")
	var fake = await _start_online(net.ROLE_CARDS, false)
	var f: Fighter = _main.get_node("Fighter")
	await _frames(5)
	var spot := f.global_position + Vector2(40, 0)
	var next: int = (net.tick / net.HASH_EVERY + 1) * net.HASH_EVERY
	fake.push([&"H", next, 12345])
	var at := -1                                     # the tick the guest asked the repair for
	for i in net.HASH_EVERY + 10:
		await physics_frame
		for t in net._local:
			if net._local[t][4].any(func(c): return c.has("repair")):
				at = t
	_check(net.desyncs == 1 and at > 0 and net.tick == at and paused, "a different state is noticed; the game stops at the repair's tick for the host's state")
	var st: Dictionary = _main.full_state()
	st.fighter.position += spot - f.global_position
	st.fighter.health = 3
	st.game.mana = 7.0
	st.deck.hand = ["rage", "panino"]
	st.deck.hand_state = []
	st.freeze = 0
	st.carried = 0
	st.seeds = 0
	fake.push([&"Z", at, bytes_to_var(var_to_bytes(st))])
	await _frames(3)
	_check(net.corrections == 1 and net.tick > at and not paused, "the host's state came: the game goes on")
	_check(f.global_position.distance_to(spot) < 2.0 and f.health == 3 and absf(Game_mana() - 7.0) < 0.1, "guest takes the host's fighter and mana")
	_check(Array(_main.deck.hand) == ["rage", "panino"], "and the host's hand")
	fake.push([&"B"])
	await _frames(3)
	_check(net.partner_left and paused, "partner leaving stops the game")
	var lbl: Label = net._wait_label
	_check(lbl.visible and lbl.text.contains("rejoin with code TEST") and net._menu_button.visible, "says so with the code and a menu button")
	net._reset_session()
	_check(not paused and not net.online, "leaving the session unpauses")
	input_setup.any_pad_for("cards_")
	input_setup.build()
	var devs := InputMap.action_get_events("cards_play").filter(func(e): return e is InputEventJoypadButton).map(func(e): return e.device)
	_check(devs == [input_setup.CARDS_PAD], "local controls come back after online")

func Game_mana() -> float:
	return root.get_node("Game").mana

## What used to differ on the two screens: mouse aim, hit stop, shredding, mobs dead on one side only.
func _test_online_shared_fight() -> void:
	print("online: aim, hit stop, shred and mobs are shared")
	var fake = await _start_online(net.ROLE_CARDS, true)
	var f: Fighter = _main.get_node("Fighter")
	f.aim_with_mouse = true                          # this (card player's) mouse must not count
	await _frames(3)
	_check(net.fighter_aim() == Vector2.ZERO, "the card player's own mouse never aims the fighter")
	net._cur_aim = net.AIM_STEPS / 4
	f.aim()
	_check(f.facing.distance_to(Vector2.DOWN) < 0.01, "she faces where the fighter player's mouse points")
	var feel = root.get_node("Feel")
	feel.enabled = true
	var t0: int = net.tick
	feel.hit(0.05, 0.0)
	await physics_frame
	_check(paused and Engine.time_scale == 1.0, "online hit stop stops the game instead of slowing time")
	await _frames(4)
	_check(not paused and net.tick >= t0 + 4, "for 3 ticks, and the ticks keep running")
	feel.enabled = false
	feel.reset()
	var n: int = _main.deck.hand.size()
	_main.hand_ui.shred_hand()
	_check(_main.deck.hand.size() == n, "shredding is sent, not done at once")
	await _frames(net.PLACEHOLDER_INPUT_DELAY + 3)
	_check(_main.deck.hand.is_empty(), "then both games shred")
	var d = _main.get_node_or_null("Dungeon")
	if d:
		d.go_to_floor(1, d.arrival_tile(1))
		await _frames(2)
		var before: int = _main._enemies().size()
		var st: Dictionary = bytes_to_var(var_to_bytes(_main.full_state()))
		var host_hash: int = _main.state_hash()
		var gone: Mob = _main._enemies()[0]
		gone.execute()                               # dead here, alive on the host
		await _frames(2)
		_check(_main._enemies().size() == before - 1, "a mob is missing here")
		_main.apply_full_state(st)
		_check(_main._enemies().size() == before, "the repair brings it back")
		_check(_main.state_hash() == host_hash, "and the two games are exactly the same again, mob order too")
		await _frames(2)
		st.mobs.remove_at(0)                         # dead on the host, alive here
		_main.apply_full_state(st)
		await _frames(2)
		_check(_main._enemies().size() == before - 1, "a mob dead on the host dies here too")
	net._reset_session()

## Host crashes: the guest takes the room code (becomes host), the partner rejoins, both restart
## from the guest's progress; the fight in the room resets.
func _test_online_host_migration() -> void:
	print("online: host gone -> guest takes the room, partner rejoins")
	var fake = await _start_online(net.ROLE_CARDS, false)
	var d: Dungeon = _main.get_node("Dungeon")
	await _frames(5)
	var room_id: String = LevelData.FLOORS[1].rooms[0].id
	d.cleared[room_id] = true
	d.go_to_floor(1, d.arrival_tile(1))
	var f: Fighter = d.fighter
	f.attack_damage += 7
	f.take_damage(5)
	CardLibrary.apply("palla_ombra", {"fighter": f})
	f.equip("weapon", "gummy_sword")
	_main.deck.hand.assign(["rage", "shield", "panino"])
	root.get_node("Game").add_mana(-4)
	await _frames(3)
	_check(net._code_label.visible and net._code_label.text == "ROOM TEST", "room code shown on top")
	fake.lost = true
	await _frames(3)
	_check(net.partner_left and paused, "host gone: the game waits")
	_check(net._wait_label.text.contains("rejoin with code TEST"), "tells the code to rejoin with")
	_check(_links.size() == 1 and _links[0].how == "open", "guest takes the room code (host migration)")
	await _frames(200)
	_check(_links.size() == 1 and paused, "keeps waiting while nobody comes")
	_links[0].connected = true
	await _frames(2)
	var r: Array = _links[0].sent.filter(func(m): return m[0] == &"R")
	_check(r.size() == 1 and r[0][2] == net.ROLE_FIGHTER and net.is_host, "partner rejoins: is the new host, sends progress, partner is Fighter")
	await _after_rejoin()
	_check(net.running and not paused and net.tick > 3 and net.role == net.ROLE_CARDS, "both games go on (tick %d)" % net.tick)
	var now: Dictionary = _main.progress()
	var sent: Dictionary = r[0][3]
	var same := true
	for k in sent:
		if str(sent[k]) != str(now[k]):
			same = false
			print("    differs: %s %s -> %s" % [k, sent[k], now[k]])
	_check(same, "progress kept (floor, cleared rooms, stats, sword, Palla ombra, hand, mana)")
	d = _main.get_node("Dungeon")
	_check(d.floor_index == 1 and d.cleared.has(room_id), "same floor and cleared room")
	_check(d.fighter.global_position.distance_to(FloorView.tile_center(d.arrival_tile(1))) < 5.0, "fighter back at the floor's arrival point")
	_check(d.fighter.has_node("PallaOmbra") and d.fighter.equipment.get("weapon") == "gummy_sword", "ability and weapon back")
	net._reset_session()

## Lag-out with both games alive: the partner got the code first, so this game joins them and takes their progress.
func _test_online_rejoin_as_guest() -> void:
	print("online: partner holds the room -> join them, take their progress")
	var fake = await _start_online(net.ROLE_FIGHTER, true)
	var p: Dictionary = _main.progress()
	fake.push([&"B"])
	await _frames(3)
	_check(net.partner_left and _links.size() == 1 and _links[0].how == "open", "partner gone: tries to take the room code")
	_links[0].taken = true
	_links[0].lost = true
	await _frames(2)
	_check(_links.size() == 2 and _links[1].how == "join", "code taken by the partner: joins them")
	_links[1].connected = true
	p.floor = 2
	p.damage = 99
	p.hand = ["panino", "rage"]
	_links[1].push([&"R", 555, net.ROLE_FIGHTER, p])
	await _after_rejoin()
	var now: Dictionary = _main.progress()
	_check(not net.is_host and net.role == net.ROLE_FIGHTER and net.running and not net.partner_left, "now guest, still the Fighter, playing")
	_check(now.floor == 2 and now.damage == 99 and now.hand == ["panino", "rage"], "took the host's progress")
	net._reset_session()

## A fresh page (after a crash) joins from the menu and lands in the running game.
func _test_online_rejoin_from_menu() -> void:
	print("online: crashed player rejoins from the menu")
	await _start_online(net.ROLE_FIGHTER, true)
	var p: Dictionary = _main.progress()
	net._reset_session()
	net.join("TEST")
	_check(_links.size() == 1 and _links[0].how == "join", "menu join uses the room code")
	_links[0].connected = true
	p.floor = 1
	_links[0].push([&"R", 99, net.ROLE_CARDS, p])
	await _after_rejoin()
	_check(net.running and net.role == net.ROLE_CARDS and _main.progress().floor == 1, "in the game as Cards, on the host's floor")
	net._reset_session()

## O6 start lobby: menu with fake links; only the first link connects by itself (reopened rooms wait).
func _lobby_menu() -> Node:
	if is_instance_valid(_main):      # the level an earlier lobby started must not keep running
		_main.queue_free()
		_main = null
		await process_frame
	_links.clear()
	net.link_factory = func():
		var l = load("res://tests/fake_link.gd").new()
		l.connected = _links.is_empty()
		_links.append(l)
		return l
	var m: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	current_scene = m
	await _frames(2)
	return m

func _sent_types(l) -> Array:
	return l.sent.map(func(s): return s[0])

func _test_online_lobby() -> void:
	print("online: start lobby (O6)")
	# host: partner connects -> lobby, nothing loads until Start
	var m = await _lobby_menu()
	m._host(net.ROLE_FIGHTER)
	await _frames(30)
	var l = _links[0]
	_check(net.lobby_partner and _sent_types(l).has(&"L"), "host sees the partner and tells them their role")
	_check(l.sent.filter(func(s): return s[0] == &"L")[0][1] == net.ROLE_CARDS, "guest gets the other role")
	_check(m._lobby_box.visible and not m._main_box.visible and m._start.visible and not m._lobby_wait.visible,
		"host lobby: both roles, Start shown")
	_check(m._lobby_roles.text.contains("Fighter: you") and m._lobby_roles.text.contains("Card player: your friend"),
		"roles shown (%s)" % m._lobby_roles.text.replace("\n", " / "))
	_check(not net.running and not net._started and current_scene == m, "nothing loads before Start")
	# guest leaves the lobby -> host back to waiting on the same code
	l.push([&"B"])
	await _frames(3)
	_check(_links.size() == 2 and _links[1].how == "open" and not net.lobby_partner, "guest left: room opened again")
	_check(not m._lobby_box.visible and m._main_box.visible and m._cancel.visible, "host back on the waiting screen")
	_links[1].status_changed.emit("Room open")
	_check(m._status.text.begins_with("Waiting for a player"), "says Waiting for a player (%s)" % m._status.text)
	_links[1].connected = true
	await _frames(3)
	_check(net.lobby_partner and m._lobby_box.visible, "a new player joins the lobby")
	_links[1].lost = true            # guest closed the page without saying goodbye
	await _frames(3)
	_check(_links.size() == 3 and _links[2].how == "open" and not net.lobby_partner, "guest dropped: room opened again")
	_links[2].connected = true
	await _frames(3)
	# Start -> both into the game at tick 0
	net.start_game()
	var s: Array = _links[2].sent.filter(func(x): return x[0] == &"S")
	_check(s.size() == 1 and s[0][2] == net.ROLE_CARDS, "Start sends the seed and the guest's role")
	await _frames(10)
	_main = current_scene
	_check(net.running and _main != m and _main.has_node("Dungeon"), "Start loads the level")
	_check(net.tick > 0 and net.tick <= 10, "lockstep starts at tick 0 (now %d)" % net.tick)
	net._reset_session()
	# guest: role from the host, waits for Start, Start from the host loads the level
	m = await _lobby_menu()
	m._code_edit.text = "ABCD"
	m._join()
	await _frames(5)
	_check(not net.lobby_partner and not m._lobby_box.visible, "guest: no lobby before the host says hello")
	_links[0].push([&"L", net.ROLE_CARDS])
	await _frames(3)
	_check(net.lobby_partner and net.role == net.ROLE_CARDS and m._lobby_box.visible and m._lobby_wait.visible
		and not m._start.visible, "guest lobby: Waiting for host to start, no Start button")
	_check(m._lobby_roles.text.contains("Card player: you"), "guest sees their role (%s)" % m._lobby_roles.text.replace("\n", " / "))
	net.start_game()
	await _frames(5)
	_check(not net.running and current_scene == m and not _sent_types(_links[0]).has(&"S"), "guest can't start")
	_links[0].push([&"S", 321, net.ROLE_CARDS])
	await _frames(10)
	_main = current_scene
	_check(net.running and net.game_seed == 321 and _main.has_node("Dungeon"), "host's Start loads the guest's level")
	net._reset_session()
	# host leaves the lobby -> guest back to the menu with a reason
	m = await _lobby_menu()
	m._code_edit.text = "ABCD"
	m._join()
	_links[0].push([&"L", net.ROLE_FIGHTER])
	await _frames(3)
	_links[0].push([&"B"])
	await _frames(3)
	_check(net.link == null and not net.lobby_partner and m._main_box.visible and not m._lobby_box.visible,
		"host left: guest back on the menu")
	_check(m._status.text == "The host closed the room" and not m._cancel.visible, "says why (%s)" % m._status.text)
	m.queue_free()

func _test_menu_scene() -> void:
	print("menu")
	_check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/menu.tscn", "game starts on the menu")
	var m: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	_check(m._buttons.size() == 9, "local, solo x2, host x2, join, options, quit, cancel buttons")
	m.queue_free()
	_check(NetLink.clean_code(" k7q-f ") == "K7QF" and NetLink.random_code().length() == 4, "room codes")

## A real fight (mobs moving, attacking, dying) also plays out the same with the same inputs.
func _online_fight_run(the_seed: int) -> Array:
	await _start_online(net.ROLE_FIGHTER, true, the_seed)
	var d: Dungeon = _main.get_node("Dungeon")
	d.go_to_floor(1, LevelData.FLOORS[0].stairs.filter(func(s): return s.to == 1)[0].arrive)
	await _frames(2)
	var r: Dictionary = LevelData.FLOORS[1].rooms[0]
	await _walk(d, _room_target(d.view, r), {})
	var hp_start: int = d.fighter.health
	var mob_hp_start := d.view.living_mobs(r.id).map(func(m): return m.health)
	for i in 300:
		var dirs := ["fighter_up", "fighter_right", "fighter_down", "fighter_left"]
		var a: String = dirs[(i / 30) % 4]
		Input.action_press(a)
		if i % 8 == 0:
			Input.action_press("fighter_attack_1")
		await physics_frame
		Input.action_release(a)
		Input.action_release("fighter_attack_1")
	var mobs := d.view.living_mobs(r.id).map(func(m): return [m.global_position, m.health])
	var out := [_main.state_hash(), net.tick, d.fighter.health, mobs, hp_start, mob_hp_start]
	net._reset_session()
	return out

func _test_online_same_fight() -> void:
	print("online: same fight on both games")
	var a := await _online_fight_run(31337)
	var b := await _online_fight_run(31337)
	var hurt_mobs: bool = str(a[3]) != str(a[5])
	_check(a[2] < a[4] or hurt_mobs, "the fight happened (HP %d -> %d, mobs %s)" % [a[4], a[2], str(a[3].map(func(m): return m[1]))])
	_check(a[1] == b[1] and a[0] == b[0] and str(a[3]) == str(b[3]) and a[2] == b[2], "same fight result twice (tick %d)" % a[1])

# ---------- M12: Pile of Documents (loot) ----------

## Waits until the pile has burst (capped).
func _until_burst(pile) -> void:
	for i in 12:
		if not is_instance_valid(pile) or pile.state == DocumentPile.State.DONE:
			return
		await _frames(60)

func _test_loot_piles() -> void:
	print("M12: loot piles - start, smash, mobs come back")
	var game = root.get_node("Game")
	var d := await _load_level()
	d.go_to_floor(1, LevelData.FLOORS[0].stairs[0].arrive)
	await _frames(2)
	_check(d.view.piles.size() == 4, "one pile in each Law room")
	var court: Dictionary = LevelData.FLOORS[1].rooms[0]
	var pile: DocumentPile = d.view.piles[court.id]
	_check(FloorView.tile_at(pile.global_position) == court.loot, "courtroom pile on its back tile")
	# hittable with the room's mobs alive; slow hits do nothing, 3 within 1 s start the smash
	d.fighter.teleport_to(pile.global_position + Vector2(-50, 0))
	await _frames(2)
	_check(not d.view.living_mobs(court.id).is_empty(), "courtroom mobs are alive")
	var mana_before: float = game.mana
	await _press("fighter_attack_1")
	await _frames(70)
	await _press("fighter_attack_1")
	await _frames(70)
	_check(pile.state == DocumentPile.State.IDLE, "hits more than 1 s apart don't start the smash")
	await _press("fighter_attack_1")
	await _press("fighter_attack_1")
	_check(pile.state == DocumentPile.State.IDLE, "2 quick hits don't start it")
	await _press("fighter_attack_1")
	_check(pile.state == DocumentPile.State.SMASHING and pile.hits == 3, "3rd hit within 1 s starts it, the 3 count (%d)" % pile.hits)
	_check(d.fighter.rooted, "hero stands still while smashing")

	# a cleared room: smash 39 times -> 3 rewards, no mana, can't move, mobs back after 2 s, doors open
	_clear_all_rooms(d)
	await _frames(2)
	_check(not d.fighter.rooted, "leaving the floor mid-smash frees the hero")
	pile = d.view.piles[court.id]
	_check(d.view.living_mobs(court.id).is_empty(), "cleared courtroom has no mobs")
	d.fighter.teleport_to(pile.global_position + Vector2(-50, 0))
	await _frames(2)
	game.mana = 0
	var got := []
	d.loot_smashed.connect(func(room, n): got.append([room, n]))
	for i in 39:
		await _press("fighter_attack_1")
	_check(pile.hits == 39, "39 hits counted (%d)" % pile.hits)
	_check(pile.rewards() == 3, "39 hits = 3 rewards")
	_check(game.mana <= 2, "pile hits spend no mana (mana %d)" % game.mana)
	var at: Vector2 = d.fighter.global_position
	Input.action_press("fighter_right")
	await _frames(26)
	Input.action_release("fighter_right")
	_check(d.fighter.global_position.distance_to(at) < 1.0, "can't walk while smashing")
	_check(not d.fighter.dash(Vector2.RIGHT) and not d.fighter.roll(Vector2.RIGHT), "can't dash or roll while smashing")
	await _until_burst(pile)
	_check(got == [[court.id, 3]], "pile bursts after 7.5 s with 3 rewards (%s)" % [got])
	_check(not d.fighter.rooted, "hero can move again")
	_check(_main.deck.offer.size() == 2 and _main.deck.pending_rewards == 3, "B gets 3 rewards, first offer shown")
	_check(d.looted.has(court.id), "room marked looted")
	await _frames(60)
	_check(d.view.living_mobs(court.id).is_empty(), "mobs not back after 1 s")
	await _frames(70)
	_check(d.view.living_mobs(court.id).size() == court.mobs.size(), "after 2 s the room's mobs are back")
	_check(d.view.living_mobs(court.id).all(func(m): return m.active), "they attack")
	await _frames(10)
	_check(not d.view.is_locked(court.id), "doors stay open (fight or flee)")
	_check(not is_instance_valid(pile), "pile is gone")
	Input.action_press("fighter_left")
	await _frames(10)
	Input.action_release("fighter_left")
	_check(d.fighter.global_position.x < at.x - 20, "hero walks again")

	# 9 hits -> 0 cards, pile still gone
	var archive: Dictionary = LevelData.FLOORS[1].rooms[2]
	var p2: DocumentPile = d.view.piles[archive.id]
	d.fighter.teleport_to(p2.global_position + Vector2(50, 0))
	await _frames(2)
	for i in 9:
		await _press("fighter_attack_1")
	await _until_burst(p2)
	_check(got.size() == 2 and got[1] == [archive.id, 0], "9 hits = 0 cards, pile still bursts (%s)" % [got])

	# piles never come back: other floor and back, and after dying
	d.go_to_floor(2, LevelData.FLOORS[1].stairs[1].arrive)
	await _frames(2)
	d.go_to_floor(1, LevelData.FLOORS[0].stairs[0].arrive)
	await _frames(2)
	_check(not d.view.piles.has(court.id) and not d.view.piles.has(archive.id) and d.view.piles.size() == 2,
		"smashed piles stay gone after changing floor")
	_check(d.view.living_mobs(court.id).is_empty(), "cleared room's comeback mobs are gone after leaving")
	d.respawn()
	await _frames(2)
	_check(d.view.piles.size() == 2, "and after dying")

func _test_loot_rewards() -> void:
	print("M12: loot rewards - pick 1 of 2, shuffle, hand still works")
	var game = root.get_node("Game")
	await _load_level()
	var deck = _main.deck
	var ui = _main.get_node("Cards/CardHand")
	ui.show_loot(3)
	_check(deck.offer.size() == 2 and deck.offer[0] != deck.offer[1], "offer = 2 different cards (%s)" % [deck.offer])
	# the hand still plays while a reward waits
	deck.hand.assign(["rage"])
	deck.hand_state.clear()
	game.mana = game.MAX_MANA
	var res = ui.try_play(0, {})
	# 0 = Deck.PlayResult.PLAYED (no Deck reference in tests: see CLAUDE.md)
	_check(res == 0 and deck.offer.size() == 2, "a hand card plays with a reward open")
	# pick by clicking the left offer card
	var chosen: String = deck.offer[0]
	var other: String = deck.offer[1]
	var n_chosen: int = deck.draw_pile.count(chosen)
	var n_other: int = deck.draw_pile.count(other)
	var size_before: int = deck.draw_pile.size()
	await _mouse("button", ui.reward_rect(0).get_center(), true)
	await _mouse("button", ui.reward_rect(0).get_center(), false)
	_check(deck.draw_pile.size() == size_before + 1 and deck.draw_pile.count(chosen) == n_chosen + 1
		and deck.draw_pile.count(other) == n_other, "click adds the chosen card only")
	_check(deck.pending_rewards == 2 and deck.offer.size() == 2, "next reward shows")
	deck.choose_reward(1)
	var before_last: Array = deck.draw_pile.duplicate()
	var last: String = deck.offer[0]
	deck.choose_reward(0)
	var without_last: Array = deck.draw_pile.duplicate()
	without_last.erase(last)
	_check(deck.offer.is_empty() and deck.pending_rewards == 0, "all rewards taken")
	_check(deck.draw_pile.size() == size_before + 3, "3 cards added in total")
	_check(without_last != before_last, "deck shuffled after the last pick")
	ui.show_loot(0)
	_check(deck.offer.is_empty(), "0 rewards: no offer")
	# pad: the stick is bound to left / right; left from the first hand card reaches the rewards, A takes one
	var stick := InputMap.action_get_events("cards_left").any(func(e): return e is InputEventJoypadMotion and e.axis == JOY_AXIS_LEFT_X and e.axis_value < 0)
	_check(stick, "stick left moves between cards")
	deck.hand.assign(["rage", "shield"])
	deck.hand_state.clear()
	ui.selected = 0
	ui.show_loot(2)
	var size2: int = deck.draw_pile.size()
	await _press("cards_left")
	_check(ui.reward_focus == 1, "left from the first hand card selects the right reward card")
	await _press("cards_left")
	_check(ui.reward_focus == 0, "left again: the left reward card")
	var pad_pick: String = deck.offer[0]
	await _press("cards_play")
	_check(deck.pending_rewards == 1 and deck.draw_pile.size() == size2 + 1 and deck.draw_pile.has(pad_pick)
		and deck.hand.size() == 2, "A takes the selected reward, no hand card played")
	await _press("cards_right")
	await _press("cards_right")
	_check(ui.reward_focus == -1 and ui.selected == 0, "right walks back into the hand")
	await _press("cards_left")
	await _press("cards_play")
	_check(deck.offer.is_empty() and ui.reward_focus == -1, "last reward taken, focus back on the hand")
	# a real stick push on B's pad (device 1): one step per push
	ui.selected = 0
	for v in [1.0, 0.0]:
		var ev := InputEventJoypadMotion.new()
		ev.device = 1
		ev.axis = JOY_AXIS_LEFT_X
		ev.axis_value = v
		Input.parse_input_event(ev)
		await _frames(3)
	_check(ui.selected == 1, "stick push right selects the next card (%d)" % ui.selected)

# ---------- A10: the 13 Act II cards ----------

## Level 2 with full mana; she stands in the safe Ingresso.
func _kinder() -> Dictionary:
	var d := await _load_level2()
	var game = root.get_node("Game")
	game.reset()
	return {"d": d, "f": d.fighter, "deck": _main.deck, "game": game}

## A plain awake mob that stands still at `at` (world), 6 health.
func _still_mob(d: Dungeon, at: Vector2) -> Mob:
	var m := Mob.new()
	m.mob_id = "glue_bottle"
	m.max_health = 6
	m.speed = 0.0
	d.view.add_child(m)
	m.global_position = at
	m.activate(d.fighter)
	return m

## Plays card `id` from B's hand (the real way: mana, refusals, played pile).
func _play_kinder(c: Dictionary, id: String) -> int:
	c.deck.hand.assign([id])
	c.deck.hand_state.clear()
	return c.deck.play(0, {"fighter": c.f})

func _test_kinder_cards_basics() -> void:
	print("A10: Act II cards - data, art, heals")
	var ids: Array = CardLibrary.kinder_ids()
	_check(ids.size() == 13, "13 Act II cards (%d)" % ids.size())
	var bad := []
	for id in ids:
		var data: Dictionary = CardLibrary.card(id)
		if data.cost < CardLibrary.MIN_COST or data.cost > CardLibrary.MAX_COST or load("res://assets/cards/%s.png" % id) == null \
				or id in CardLibrary.ids() or id in CardLibrary.PLACEHOLDER_STARTING_DECK or not CardLibrary.is_generic(id):
			bad.append(id)
	_check(bad.is_empty(), "each has art, a cost of 3..10, and is in no deck or reward offer at the start %s" % [bad])
	_check(not FileAccess.file_exists("res://assets/cards/gummy_sword.png"), "the old Gummy Sword art is gone")
	var c := await _kinder()
	var f: Fighter = c.f
	# Merenda
	f.take_damage(6)
	var mana: float = c.game.mana
	_check(_play_kinder(c, "merenda") == c.deck.PlayResult.PLAYED and f.health == f.max_health - 3, "Merenda heals 3 (%d)" % f.health)
	_check(c.game.mana == mana - CardLibrary.cost("merenda") + 1, "Merenda gives 1 mana back")
	f.heal(99)
	_check(f.health == f.max_health, "healing never goes past the maximum")
	# Bacino sulla Bua
	f.take_damage(3)
	c.deck.hand.assign(["bacino", "rage", "shield", "greed"])
	c.deck.hand_state.clear()
	c.deck.ignite_hand()
	c.deck.freeze_random_card()
	c.deck.soak_random_card()
	var glue := GluePuddle.new()
	c.d.view.add_child(glue)
	glue.global_position = f.global_position
	await _frames(2)
	_check(f.glue_factor < 1.0, "she is stuck in glue")
	var i: int = c.deck.hand.find("bacino")
	c.deck.hand_state[i].frozen = 0.0                      # the Bacino itself must be playable
	_check(c.deck.play(i, {"fighter": f}) == c.deck.PlayResult.PLAYED and f.health == f.max_health - 2, "Bacino heals 1 (%d)" % f.health)
	var marks := 0
	for k in c.deck.hand.size():
		if c.deck.is_frozen(k) or c.deck.is_soggy(k) or c.deck.burn_left(k) > 0.0:
			marks += 1
	_check(marks == 0 and c.deck.hand.size() == 3, "Bacino: no card is burning, frozen or soggy any more")
	await _frames(2)
	_check(not is_instance_valid(glue) and f.glue_factor == 1.0, "Bacino: the glue under her is gone")

func _test_weapon_upgrades() -> void:
	print("Weapon upgrades: they work from her back, never equip")
	var c := await _kinder()
	var f: Fighter = c.f
	f.facing = Vector2.RIGHT
	var ok: int = c.deck.PlayResult.PLAYED
	for id in CardLibrary.UPGRADE_CARDS:
		_check(id in CardLibrary.ids() and load("res://assets/cards/%s.png" % id) != null, "%s is a reward card with art" % id)
	for id in CardLibrary.BALL_UPGRADES:
		_check(_play_kinder(c, id) != ok and not f.has_node("Effect_" + id), "%s refused without Palline di carta" % id)
	_play_kinder(c, "martellone")
	_play_kinder(c, "palline_carta")
	c.game.reset()
	_check(f.weapon == "palline" and "martellone" in f.backpack, "hammer on her back")
	_check(_play_kinder(c, "terremoto") == ok and f.get_node("Hammer").quake and f.weapon == "palline", "Terremoto upgrades the hammer on her back")
	_check(_play_kinder(c, "lancio_martello") == ok and "lancio_martello" in f.ability_buttons and f.weapon == "palline", "Lancio too")
	c.game.reset()
	for id in CardLibrary.SCISSOR_UPGRADES:
		_check(_play_kinder(c, id) == ok and f.weapon == "palline" and f.has_node("Effect_" + id), "%s works on the basic weapon on her back" % id)
	var t: TimedEffect = f.get_node("Effect_filo_affilato")
	await _frames(30)
	_check(t.time_left < TimedEffect.PLACEHOLDER_UPGRADE_TIME - 0.4, "its time runs while the weapon is away")
	var left: float = t.time_left
	c.game.reset()
	_play_kinder(c, "filo_affilato")
	_check(t.time_left > left + 14.0 and f.card_levels.filo_affilato == 2, "again: more time and a level")
	f.card_levels.filo_affilato = 1
	for id in CardLibrary.BALL_UPGRADES:
		c.game.reset()
		_play_kinder(c, id)
	# paper balls: pierce, burn, oil
	var near := _still_mob(c.d, f.global_position + Vector2(90, 0))
	var far := _still_mob(c.d, f.global_position + Vector2(180, 0))
	for m in [near, far]:
		m.max_health = 40
		m.health = 40
		m.knock_weight = 0.0
	var gun: PaperBallGun = f.get_node("PaperBallGun")
	gun.cooldown_left = 0.0
	gun.charging = true
	gun.charge = 1.0
	var ball := gun.release()
	_check(ball != null and ball.pierce and ball.burn > 0 and ball.oily, "the ball carries all three upgrades")
	await _frames(26)
	_check(near.health < 40 and far.health < 40, "Trapassanti: it goes through the first enemy")
	_check(near.burn_left > 0.0 and near.oil_left > 0.0 and is_equal_approx(near.move_rate(), Mob.PLACEHOLDER_OIL_SLOW), "Infuocate and Oliate: burning and slowed")
	var hp := near.health
	await _frames(130)
	_check(is_equal_approx(near.health, hp - 3) or is_equal_approx(near.health, hp - 4), "the burn keeps hurting, then ends (%d -> %d)" % [hp, near.health])
	_check(near.burn_left == 0.0 and near.oil_left == 0.0, "burn and oil wear off")
	# scissor upgrades, with the basic weapon back in hand
	c.game.reset()
	_play_kinder(c, "forbici")
	near.global_position = f.global_position + Vector2(40, 0)
	far.global_position = f.global_position + Vector2(-300, 0)
	f.card_levels.erase("forbici")
	hp = near.health
	f.attack()
	var base := Fighter.PLACEHOLDER_CRAYON_DAMAGE
	_check(is_equal_approx(near.health, hp - base - CardLibrary.PLACEHOLDER_FILO_BONUS), "Filo Affilato: a harder hit (%d -> %d)" % [hp, near.health])
	_check(near.burn_left > 0.0, "Filo di Fuoco: the hit sets it on fire")

func _test_kinder_weapons() -> void:
	print("A10: Paletta, Pistola ad Acqua, Spada di Gomma")
	var c := await _kinder()
	var f: Fighter = c.f
	var d: Dungeon = c.d
	f.facing = Vector2.RIGHT
	# Paletta
	_check(_play_kinder(c, "paletta") == c.deck.PlayResult.PLAYED and f.weapon == "paletta" and f.backpack == ["pastellone"] and f.has_node("SandShovel"), "Paletta goes in her hand")
	var front := _still_mob(d, f.global_position + Vector2(80, 0))
	front.max_health = 20
	front.health = 20.0
	var back := _still_mob(d, f.global_position + Vector2(-80, 0))
	var shovel: SandShovel = f.get_node("SandShovel")
	var hp := front.health
	_check(shovel.fling() == 1 and front.blind_left > 0.0 and back.blind_left == 0.0, "a fling blinds the mob in the cone, not the one behind")
	_check(front.is_lost() and front.is_scared() and is_equal_approx(front.health, hp - SandShovel.PLACEHOLDER_DAMAGE), "blinded: it wanders and can't attack, and takes the shovel's hit")
	_check(shovel.fling() == -1, "no second fling during the cooldown")
	_check(front.sand_immune_left > 2.0 and not front.sand(), "Accecato does not stack: no new blinding while immune")
	await _frames(int(Mob.PLACEHOLDER_SAND_BLIND_TIME * 60) + 4)
	_check(not front.is_lost(), "it sees again after 0.8 s")
	_check(shovel.fling() == 0 and not front.is_lost(), "sand again within 2.3 s does not blind")
	await _frames(int((Mob.PLACEHOLDER_SAND_IMMUNE_TIME - 0.8) * 60) + 8)
	await _press(f.weapon_action("paletta"))
	_check(front.blind_left > 0.0, "after 2.3 s it can be blinded again; the attack button flings too")
	await _frames(int(SandShovel.PLACEHOLDER_COOLDOWN * 60) + 4)
	f.card_levels["paletta"] = 3
	hp = front.health
	shovel.fling()
	_check(is_equal_approx(front.health, hp - SandShovel.PLACEHOLDER_DAMAGE * 1.4), "Paletta level 3: the hit is 40%% stronger (%.2f -> %.2f)" % [hp, front.health])
	f.card_levels.erase("paletta")
	front.is_boss = true
	front.sand_immune_left = 0.0
	_check(not front.sand(), "bosses can't be blinded by sand")
	front.is_boss = false
	front.health = front.max_health
	# hit area by size
	_check(front.body_height > 0.0 and Mob.shot_hits(front, front.global_position + Vector2(0, -front.body_height)), "a shot at the top of its drawing hits (%.0f px above its feet)" % front.body_height)
	_check(not Mob.shot_hits(front, front.global_position + Vector2(0, -front.body_height - front.body_radius - 40)), "a shot well above it misses")
	_check(not Mob.shot_hits(front, front.global_position + Vector2(front.body_radius + 40, 0)), "a shot well beside it misses")
	# growth per weapon
	f.card_levels.merge({"forbici": 3, "martellone": 3, "palline_carta": 3, "pistola_acqua": 3}, true)
	_check(is_equal_approx(f.level_speed("forbici"), 1.2) and is_equal_approx(f.level_speed("palline_carta"), 1.2) and is_equal_approx(f.level_speed("pistola_acqua"), 1.2), "fast weapons gain speed with levels")
	_check(f.level_speed("martellone") == 1.0 and f.level_speed("spada_gomma") == 1.0, "slow weapons gain no speed")
	_check(is_equal_approx(f.swing_time(false), Fighter.PLACEHOLDER_SNIP_TIME / 1.2), "scissors swing faster")
	_check(is_equal_approx(f.weapon_damage("martellone", 5.0), 7.0) and is_equal_approx(f.weapon_damage("palline_carta", 5.0), 6.0) and is_equal_approx(f.weapon_damage("pistola_acqua", 5.0), 6.0), "slow weapons +20% damage a level, fast ones +10%")
	for id in ["forbici", "martellone", "palline_carta", "pistola_acqua"]:
		f.card_levels.erase(id)
	# aim: from her hand through the cursor
	var hand := PaperBallGun.HAND
	f.aim_with_mouse = true
	var cursor := f.get_global_mouse_position()
	_check(f.aim_from(hand).is_equal_approx((cursor - f.global_position - hand).normalized()), "a paper ball is aimed from her hand through the cursor")
	f.aim_with_mouse = false
	_check(f.aim_from(hand) == f.facing, "with a pad it goes where she faces")
	_check(CardLibrary.refusal("paletta", {"fighter": f}) == "", "a second Paletta is accepted (it levels up)")
	back.queue_free()
	# Pistola ad Acqua
	c.game.reset()
	_check(_play_kinder(c, "pistola_acqua") == c.deck.PlayResult.PLAYED and f.weapon == "pistola_acqua" and "paletta" in f.backpack, "Pistola ad Acqua goes in her hand")
	var pistol: WaterPistol = f.get_node("WaterPistol")
	front.global_position = f.global_position + Vector2(150, 0)
	hp = front.health
	var x := front.global_position.x
	var mana: float = c.game.mana
	var action := f.weapon_action("pistola_acqua")
	Input.action_press(action)
	await _frames(50)
	_check(pistol.firing and is_equal_approx(front.health, hp - 3 * WaterPistol.PLACEHOLDER_DAMAGE) and front.global_position.x > x + 40.0, "held: the stream hurts on every tick and pushes (%.1f -> %.1f)" % [hp, front.health])
	_check(pistol.tank < WaterPistol.PLACEHOLDER_TANK - 0.7 and c.game.mana <= mana - 3 * Fighter.PLACEHOLDER_STREAM_MANA + 1.5, "the tank empties; every tick costs mana (mana %.2f -> %.2f)" % [mana, c.game.mana])
	_check(front.wet_stacks == 3 and is_equal_approx(front.move_rate(), 0.7) and front.attack_rate() == 1.0, "Bagnato stacks up to 30%% slower walking (%d)" % front.wet_stacks)
	Input.action_release(action)
	await _frames(3)
	var tank := pistol.tank
	_check(not pistol.firing, "released: it stops")
	await _frames(60)
	_check(pistol.tank > tank + 0.4, "the tank refills when not firing")
	_check(front.wet_stacks == 0 and front.move_rate() == 1.0, "Bagnato dries after 0.8 s")
	pistol.tank = 0.2
	_check(not pistol.start(), "an almost empty tank can't start a burst")
	# Spada di Gomma (replaces the old Gummy Sword)
	c.game.reset()
	_check(_play_kinder(c, "spada_gomma") == c.deck.PlayResult.PLAYED and f.weapon == "spada_gomma" and "pistola_acqua" in f.backpack, "Spada di Gomma goes in her hand")
	var sword: RubberSword = f.get_node("RubberSword")
	front.health = front.max_health
	front.global_position = f.global_position + Vector2(60, 0)
	x = front.global_position.x
	await _press(f.weapon_action("spada_gomma"))
	_check(sword.windup_left > 0.0 and front.health == front.max_health, "its button starts a wind-up, no hit yet")
	await _frames(int(RubberSword.PLACEHOLDER_WINDUP * 60) + 2)
	_check(is_equal_approx(front.health, front.max_health - RubberSword.PLACEHOLDER_DAMAGE) and front.global_position.x > x + 120.0, "the arc hurts a little and throws the mob far (%.0f px)" % (front.global_position.x - x))
	_check(front.jelly_stacks == 1 and is_equal_approx(front.attack_rate(), 0.9) and front.move_rate() == 1.0, "Gelatinoso: 10%% slower attacks")
	for i in 5:
		front.jellify()
	_check(front.jelly_stacks == 3 and is_equal_approx(front.attack_rate(), 0.7), "Gelatinoso caps at 30%")
	await _frames(int(Mob.PLACEHOLDER_JELLY_TIME * 60) + 3)
	_check(front.jelly_stacks == 0 and front.attack_rate() == 1.0, "Gelatinoso ends after 2 s")
	# into a wall: bonus damage. She stands 2 tiles from the Ingresso's left wall, the mob between her and the wall.
	var room: Dictionary = Level2Data.FLOORS[0].rooms.filter(func(r): return r.id == "ingresso")[0]
	f.teleport_to(FloorView.tile_center(Vector2i(room.rect.position.x + 3, room.rect.position.y + 6)))
	f.facing = Vector2.LEFT
	front.health = front.max_health
	front.global_position = f.global_position + Vector2(-50, 0)
	sword.cooldown_left = 0.0
	var bonks := [0]
	sword.bonked.connect(func(_m): bonks[0] += 1)
	sword.start()
	await _frames(int(RubberSword.PLACEHOLDER_WINDUP * 60) + 2)
	_check(bonks[0] == 1 and is_equal_approx(front.health, front.max_health - RubberSword.PLACEHOLDER_DAMAGE - RubberSword.PLACEHOLDER_WALL_DAMAGE), "knocked into a wall: bonus damage (%.1f left of %d)" % [front.health, front.max_health])
	sword.cooldown_left = 0.0
	sword.start()
	_check(f.dash(Vector2.RIGHT), "she can dash during the wind-up")
	await _frames(3)
	_check(sword.windup_left == 0.0 and f.move_factor == 1.0, "a dash cancels the wind-up")

func _test_kinder_balloon() -> void:
	print("A10: Palloncino")
	var c := await _kinder()
	var f: Fighter = c.f
	_check(_play_kinder(c, "palloncino") == c.deck.PlayResult.PLAYED and f.ability_buttons[0] == "palloncino" and f.has_node("Balloon"), "Palloncino takes ability button 1")
	var glue := GluePuddle.new()
	c.d.view.add_child(glue)
	glue.global_position = f.global_position
	await _frames(2)
	_check(f.glue_factor < 1.0, "on her feet the glue holds her")
	await _press(f.ability_action("palloncino"))
	_check(f.floating, "its button (U) lifts her")
	await _frames(2)
	_check(f.glue_factor == 1.0 and not f.slippery and f.ground_factor == 1.0, "floating: glue, puddles and sand don't touch her")
	var hp := f.health
	f.take_ground_hit(3)
	_check(f.health == hp, "a hit along the floor misses her")
	f.take_damage(1)
	_check(f.health == hp - 1, "other hits still land")
	_check(f.weapon_action(f.basic_weapon()) == "" and f.ability_action("palloncino") == "", "she can't attack while floating")
	f.attack()
	_check(not f.is_attacking(), "no swing in the air")
	await _frames(int(Balloon.PLACEHOLDER_FLOAT_TIME * 60) + 3)
	_check(not f.floating and f.glue_factor < 1.0, "after 3 s she is down again (in the glue)")
	_check(f.ability_uses.get("palloncino", 0) == CardLibrary.PLACEHOLDER_PALLONCINO_USES - 1, "one of its 5 uses is spent")
	_check(not f.get_node("Balloon").float_up(), "no new float during the cooldown")
	f.take_ground_hit(1)
	_check(f.health == hp - 2, "on the floor a ground hit lands")

func _test_kinder_crowd_cards() -> void:
	print("A10: Tutti Giù per Terra, Nascondino, Capriccio, Pisolino")
	var c := await _kinder()
	var f: Fighter = c.f
	var d: Dungeon = c.d
	f.facing = Vector2.RIGHT
	var near := _still_mob(d, f.global_position + Vector2(40, 0))
	var far := _still_mob(d, f.global_position + Vector2(CardLibrary.PLACEHOLDER_TUTTI_GIU_RADIUS + 60.0, 0))
	# Tutti Giù per Terra
	_check(_play_kinder(c, "tutti_giu") == c.deck.PlayResult.PLAYED, "Tutti Giù per Terra played")
	_check(near.fallen_left > 0.0 and near.frozen_left > 0.0 and far.fallen_left == 0.0, "the mob near her falls, the far one does not")
	await _frames(3)
	_check(is_equal_approx(near.body.rotation, PI * 0.5), "it lies flat")
	await _frames(int(CardLibrary.PLACEHOLDER_TUTTI_GIU_TIME * 60) + 3)
	_check(near.fallen_left == 0.0 and near.frozen_left == 0.0 and near.body.rotation == 0.0, "after 2 s it is up again")
	# Nascondino
	c.game.reset()
	_check(_play_kinder(c, "nascondino") == c.deck.PlayResult.PLAYED and f.hiding, "Nascondino: she hides")
	_check(near.is_lost() and far.is_lost() and near.is_scared(), "mobs can't see her (no attacks)")
	await _frames(26)
	_check(f.hiding and f.next_hit_multiplier == 2, "still hidden, her next hit is armed x2")
	var hp := near.health
	f.attack()
	_check(is_equal_approx(near.health, maxf(hp - 2 * f.attack_damage * Fighter.PLACEHOLDER_CRAYON_DAMAGE, 0.0)), "the hit out of hiding deals x2 (%.1f -> %.1f)" % [hp, near.health])
	await _frames(3)
	var shout: SpeechBubble = f.get_node_or_null("Shout")
	_check(not f.hiding and not near.is_lost(), "the hit ends the hiding")
	_check(shout != null and shout.is_showing() and shout.text == "BUBUSETTETE!", "she shouts BUBUSETTETE!")
	TimedEffect.start(f, "nascondino")
	await _frames(int(TimedEffect.PLACEHOLDER_NASCONDINO_TIME * 60) + 3)
	_check(not f.hiding, "without a hit the hiding ends after 6 s")
	f.next_hit_multiplier = 1
	# Capriccio
	c.game.reset()
	_check(_play_kinder(c, "capriccio") == c.deck.PlayResult.PLAYED, "Capriccio played")
	near.health = near.max_health
	near.global_position = f.global_position + Vector2(50, 0)
	var x := near.global_position.x
	f.take_damage(1)
	_check(near.health == near.max_health - TimedEffect.PLACEHOLDER_CAPRICCIO_DAMAGE and near.global_position.x > x + 30.0, "a hit on her: she stomps, the mob near her is hurt and pushed")
	_check(far.health == far.max_health, "the far mob is not")
	f.block_hits = 1
	f.take_damage(1)
	_check(near.health == near.max_health - TimedEffect.PLACEHOLDER_CAPRICCIO_DAMAGE, "a blocked hit makes no stomp")
	await _frames(int(TimedEffect.PLACEHOLDER_CAPRICCIO_TIME * 60) + 3)
	f.take_damage(1)
	_check(near.health == near.max_health - TimedEffect.PLACEHOLDER_CAPRICCIO_DAMAGE, "after 8 s hits make no stomp")
	# Pisolino: slept to the end
	near.queue_free()
	far.queue_free()
	c.game.reset()
	c.game.add_mana(-10)
	f.heal_full()
	f.take_damage(6)
	var mana: float = c.game.mana
	_check(_play_kinder(c, "pisolino") == c.deck.PlayResult.PLAYED and f.napping, "Pisolino: she lies down")
	var at := f.global_position
	Input.action_press("fighter_right")
	await _press("fighter_dash")
	await _frames(26)
	Input.action_release("fighter_right")
	f.attack()
	_check(f.global_position.distance_to(at) < 1.0 and not f.is_attacking() and not f.is_dashing(), "asleep she can't walk, dash or attack")
	await _frames(int(TimedEffect.PLACEHOLDER_PISOLINO_TIME * 60))
	_check(not f.napping and f.health == f.max_health, "after 3 s she wakes with full health")
	_check(c.game.mana >= mana - CardLibrary.cost("pisolino") + TimedEffect.PLACEHOLDER_PISOLINO_MANA, "and mana back (+3)")
	# Pisolino: a hit wakes her
	c.game.reset()
	f.take_damage(4)
	var hp2 := f.health
	_play_kinder(c, "pisolino")
	await _frames(10)
	f.take_damage(1)
	_check(f.health == hp2 - 2 and not f.napping and f.damage_taken_multiplier == 1, "a hit while asleep counts double and wakes her")
	await _frames(int(TimedEffect.PLACEHOLDER_PISOLINO_TIME * 60))
	_check(f.health == hp2 - 2, "woken: no heal")

func _test_kinder_followers() -> void:
	print("A10: Orsetto, Dino di Pezza, Amico Immaginario")
	var c := await _kinder()
	var f: Fighter = c.f
	var d: Dungeon = c.d
	# Orsetto
	_check(_play_kinder(c, "orsetto") == c.deck.PlayResult.PLAYED, "Orsetto played")
	var teddy = Follower.of(f)
	_check(teddy is KinderFollower and teddy.kind == "orsetto" and not teddy.literate, "a plush teddy follows her")
	_check(teddy.lines == ["abbraccio?", "...", "ho sonno"], "it has its 3 lines")
	_check(CardLibrary.refusal("dino_pezza", {"fighter": f}) == "", "room for a second follower")
	_check(CardLibrary.refusal("incoraggiamento", {"fighter": f}) == "Not literate" and CardLibrary.refusal("ruggito", {"fighter": f}) == "", "it can't read; Ruggito fits it")
	teddy.act_left = 0.2
	await _frames(26)
	_check(teddy.held == null and teddy.act_left <= 0.0, "no mob around: it waits")
	var mob := _still_mob(d, f.global_position + Vector2(120, 0))
	await _frames(3)
	_check(mob.frozen_left > 0.0 and teddy.held == mob and teddy.global_position.distance_to(mob.global_position) < 20.0, "it hugs the nearest mob: held still")
	_check(is_equal_approx(teddy.act_left, KinderFollower.PLACEHOLDER_HUG_EVERY), "next hug in 8 s")
	await _frames(int(KinderFollower.PLACEHOLDER_HUG_TIME * 60) + 4)
	_check(mob.frozen_left == 0.0 and teddy.hold_left <= 0.0, "after 2 s it lets go")
	teddy.take_damage(99)
	await _frames(2)
	_check(Follower.of(f) == null, "the teddy can be beaten")
	# Dino di Pezza
	c.game.reset()
	_check(_play_kinder(c, "dino_pezza") == c.deck.PlayResult.PLAYED, "Dino di Pezza played")
	var dino = Follower.of(f)
	_check(dino is KinderFollower and dino.kind == "dino_pezza" and dino.lines == ["GRR", "rawr", "(squeak)"], "a rag dino follows her, with its lines")
	var hp := mob.health
	dino.act_left = 0.0
	await _frames(3)
	_check(mob.health == hp - KinderFollower.PLACEHOLDER_CHOMP_DAMAGE, "it chomps the nearest mob")
	await _frames(30)
	_check(mob.health == hp - KinderFollower.PLACEHOLDER_CHOMP_DAMAGE, "only once every 6 s")
	CardLibrary.apply("ruggito", {"fighter": f})
	_check("ruggito" in dino.powers, "Ruggito works on the dino")
	dino.take_damage(99)
	await _frames(2)
	# Amico Immaginario
	c.game.reset()
	_check(_play_kinder(c, "amico_immaginario") == c.deck.PlayResult.PLAYED, "Amico Immaginario played")
	var friend = Follower.of(f)
	_check(friend is KinderFollower and friend.literate and friend.lines == ["...", "lo vedo solo io", "giochiamo?"], "an imaginary friend follows her; it can read")
	_check(CardLibrary.refusal("incoraggiamento", {"fighter": f}) == "", "Incoraggiamento works on it")
	hp = mob.health
	await _frames(int(KinderFollower.PLACEHOLDER_HUG_EVERY * 60) + 10)
	_check(mob.health == hp and mob.frozen_left == 0.0, "alone it does nothing")
	f.teleport_to(f.global_position + Vector2(0, 150))
	await _frames(60)
	_check(friend.global_position.distance_to(f.global_position) < 80.0, "it follows her")

func _test_kinder_finding() -> void:
	print("A10: finding the 13 cards (toy piles + playground areas)")
	var c := await _kinder()
	var d: Dungeon = c.d
	var deck = c.deck
	var start: Array = deck.owned()
	_check(deck.found.is_empty() and start.all(func(id): return id not in CardLibrary.kinder_ids()), "no Act II card owned at the start")
	var found_now := []
	deck.card_found.connect(func(id): found_now.append(id))
	# indoor: 5 toy piles, one card each; clearing an indoor room gives none
	_check(d.view.piles.size() == 5, "5 toy piles indoors")
	var hand_before: int = deck.hand.size()
	for room_id in d.view.piles.keys():
		d.view.piles[room_id].smashed.emit(0)
	_check(deck.found.size() == 5 and deck.offer.is_empty() and deck.pending_rewards == 0, "each pile gives 1 Act II card, no reward offer (%d)" % deck.found.size())
	_check(deck.hand.size() == deck.MAX_HAND and deck.hand.size() > hand_before, "found cards go to the hand while there is room, then the deck")
	_check(_main.hand_ui._found_id == found_now[-1] and _main.hand_ui._found_popup > 0.0, "the found card is shown")
	for mob in d.view.living_mobs("aula"):
		mob.execute()
	await _frames(3)
	_check(d.cleared.has("aula") and deck.found.size() == 5, "clearing an indoor room gives no card")
	# rejoin: found cards stay found
	var p: Dictionary = _main.progress()
	_check(p.found.size() == 5, "found cards are in the progress for a rejoin")
	# outdoor: 4 toy piles + 4 areas cleared
	d.go_to_floor(1, d.arrival_tile(1))
	await _frames(2)
	_check(d.view.piles.size() == 4, "4 toy piles in the playground")
	for room_id in d.view.piles.keys():
		d.view.piles[room_id].smashed.emit(0)
	_check(deck.found.size() == 9, "9 cards from the 9 piles (%d)" % deck.found.size())
	for area in ["pista", "prato", "sabbiera", "orto"]:
		var guard := 0
		while not d.cleared.has(area) and guard < 30:
			guard += 1
			for mob in d.view.living_mobs(area):
				mob.execute()
			await _frames(2)
		_check(d.cleared.has(area), "%s cleared" % area)
	var once := true
	for id in CardLibrary.kinder_ids():
		if deck.found.count(id) != 1 or deck.owned().count(id) != 1:
			once = false
			print("    %s: found %d, owned %d" % [id, deck.found.count(id), deck.owned().count(id)])
	_check(deck.found.size() == 13 and once, "clearing the act gives all 13 cards, once each (%d)" % deck.found.size())
	_check(deck.owned().size() == start.size() + 13, "nothing else was added or lost")
	_check(deck.find_kinder_card() == "" and deck.found.size() == 13, "nothing more to find")
	_main.apply_progress(p)
	_check(_main.deck.found.size() == 5, "a rejoin restores the found list")

## The partner's level loads slowly: no packets at tick 0 is not "partner gone" (8 s rule only after
## the first tick); once playing, 8 s of silence is, and the screen says why.
func _test_online_slow_loading_partner() -> void:
	print("online: partner still loading the level")
	var fake = await _start_online(net.ROLE_FIGHTER, true, 77, true)
	await _frames(5)
	_check(net.tick == 0, "no answer yet: still at tick 0 (tick %d)" % net.tick)
	net.silence = net.LEFT_AFTER + 2.0
	await _frames(3)
	_check(not net.partner_left, "10 s without packets while the partner loads: still waiting")
	net.silence = net.PLACEHOLDER_LOAD_WAIT + 1.0
	await _frames(3)
	_check(net.partner_left and net.left_reason.begins_with("no data"), "after the load wait: partner gone (%s)" % net.left_reason)
	net._reset_session()
	fake = await _start_online(net.ROLE_FIGHTER)
	await _frames(10)
	_check(net.tick > 0, "partner answers: ticks run")
	fake.hold = true
	await _frames(10)            # answers already on the way arrive first
	net.silence = net.LEFT_AFTER + 1.0
	await _frames(3)
	_check(net.partner_left and net._wait_label.text.contains("(no data for"), "while playing, 8 s silence = gone, reason shown: %s" % net._wait_label.text.get_slice("\n", 0))
	net._reset_session()
	input_setup.build()
func _test_left_click_attack() -> void:
	print("left click = attack 1, clicks on the card hand don't swing")
	var f := await _load_main()
	var ui = _main.get_node("Cards/CardHand")
	_check(not InputMap.action_has_event("fighter_attack_1", _key_event(KEY_J)), "J no longer attacks")
	f.teleport_to(Vector2(640, 300))
	await _frames(70)
	await _mouse("press", Vector2(640, 150), true)
	_check(f.is_attacking() and f.combo_step == 1, "left click on the map snips")
	await _mouse("release", Vector2(640, 150), false)
	await _frames(70)
	_check(not f.is_attacking(), "swing over before the card click")
	var card_pos: Vector2 = ui.card_rect(0).get_center()
	await _mouse("press", card_pos, true)
	_check(not f.is_attacking(), "left click on a card does not swing")
	await _mouse("release", card_pos, false)
	await _mouse("press", ui.deck_rect().get_center(), true)
	_check(not f.is_attacking(), "left click on the deck pile does not swing")
	await _mouse("release", ui.deck_rect().get_center(), false)
	_check(not Input.is_action_pressed("fighter_attack_1"), "attack released with the mouse")

func _key_event(k: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	return ev

## Solo mode: the computer plays Player B (scripts/bot/card_bot.gd). `bot.step()` is one look at the game;
## the bot's own clock is off so each situation is checked alone.
## Steps the game with the Fighter bot until `cond` or `cap` ticks.
func _bot_until(cond: Callable, cap: int) -> bool:
	var game = root.get_node("Game")
	for i in cap:
		if cond.call():
			return true
		game.mana = float(game.MAX_MANA)
		await physics_frame
	return cond.call()

func _test_fighter_bot() -> void:
	print("solo mode: the computer fights")
	var net = root.get_node("Net")
	await _load_level()
	_check(not _main.has_node("FighterBot"), "two players on one screen: no Fighter bot")
	net.bot_fighter = true
	var f := await _load_main()
	f.teleport_to(Vector2(640, 360))
	var bot := FighterBot.new()
	bot.name = "FighterBot"
	bot.setup(_main)
	_main.add_child(bot)
	await _frames(3)
	_check(not net.bot_driving, "no enemy and no rooms to walk to: the controls stay with the person")
	var mob := await _mob_in_arena("goblin_judges", Vector2(840, 360), f)
	await _frames(3)
	_check(net.bot_driving, "an enemy awake: the bot drives")
	var full := mob.health
	_check(await _bot_until(func(): return mob.health < full, 240), "it walks up and hits")
	var alive: WeakRef = weakref(mob)
	_check(await _bot_until(func(): return alive.get_ref() == null or alive.get_ref().health <= 0, 900), "it finishes it off")
	await _frames(5)
	_check(not net.bot_driving, "fight over, no rooms: the controls come back")

	f.teleport_to(Vector2(640, 360))
	var far := await _mob_in_arena("goblin_judges", Vector2(900, 200), f)
	var near := await _mob_in_arena("goblin_judges", Vector2(760, 420), f)
	_check(bot.choose_target([far, near]) == near, "same enemies: the nearer one")
	bot.target = null
	far.health = 1
	_check(bot.choose_target([far, near]) == far, "one it can finish comes first")
	far.health = far.max_health
	far.freeze(5.0)
	bot.target = null
	_check(bot.choose_target([far, near]) == far, "a card froze one: it goes for it")

	far.queue_free()
	near.queue_free()
	await _frames(2)

	var shot_mob := await _mob_in_arena("goblin_judges", Vector2(1000, 360), f)
	shot_mob.freeze(30.0)
	f.teleport_to(Vector2(640, 360))
	f.health = f.max_health
	var shot := MobShot.new()
	shot.setup("goblin_judges", Vector2(-300, 0), 1, 0.0, f)
	shot.position = Vector2(820, 360)
	_main.add_child(shot)
	await _frames(50)
	_check(f.health == f.max_health, "it gets out of the way of a shot")
	shot_mob.queue_free()
	await _frames(2)
	f.teleport_to(Vector2(640, 360))
	var lone := await _mob_in_arena("goblin_judges", Vector2(840, 360), f)
	lone.freeze(60.0)
	bot._count_strike(lone)
	_check(bot.enemies().has(lone), "one move that led nowhere: still an enemy")
	bot._count_strike(lone)
	_check(not bot.enemies().has(lone), "still nothing: it walks on and leaves it for later")
	bot._ignored.clear()
	lone.queue_free()
	await _frames(2)

	net.bot_driving = false
	var dungeon := await _load_level()      # solo: main.gd adds the bot by itself
	var g: Fighter = _main.get_node("Fighter")
	_check(_main.has_node("FighterBot"), "solo mode: the level comes with the Fighter bot")
	var start: Vector2 = g.global_position
	_check(await _bot_until(func(): return net.bot_driving and g.global_position.distance_to(start) > 200.0, 600), "no enemy in sight: it walks off to the next room")
	_check(await _bot_until(func(): return dungeon.view.room_at(g.global_position) != "" and dungeon.view.is_locked(dungeon.view.room_at(g.global_position)), 3600), "it gets into a room on its own")
	net.bot_fighter = false
	net.bot_driving = false

func _solo_hand(ids: Array) -> void:
	var deck = _main.deck
	deck.hand.assign(ids)
	deck.hand_state.clear()
	for id in ids:
		deck.hand_state.append({"burn": 0.0, "frozen": 0.0, "soggy": 0.0})

func _solo_step(mana := -1.0) -> String:
	var bot = _main.get_node("CardBot")
	var game = root.get_node("Game")
	game.mana = float(game.MAX_MANA) if mana < 0.0 else mana
	bot._gap = 0.0
	bot._hurts.clear()
	bot.last_played = ""
	bot.step()
	return bot.last_played

func _test_card_bot() -> void:
	print("solo mode: the computer plays the cards")
	var net = root.get_node("Net")
	await _load_level()
	_check(not _main.has_node("CardBot") and not _main.hand_ui.bot_driven, "two players on one screen: no bot")
	net.bot_cards = true
	await _load_level()
	_check(_main.has_node("CardBot") and _main.hand_ui.bot_driven, "solo: the bot is there and the hand ignores people")
	var bot = _main.get_node("CardBot")
	bot.enabled = false
	var f: Fighter = _main.get_node("Fighter")
	f.teleport_to(Vector2(640, 360))
	for e in get_nodes_in_group("enemies"):
		e.free()

	_solo_hand(["panino", "campanella", "shield"])
	_check(_solo_step() == "", "full health, nobody around: it keeps everything")
	f.health = maxi(1, int(f.max_health * 0.2))
	_check(_solo_step() == "panino" and f.health == f.max_health, "low on health: Panino")

	_solo_hand(["rage"])
	var mobs := []
	for i in 3:
		var m := await _mob_in_arena("goblin_judges", Vector2(760, 300 + i * 60), f)
		m.speed = 0.0
		mobs.append(m)
	_check(_solo_step(5.0) == "", "little mana: it leaves it to the fighter")
	_check(_solo_step() == "rage", "plenty of mana in a fight: Rage")

	_solo_hand(["campanella", "panino"])
	for m in mobs:
		m.loop_t = fposmod(float(m.events.values()[0]) - 0.4, 4.0)
	_check(_solo_step() == "campanella" and mobs[0].frozen_left > 0.0, "three about to hit her: Campanella")

	_solo_hand(["sentenza"])
	mobs[1].health = 2
	_check(_solo_step() == "sentenza", "an enemy under 30% health: Sentenza on it")

	_solo_hand(["rilassamento"])
	_check(_solo_step() == "", "a card with no use in a fight stays")
	_main.deck.hand_state[0].burn = 3.0
	_check(_solo_step() == "rilassamento", "burning: played before it is lost")

	_solo_hand(["panino"])
	f.health = 1
	_main.deck.hand_state[0].frozen = 5.0
	_check(_solo_step() == "", "a frozen card is left alone")
	f.health = f.max_health

	for m in mobs:
		if is_instance_valid(m):
			m.free()
	_solo_hand([])
	_main.deck.offer.assign(["condono", "obiezione"])
	_main.deck.pending_rewards = 1
	for i in 8:
		_solo_step()
	_check(_main.deck.offer.is_empty() and "obiezione" in _main.deck.owned() and "condono" not in _main.deck.owned(),
		"loot offer: it takes the better card")

	_solo_hand(["panino"])
	f.health = 2
	bot.enabled = true
	root.get_node("Game").mana = 20.0
	await _frames(90)
	_check(f.health == f.max_health, "on its own, a second or so is enough to heal her")

	_main.deck.forget(CardLibrary.act1_ids(), "")
	_main.deck.add_card("vesuvio")
	_main.deck.add_card("cavillo")
	_main._show_forget_pick()
	var forget = _main.get_node("ForgetCards")
	var n: int = await _frames_until(func(): return not is_instance_valid(forget) or forget.phase == forget.Phase.DONE, 900)
	_check(n <= 900 and "vesuvio" in _main.deck.owned() and "cavillo" not in _main.deck.owned(),
		"act break: it remembers the best Act I card")
	net.bot_cards = false
	await _load_level()

func _test_hit_feel() -> void:
	print("hit feel: hit stop, camera shake, mob flash / squash / knockback")
	var feel = root.get_node("Feel")
	await _load_level()
	var f: Fighter = _main.get_node("Fighter")
	var cam: Camera2D = f.get_node("Camera")
	f.teleport_to(Vector2(640, 360))
	f.facing = Vector2.RIGHT
	var mob := await _mob_in_arena("goblin_judges", Vector2(680, 360), f)
	var hole := await _mob_in_arena("paper_hole", Vector2(600, 360), f)
	await _frames(70)
	mob.speed = 0.0                           # mob AI (cowards back off) would walk it out of snip reach
	mob.global_position = Vector2(680, 360)
	feel.enabled = true
	var x0 := mob.global_position.x
	var at_hit := {}
	f.snipped.connect(func(_s, _h): at_hit.merge({"stop": feel.stop_left, "scale": Engine.time_scale, "shake": feel.shake}), CONNECT_ONE_SHOT)
	await _press("fighter_attack_1")
	_check(at_hit.stop > 0.0 and at_hit.scale < 0.2, "a landed snip starts hit stop")
	_check(at_hit.shake > 0.0, "a landed snip shakes the camera")
	_check(mob._squash > 0.0 and mob.sprite.scale.x > 1.0, "hit mob squashes")
	_check(mob.sprite.modulate.g < 0.5, "hit mob flashes red")
	await _frames(10)
	_check(Engine.time_scale == 1.0, "hit stop ends after a few frames (%.2f)" % Engine.time_scale)
	await _frames(26)
	_check(mob.global_position.x > x0 + 5.0, "hit mob is shoved away (%.1f px)" % (mob.global_position.x - x0))
	_check(cam.position == Vector2.ZERO, "shake dies out, camera back in place")
	# full combo still flows with hit stop on
	await _frames(60)
	var spent := 0
	for i in 3:
		await _press("fighter_attack_1")
		spent = max(spent, f.combo_step)
		await _frames(14)
	_check(spent == 3, "whole snip-snip-spin combo still comes out with hit stop on")
	f.facing = Vector2.LEFT
	var hx := hole.global_position
	hole.take_damage(0)
	await _frames(26)
	_check(hole.global_position == hx, "the Paper Hole is never shoved")
	feel.reset()
	feel.enabled = false

## Every card that boosts the fighter has its own look while it is on, and a burst when it is played.
func _test_boost_fx() -> void:
	print("boost effects")
	var missing := []
	for id in BoostFx.COLORS:
		var c := await _cards([id])
		var f: Fighter = c.f
		var fx: BoostFx = f.get_node("BoostFx")
		if id == "terremoto":
			CardLibrary.apply("martellone", {"fighter": f})   # it needs the hammer
		c.game.add_mana(c.game.MAX_MANA)
		if not fx.active().is_empty():
			missing.append(id + " (on before)")
		if c.ui.try_play(0, {}) != 0 or id not in fx.active() or fx.bursts.size() != 1:
			missing.append(id)
		await _frames(3)                                 # both layers draw it without errors
	_check(missing.is_empty(), "%d boost cards: on her while active, burst when played %s" % [BoostFx.COLORS.size(), missing])
	var c := await _cards(["shield", "rage", "panino"])
	var f: Fighter = c.f
	var fx: BoostFx = f.get_node("BoostFx")
	_check(f.get_node("BoostFxBack").get_index() < f.body.get_index(), "one layer is drawn behind her")
	c.ui.try_play(2, {})
	_check(fx.bursts.is_empty(), "a card that is no boost: no burst")
	c.ui.try_play(0, {})
	await _frames(50)
	_check(fx.bursts.is_empty() and fx.active().size() == 1 and "shield" in fx.active(),"the burst ends, the boost stays")
	f.shield = 0
	_check(fx.active().is_empty(), "shield used up: its effect is gone")
	seed(5)
	var want := randi()
	seed(5)
	fx.burst("rage")
	f.add_rage(1)
	EatFx.start(f, "panino")
	await _frames(5)
	_check(randi() == want, "the drawings never touch the shared random numbers (online stays in sync)")

## Food cards: eating sound and gesture, also when the play comes from the other player's game.
func _test_eating() -> void:
	print("eating")
	var sfx = root.get_node("Sfx")
	for id in ["panino", "merenda"]:
		var c := await _cards([id])
		var f: Fighter = c.f
		c.game.add_mana(c.game.MAX_MANA)
		sfx.played.clear()
		c.ui.run_play({"play": 0, "id": id})             # how Net runs a play on both games
		_check("eat" in sfx.played and f.has_node("EatFx"), "%s: eating sound + gesture" % id)
		var e: EatFx = f.get_node("EatFx")
		await _frames(9)
		_check(e.lift() == 1.0 and e.bites() >= 1, "after 0.15 s it is at her mouth")
		await _frames(12)
		_check(not f.has_node("EatFx"), "after 0.3 s it is over")

func _test_hurt_cue() -> void:
	print("hurt cue: red flash + squash, red scraps, red strokes at the screen edges")
	var feel = root.get_node("Feel")
	await _load_level()
	var f: Fighter = _main.get_node("Fighter")
	await _frames(5)
	feel.enabled = true
	var scraps := func(): return f.get_parent().get_children().filter(func(n): return n is HitScraps).size()
	f.block_hits = 1
	f.take_damage(2)
	_check(feel.hurt_left == 0.0 and not feel.hurt_edge.visible and scraps.call() == 0, "a blocked hit shows no hurt cue")
	f.max_health = 100
	f.heal_full()
	f.take_damage(1)
	var one: float = f.sprite.modulate.g
	_check(is_equal_approx(feel.hurt_strength, 0.25) and one > 0.7 and one < 1.0, "1 damage: a quarter of the red (%.2f)" % feel.hurt_strength)
	_check(f.sprite.scale.x > 1.1 and feel.hurt_edge.visible and scraps.call() == 1, "she squashes, strokes show, scraps fly off her")
	await _frames(6)
	_check(f.sprite.modulate.g < 1.0 and feel.hurt_edge.left > 0.3, "the cue is still on screen 6 frames later (%.2f s left)" % feel.hurt_edge.left)
	f.take_damage(2)
	_check(is_equal_approx(feel.hurt_edge.strength, 0.75), "2 more within the second add up: 3 damage = three quarters")
	f.take_damage(1)
	_check(feel.hurt_edge.strength == 1.0 and f.sprite.modulate.is_equal_approx(feel.HURT_TINT), "more than 3 within a second = full red")
	await _frames(70)
	f.take_damage(1)
	_check(is_equal_approx(feel.hurt_strength, 0.25), "after a second old hits no longer count")
	await _frames(60)
	_check(f.sprite.modulate == Color.WHITE and f.sprite.scale == Vector2.ONE, "she is back to normal after it")
	_check(not feel.hurt_edge.visible and scraps.call() == 0, "strokes and scraps are gone")
	feel.reset()
	feel.enabled = false

func _test_windup() -> void:
	print("wind-up: enemies hold the wound-up pose before attacking")
	var k := PencilKnight.new()
	var f := Fighter.new()
	f.position = Vector2(300, 0)
	root.add_child(f)
	root.add_child(k)
	Mob.windup_scale = 1.0
	k.activate(f)
	await _frames(80)                        # 1.33 s: past the old launch time (1.2 s)
	_check(k.charges == 0 and k.windup_left > 0.0 and is_equal_approx(k.loop_t, 1.16), "the knight is still leaned back (%.2f s left)" % k.windup_left)
	_check(k.velocity == Vector2.ZERO, "and stands still while he winds up")
	await _frames(35)                        # 1.92 s: 1.2 + 0.7 s hold = launch at 1.9 s
	_check(k.charges == 1, "then he charges")
	Mob.windup_scale = 0.0
	k.queue_free()
	f.queue_free()
	await _frames(2)

func _test_combat_feel() -> void:
	print("combat feel: mouse aim, dash buffer, quick start / stop, hit scraps")
	await _load_level()
	var f: Fighter = _main.get_node("Fighter")
	f.teleport_to(Vector2(640, 360))
	await _frames(70)
	# quick start / stop: not instant, but full speed within a few frames
	Input.action_press("fighter_right")
	await _frames(1)
	var v1 := f.velocity.x
	await _frames(8)
	var v9 := f.velocity.x
	Input.action_release("fighter_right")
	await _frames(1)
	var s1 := f.velocity.x
	await _frames(6)
	_check(v1 > 0.0 and v1 < f.move_speed, "walking eases in on the first frame (%.0f px/s)" % v1)
	_check(is_equal_approx(v9, f.move_speed), "full walking speed within 9 frames (%.0f)" % v9)
	_check(s1 > 0.0 and s1 < f.move_speed, "letting go slows her, not an instant stop (%.0f)" % s1)
	_check(f.velocity == Vector2.ZERO, "stopped within 7 frames")
	await _frames(60)
	# mouse aim: with the mouse in use, a swing faces the cursor (cursor far left of her)
	f.facing = Vector2.RIGHT
	await _mouse("move", Vector2(20, 300))
	_check(f.aim_with_mouse, "mouse movement turns mouse aim on")
	await _press("fighter_attack_1")
	_check(f.facing.x < -0.5, "the swing faces the cursor (facing %s)" % f.facing)
	Input.action_press("fighter_right")
	await _frames(3)
	_check(f.facing.x < -0.5 or not f.is_attacking(), "walking does not turn her mid-swing with mouse aim")
	Input.action_release("fighter_right")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	root.push_input(pad, true)
	pad = pad.duplicate()
	pad.pressed = false
	root.push_input(pad, true)
	await _frames(2)
	_check(not f.aim_with_mouse, "pad input turns mouse aim off")
	await _frames(90)
	f.facing = Vector2.RIGHT
	await _press("fighter_attack_1")
	_check(f.facing.x > 0.5, "without mouse aim the swing keeps the walk facing")
	await _frames(90)
	# dash buffer: a dash pressed just before the cooldown ends comes out on its own
	var dashes := [0]
	f.dashed.connect(func(_d): dashes[0] += 1)
	await _press("fighter_dash")
	await _frames(int(Fighter.PLACEHOLDER_DASH_COOLDOWN * 60) - 6)
	await _press("fighter_dash")
	var right_after: int = dashes[0]
	await _frames(10)
	_check(right_after == 1 and dashes[0] == 2, "a dash pressed during the cooldown comes out when it ends (%d, %d)" % [right_after, dashes[0]])
	await _frames(60)
	await _press("fighter_dash")
	await _frames(3)
	await _press("fighter_dash")
	await _frames(40)
	_check(dashes[0] == 3, "a dash pressed far too early is dropped, not saved (%d)" % dashes[0])
	# hit scraps: a hit mob leaves ink and paper scraps that fade
	await _frames(60)
	f.facing = Vector2.RIGHT
	var mob := await _mob_in_arena("goblin_judges", f.global_position + Vector2(40, 0), f)
	mob.take_damage(1)
	var scraps := _main.get_children().filter(func(n): return n is HitScraps)
	_check(scraps.size() == 1, "a hit mob spawns ink + paper scraps (%d)" % scraps.size())
	await _frames(40)
	_check(_main.get_children().filter(func(n): return n is HitScraps).is_empty(), "the scraps fade away")
	mob.queue_free()
func _test_birthday_party() -> void:
	print("A11: birthday party, wish, Act III stub")
	var c := await _kinder()
	var d: Dungeon = c.d
	var f = c.f
	var game = c.game
	_check(not game.party_ready and _main.progress().party == false, "no party at the start")
	for r in d.floors[1].rooms:
		if r.id != "pista":
			d.cleared[r.id] = true
	d.go_to_floor(1, d.arrival_tile(1))
	await _frames(2)
	var guard := 0
	while not d.cleared.has("pista") and guard < 30:
		guard += 1
		for mob in d.view.living_mobs("pista"):
			mob.execute()
		await _frames(2)
	_check(game.party_ready, "clearing the last playground area starts the party")
	var call = f.get_node_or_null("PartyCall")
	_check(call != null and call.visible, "Bimba hears it (a bubble)")
	_check(_main.progress().party == true, "the party flag is in the progress for a rejoin")
	# back inside: the Ingresso is decorated
	d.go_to_floor(0, Vector2i(10, 17))
	await _frames(2)
	var party = d.view.get_node_or_null("BirthdayParty")
	_check(party != null, "the Ingresso throws the party")
	if party == null:
		return
	_check(party.guests.size() == 13, "13 guests (%d)" % party.guests.size())
	var ids: Array = party.guests.map(func(g): return g.mob_id)
	_check(ids.has("toy_chest") and ids.has("snail") and ids.has("glue_bottle"), "one of each Act II mob + the Baule Mio-Mio")
	_check(party.guests.all(func(g): return not g.is_in_group("enemies") and g.hat != "" and g.sprite.texture != null),
		"guests wear hats and can't be hit")
	_check(party.has_node("Confetti") and party.phase == BirthdayParty.Phase.WAITING, "confetti falls, nothing starts outside")
	_check(not f.silenced, "outside the Ingresso weapons still work")
	# walk in: the dialogue
	f.teleport_to(FloorView.tile_center(Vector2i(11, 21)))
	await _frames(2)
	_check(party.phase == BirthdayParty.Phase.DIALOGUE and f.silenced, "walking in starts the dialogue, weapons off")
	_check(_main.get_node("Cards").process_mode == Node.PROCESS_MODE_DISABLED, "no card can be played at the party")
	_check(not party.ask_next(), "a press right away does not skip it")
	await _frames(30)
	_check(party.ask_next(), "a press moves the dialogue on")
	await _frames(1)
	_check(party.phase == BirthdayParty.Phase.WALK, "dialogue over: free to walk")
	# a guest talks, then the cake
	var g = party.guests[0]
	f.teleport_to(party.to_global(g.position + (party.cake_pos - g.position).normalized() * 50.0))
	await _frames(1)
	await _press("fighter_interact")
	_check(g.bubble.visible, "interact near a guest: it talks")
	f.teleport_to(party.to_global(party.cake_pos + Vector2(0, -80)))
	await _frames(1)
	await _press("fighter_interact")
	_check(party.phase == BirthdayParty.Phase.WISH, "interact at the cake: the wish panel")
	await _frames(30)
	party.ask_next()
	await _frames(1)
	_check(party.phase == BirthdayParty.Phase.BLOW and party.candles_lit > 0, "confirm: blowing the candles")
	await _frames_until(func(): return party.candles_lit == 0, 300)
	_check(party.candles_lit == 0, "the candles go out one by one")
	await _frames(5)
	_check(party.guests.all(func(g2): return g2.bubble.visible), "the guests cheer")
	await _frames_until(func(): return party.phase == BirthdayParty.Phase.FADE, 300)
	await _frames(30)
	_check(party.darkness() > 0.1 and party.darkness() < 1.0, "the screen fades to black")
	await _frames_until(func(): return party.phase == BirthdayParty.Phase.OUTRO, 300)
	_check(party.darkness() == 1.0 and party.shown_outro().length() < party.outro_text().length(), "narration typed letter by letter")
	_check(not party.ask_next(), "no skipping a screen while it is typed")
	await _frames_until(func(): return party.can_confirm(), 600)
	party.ask_next()
	await _frames(1)
	_check(party.phase == BirthdayParty.Phase.TITLE, "last screen -> ATTO III")
	var act2_main := _main
	await _frames_until(func(): return current_scene != null and current_scene.scene_file_path == "res://scenes/level_3.tscn", 400)
	_main = current_scene
	act2_main.queue_free()
	await _frames(2)
	_check(_main != null and _main.scene_file_path == "res://scenes/level_3.tscn" and game.act == 3, "Act III loads (level 3)")
	if _main and _main.has_node("Dungeon"):
		var d3: Dungeon = _main.get_node("Dungeon")
		_check(d3.floors[0].name == "La Scuola Elementare" and not game.party_ready, "Act III stub: one empty classroom, party over")
		_check(not _main.fighter.silenced and _main.get_node("Cards").process_mode != Node.PROCESS_MODE_DISABLED, "weapons and cards work again")
	_check(root.get_node("Net").scene_for_act(3) == "res://scenes/level_3.tscn", "online: act 3 maps to level 3")
