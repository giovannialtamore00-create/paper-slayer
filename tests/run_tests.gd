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
	_test_sound_system()
	await _test_fighter_moves()
	await _test_hero_art()
	await _test_fighter_api()
	await _test_snip_combo()
	await _test_left_click_attack()
	await _test_hit_feel()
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
	await _test_death_respawn()
	_test_card_art()
	await _test_author_cards()
	await _test_rotolata_roll()
	await _test_law_cards()
	await _test_law_enemy_cards()
	await _test_appello()
	await _test_weapon_slots()
	await _test_hammer()
	await _test_card_levels()
	await _test_weapon_durability()
	await _test_hammer_throw()
	await _test_terremoto()
	await _test_paper_balls()
	await _test_hammer_wall()
	await _test_fighter_card_sounds()
	await _test_mob_room_sounds()
	await _test_burning_cards()
	await _test_frozen_cards()
	await _test_element_mobs()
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
	_check(sfx.sounds.size() >= 16 and sfx.sounds.has("step") and sfx.sounds.has("tick"), "%d sounds made in code" % sfx.sounds.size())
	var all_ok := true
	for n in sfx.sounds:
		var w: AudioStreamWAV = sfx.sounds[n]
		var secs: float = w.get_length()
		if w.data.size() == 0 or secs <= 0.0 or secs > 1.0:
			all_ok = false
			print("    bad sound ", n, " ", secs)
	_check(all_ok, "every sound has data and lasts under 1 s")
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
	sfx.play_next_on_board()
	_check(sfx.board_name == "snip", "F9 sound board starts at the first sound")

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
	_check(game.mana == game.MAX_MANA, "snips are free")
	await _frames(10)
	await _press("fighter_attack_1")
	_check(f.combo_step == 3, "third press = spin cut")
	_check(front.hits == 3 and behind.hits == 1 and side.hits == 1 and far.hits == 0, "spin cut hits all around, not far away")
	_check(game.mana == game.MAX_MANA - Fighter.PLACEHOLDER_COMBO_MANA, "full combo costs 1 mana")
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
	_check(dummy.hits == 1 and dummy.damage_taken == 1, "snip hits a dummy")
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
	var ms: Array = d.view.npcs.filter(func(n): return n is ProudMom)
	_check(ms.size() == 1, "Proud Mom on the History floor (top floor)")
	var m = ms[0]
	var tile := FloorView.tile_at(m.global_position)
	_check(d.view.room_at(m.global_position) == "hist_gallery" and tile == Vector2i(50, 33), "in the Statue Gallery, bottom-right corner")
	var win: Rect2i = LevelData.FLOORS[2].windows[0]
	_check(win.position.x == 52 and win.size.x == 0 and win.position.y <= 32 and win.end.y >= 31, "a window on the gallery's east wall, up-right of her")
	_check(not d.view.floor_tiles.has(Vector2i(52, 31)) and d.view.floor_tiles.has(Vector2i(51, 31)), "the window sits on the wall line")
	_check(not m.is_in_group("enemies"), "not an enemy")
	_check(m is PhysicsBody2D and m.collision_layer & 1, "solid")
	var f0: Texture2D = m.sprite.texture
	await _frames(10)
	_check(m.sprite.texture != f0, "idle loop animates")
	d.fighter.teleport_to(FloorView.tile_center(Vector2i(40, 26)))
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
	await _press("fighter_interact")
	_check(not m.bubble.is_showing(), "again -> quiet")
	await _press("fighter_interact")
	_check(m.bubble.text == ProudMom.LINES[0], "talking again starts from the first line")
	await _frames(int(ProudMom.PLACEHOLDER_TALK_TIME * 60) + 5)
	_check(not m.bubble.is_showing() and m.line_index == -1, "left alone, the line times out and the dialogue resets")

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
	_check(game.mana == game.MAX_MANA and game.MAX_MANA == 20, "starts full at 20")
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

func _test_deck_basics() -> void:
	print("deck basics")
	await _load_main()
	var deck = _main.deck
	_check(deck.hand.size() == 4, "4 cards drawn at start")
	var total: int = CardLibrary.ids().size() * deck.PLACEHOLDER_COPIES_PER_CARD
	_check(CardLibrary.ids().size() == 28 and deck.draw_pile.size() == total - 4, "%d left in deck (%d total, 28 cards x2)" % [total - 4, total])
	var c := await _cards(["greed", "fast_boost", "rage", "rage"])
	var r = c.deck.play(2, {"fighter": c.f})
	_check(r == 0 and c.game.mana == c.game.MAX_MANA - 3, "play Rage: pays 3 mana")
	_check(c.deck.hand.size() == 3 and c.deck.draw_pile.size() == 5, "played card gone, nothing drawn")
	c.deck.play(0, {"fighter": c.f})
	c.deck.play(0, {"fighter": c.f})
	_check(c.game.mana == c.game.MAX_MANA - 7, "several cards in a row while mana lasts (-3-2-2)")
	# Paid draw: 10% of max mana, hand max 5.
	_check(c.deck.draw_cost() == ceili(c.game.MAX_MANA * 0.1), "a draw costs 10%% of max mana (%d of %d)" % [c.deck.draw_cost(), c.game.MAX_MANA])
	c.game.reset()
	c.deck.hand.assign(["rage", "rage", "rage"])
	c.deck.hand_state.assign([{"burn": 0.0, "frozen": 0.0}, {"burn": 0.0, "frozen": 0.0}, {"burn": 0.0, "frozen": 0.0}])
	var pile_before: int = c.deck.draw_pile.size()
	_check(c.deck.buy_draw() == 0 and c.deck.hand.size() == 4 and c.deck.draw_pile.size() == pile_before - 1
		and c.game.mana == c.game.MAX_MANA - c.deck.draw_cost(), "buy a draw: +1 card, pays the cost")
	c.deck.buy_draw()
	var m: int = c.game.mana
	_check(c.deck.hand.size() == 5 and c.deck.buy_draw() == 1 and c.deck.hand.size() == 5 and c.game.mana == m, "hand full at 5: draw refused, nothing paid")
	_check(c.deck.draw(3) == 0, "no card effect draws past 5 either")
	c.deck.hand.assign(["rage"])
	c.deck.hand_state.assign([{"burn": 0.0, "frozen": 0.0}])
	c.game.add_mana(-c.game.mana)
	_check(c.deck.buy_draw() == 3 and c.deck.hand.size() == 1, "not enough mana: draw refused")
	c.game.reset()
	c.deck.draw_pile.clear()
	_check(c.deck.buy_draw() == 2 and c.game.mana == c.game.MAX_MANA, "empty deck: draw refused, nothing paid")
	c.deck.draw_pile.assign(["heal"])
	c.ui.buy_draw()
	_check(c.deck.hand.size() == 2, "the hand UI draw (Y / Up) buys a card")
	c.deck.draw_pile.assign(["heal"])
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
	_check(deck.hand.size() == mini(before - 1 + 2, deck.MAX_HAND), "Greed draws 2 (hand max 5)")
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
	c.game.add_mana(3 - c.game.MAX_MANA)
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
	_check(c.deck.hand.size() == 1 and c.game.mana == c.game.MAX_MANA - 2, "card gone, no draw, paid 2")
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
	await _frames(60)
	var p: float = c.game.regen_progress()
	_check(p > 0.4 and p < 0.6, "mana line creeps up between points (%.2f after 1 s)" % p)
	await _frames(61)
	_check(c.game.mana == c.game.MAX_MANA - 4, "+1 mana after 2 s (mana=%d)" % c.game.mana)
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
	_clear_all_rooms(d)   # layout walk only: no locks, no mobs (fights are tested apart)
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

## Marks every mob room cleared and rebuilds the current floor (doors open, no mobs).
func _clear_all_rooms(d: Dungeon) -> void:
	for fl in LevelData.FLOORS:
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
		for r in LevelData.FLOORS[fi].rooms:
			var mobs := d.view.living_mobs(r.id)
			_check(mobs.all(func(m): return not m.active), "%s mobs wait until you come in" % r.name)
			await _walk(d, _room_target(d.view, r), {})
			_check(d.view.is_locked(r.id) and r.id in locked, "walking into %s locks it" % r.name)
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

# ---------- M6: the author's first 5 cards ----------

func _fake_enemy(at: Vector2) -> Node2D:
	var e: Node2D = load("res://tests/fake_enemy.gd").new()
	e.global_position = at
	_main.add_child(e)
	return e

func _test_author_cards() -> void:
	print("author's cards: Mudino, Devastazione, Rilassamento, Pioggia graffette")
	_check(CardLibrary.new_ids().all(func(id): return id in CardLibrary.ids()), "the 5 author's cards are in the deck list")
	# Mudino: a pet follows the fighter and says its lines; at most 3 pets.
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
	for i in 4:
		CardLibrary.apply("mudino", {"fighter": f})
	_check(_main.get_children().filter(func(n): return n is Mudino).size() == CardLibrary.PLACEHOLDER_MAX_PETS, "at most %d pets" % CardLibrary.PLACEHOLDER_MAX_PETS)
	# Devastazione: for 15 s hits reach twice as far (pierce through to enemies behind).
	c = await _cards(["devastazione"])
	f = c.f
	f.facing = Vector2.RIGHT
	var near := _fake_enemy(f.global_position + Vector2(50, 0))
	var far := _fake_enemy(f.global_position + Vector2(100, 0))
	f.attack()
	await _frames(80)
	_check(near.hits == 1 and far.hits == 0, "normal snip: only the near enemy")
	c.deck.play(0, {"fighter": f})
	f.attack()
	await _frames(80)
	_check(near.hits == 2 and far.hits == 1, "Devastazione: the snip pierces to the enemy behind")
	_check(c.game.mana == c.game.MAX_MANA - CardLibrary.PLACEHOLDER_COST_DEVASTAZIONE, "hits cost no mana (only the card was paid)")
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
	# Rilassamento: standing still gives +1 mana per second (on top of the normal +1 every 2 s).
	c = await _cards(["rilassamento"])
	f = c.f
	c.deck.play(0, {"fighter": f})
	c.game.add_mana(-c.game.MAX_MANA)
	await _frames(180)  # 3 s still
	var still_gain: int = c.game.mana
	_check(still_gain >= 4, "standing still 3 s: +%d mana (3 card + 1 normal)" % still_gain)
	c.game.add_mana(-c.game.MAX_MANA)
	Input.action_press("fighter_right")
	await _frames(180)  # 3 s walking
	Input.action_release("fighter_right")
	_check(c.game.mana <= 2, "walking: only the normal regen (+%d)" % c.game.mana)
	f.get_node("Effect_rilassamento").time_left = 0.02
	await _frames(3)
	_check(not f.has_node("Effect_rilassamento"), "Rilassamento ends after its time")
	# Pioggia graffette: a clip falls on every enemy on screen, 100 damage each; off-screen ones are spared.
	c = await _cards(["pioggia_graffette"])
	f = c.f
	var a := _fake_enemy(f.global_position + Vector2(-150, 40))
	var b := _fake_enemy(f.global_position + Vector2(180, -60))
	var off := _fake_enemy(f.global_position + Vector2(5000, 0))
	c.deck.play(0, {"fighter": f})
	_check(_main.get_children().filter(func(n): return n is PaperClipRain).size() == 2, "2 paper clips fall (2 enemies on screen)")
	_check(a.hits == 0, "no damage before the clip lands")
	await _frames(30)
	_check(a.damage_taken == 100 and b.damage_taken == 100, "each clip impales for 100")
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
	var m0: int = c.game.mana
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
	var m1: int = c.game.mana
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

func _test_appello() -> void:
	print("Appello and the card UI for Law cards")
	var c := await _cards(["appello", "rage", "ordine"])
	var f: Fighter = c.f
	var ui = c.ui
	var r = c.deck.play(0, {"fighter": f, "pick": "rage"})
	_check(r == 2 and c.game.mana == c.game.MAX_MANA, "Appello with nothing played: refused")
	c.deck.play(c.deck.hand.find("rage"), {"fighter": f})
	_check(c.deck.played == ["rage"], "played cards go to the played pile")
	var m0: int = c.game.mana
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
	print("weapon slots, ability buttons, passive slot")
	var c := await _cards(["martellone", "palline_carta", "lancio_martello", "palla_ombra", "richiamo", "terremoto"])
	var f: Fighter = c.f
	var game = c.game
	_check(f.weapons == ["scissors", "", ""] and f.weapon_action("scissors") == "fighter_attack_1", "scissors sit in slot 1 (Square / J)")
	_check(CardLibrary.refusal("lancio_martello", {"fighter": f}) == "Needs Martellone", "Lancio del martello refused without Martellone")
	_check(CardLibrary.refusal("terremoto", {"fighter": f}) == "Needs Martellone", "Terremoto refused without Martellone")
	game.mana = 10
	c.deck.play(c.deck.hand.find("martellone"), {"fighter": f})
	_check(f.weapons[1] == "martellone" and f.weapon_action("martellone") == "fighter_attack_2" and f.has_node("Hammer"), "Martellone fills slot 2 (Triangle / K)")
	_check(CardLibrary.refusal("martellone", {"fighter": f}) == "", "a second Martellone is allowed (levels up)")
	game.mana = 10
	c.deck.play(c.deck.hand.find("palline_carta"), {"fighter": f})
	_check(f.weapons[2] == "palline" and f.weapon_action("palline") == "fighter_attack_3" and f.has_node("PaperBallGun"), "Palline di carta fills slot 3 (Circle / L)")
	_check(not f.equip_weapon("other"), "all 3 attack slots full: no more weapons")
	var f2_weapons := f.weapons.duplicate()
	f.weapons = ["scissors", "martellone", "x"]
	_check(CardLibrary.refusal("palline_carta", {"fighter": f}) == "All 3 attack slots are full", "weapon card refused when slots are full (stays in hand)")
	f.weapons.assign(f2_weapons)
	game.mana = 10
	c.deck.play(c.deck.hand.find("palla_ombra"), {"fighter": f})
	game.mana = 10
	c.deck.play(c.deck.hand.find("lancio_martello"), {"fighter": f})
	_check(f.ability_buttons == ["palla_ombra", "lancio_martello", "", ""], "abilities fill L2 then R2 in play order (%s)" % [f.ability_buttons])
	_check(f.ability_action("lancio_martello") == "fighter_ability_2", "Lancio del martello on R2 / I")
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
	await _press("fighter_attack_2")
	_check(h.state == Hammer.State.WINDUP and f.move_factor < 1.0, "Triangle starts the wind-up, she slows down")
	await _frames(10)
	_check(e.hits == 0, "no damage during the wind-up")
	await _frames(20)
	_check(e.hits == 1 and e.damage_taken == f.attack_damage * Hammer.PLACEHOLDER_DAMAGE, "the slam hits in front for %d (snip range is %d px, enemy at 85)" % [e.damage_taken, Fighter.PLACEHOLDER_SNIP_RANGE])
	_check(behind.hits == 0, "the slam misses behind her")
	await _frames(20)
	_check(h.state == Hammer.State.READY and f.move_factor == 1.0, "ready again, full speed")
	await _press("fighter_attack_1")
	_check(f.combo_step == 1, "Square still snips with the scissors")
	await _frames(40)
	await _press("fighter_attack_2")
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
	_check(f.card_level("martellone") == 2 and f.weapons.count("martellone") == 1, "second Martellone: level 2, still one slot")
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
	await _press("fighter_attack_2")
	await _frames(40)
	_check(e.hits == 1 and e.damage_taken == ceili(base * 1.2 - 0.0001) and e.damage_taken > base, "level-2 slam deals %d (base %d)" % [e.damage_taken, base])
	var ring := QuakeRing.spawn(f.get_parent(), f.global_position + Vector2(0, 400), f)
	_check(ring.damage == ceili(QuakeRing.PLACEHOLDER_DAMAGE * 1.2 - 0.0001), "level-2 Terremoto ring deals %d" % ring.damage)
	# Timed card: Devastazione twice = 30 s, level 2; snips +20%; used up -> level gone.
	var eff := TimedEffect.start(f, "devastazione")
	eff.time_left = 5.0
	TimedEffect.start(f, "devastazione")
	_check(is_equal_approx(eff.time_left, 5.0 + TimedEffect.PLACEHOLDER_DEVASTAZIONE_TIME) and f.card_level("devastazione") == 2, "second Devastazione adds a full 15 s (%.1f left), level 2" % eff.time_left)
	var d := _enemy_at(f.global_position + Vector2(40, 0))
	f.attack()
	await _frames(20)
	var snip := f.attack_damage * Fighter.PLACEHOLDER_SCISSOR_DAMAGE
	_check(d.damage_taken == ceili(snip * 1.2 - 0.0001), "level-2 Devastazione snip deals %d (base %d)" % [d.damage_taken, snip])
	eff.time_left = 0.02
	await _frames(3)
	_check(f.card_level("devastazione") == 0, "Devastazione over: level resets")

func _test_weapon_durability() -> void:
	print("weapon durability: each attack uses 1, breaks at 0")
	var f := await _load_main()
	var dur := Fighter.PLACEHOLDER_WEAPON_DURABILITY
	_check(not f.weapon_uses.has("scissors"), "scissors have no durability (never break)")
	CardLibrary.apply("martellone", {"fighter": f})
	var h: Hammer = f.get_node("Hammer")
	_check(f.weapon_uses["martellone"] == dur, "Martellone starts with %d uses" % dur)
	await _press("fighter_attack_2")
	await _frames(40)
	_check(f.weapon_uses["martellone"] == dur - 1, "one real slam uses 1 (%d left)" % f.weapon_uses["martellone"])
	CardLibrary.apply("martellone", {"fighter": f})
	_check(f.weapon_uses["martellone"] == 2 * dur - 1 and f.card_level("martellone") == 2, "duplicate Martellone: +%d uses, level 2" % dur)
	h.quake = true
	f.card_levels["terremoto"] = 1
	var broke := []
	f.weapon_broke.connect(func(w): broke.append(w))
	for i in 2 * dur - 2:
		h._slam()
	_check(f.weapons[1] == "martellone" and f.weapon_uses["martellone"] == 1, "one use left, still in slot 2")
	h._slam()
	_check(broke == ["martellone"] and f.weapons == ["scissors", "", ""] and not f.has_node("Hammer"), "last slam breaks it: slot 2 empty, hammer gone")
	_check(f.card_level("martellone") == 0 and f.card_level("terremoto") == 0, "broken: Martellone and Terremoto levels lost")
	_check(f.move_factor == 1.0, "full speed after the break")
	await _press("fighter_attack_2")
	await _frames(2)
	_check(not is_instance_valid(h) and f.weapons[1] == "", "the broken hammer is gone, Triangle does nothing")
	CardLibrary.apply("martellone", {"fighter": f})
	_check(f.weapons[1] == "martellone" and f.has_node("Hammer") and f.weapon_uses["martellone"] == dur and not f.get_node("Hammer").quake, "played again: new hammer, %d uses, no Terremoto" % dur)
	# Paper balls: each shot uses 1.
	CardLibrary.apply("palline_carta", {"fighter": f})
	var gun: PaperBallGun = f.get_node("PaperBallGun")
	for i in dur - 1:
		gun.charging = true
		gun.release()
	_check(f.weapon_uses["palline"] == 1 and f.weapons[2] == "palline", "%d shots: 1 use left" % (dur - 1))
	gun.charging = true
	gun.release()
	_check(f.weapons[2] == "" and not f.has_node("PaperBallGun") and broke.back() == "palline", "last shot breaks the paper ball gun")

func _test_hammer_throw() -> void:
	print("Lancio del martello + Richiamo")
	var f := await _load_main()
	CardLibrary.apply("martellone", {"fighter": f})
	CardLibrary.apply("lancio_martello", {"fighter": f})
	var h: Hammer = f.get_node("Hammer")
	f.facing = Vector2.RIGHT
	var e := _enemy_at(f.global_position + Vector2(200, 0))
	await _press("fighter_ability_1")
	_check(h.state == Hammer.State.AWAY, "L2 / U throws the hammer")
	await _frames(40)
	_check(e.hits == 1, "the thrown hammer hits the enemy on its path")
	var thrown: ThrownHammer = h.flying
	_check(thrown and thrown.lying and thrown.global_position.distance_to(f.global_position) > 300, "without Richiamo it lies where it stopped (%.0f px)" % (thrown.global_position.distance_to(f.global_position) if thrown else 0.0))
	await _press("fighter_attack_2")
	_check(h.state == Hammer.State.AWAY, "its attack slot does nothing while it is away")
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
	await _frames(30)
	_check(_main.get_children().any(func(n): return n is QuakeRing), "the slam makes a quake ring")
	_check(mob.health == mob.max_health - QuakeRing.PLACEHOLDER_DAMAGE, "the ring hurts an enemy the slam missed (%d/%d)" % [mob.health, mob.max_health])
	_check(mob.global_position.distance_to(f.global_position) > d0 + 30, "and knocks it back (%.0f -> %.0f px)" % [d0, mob.global_position.distance_to(f.global_position)])

func _test_paper_balls() -> void:
	print("Palline di carta")
	var f := await _load_main()
	CardLibrary.apply("palline_carta", {"fighter": f})
	var gun: PaperBallGun = f.get_node("PaperBallGun")
	f.facing = Vector2.RIGHT
	var e := _enemy_at(f.global_position + Vector2(320, 0))
	var balls := []
	gun.shot.connect(func(b): balls.append(b))
	await _press("fighter_attack_2")
	_check(balls.size() == 1 and is_equal_approx(balls[0].distance, PaperBallGun.PLACEHOLDER_MIN_DISTANCE), "a tap shoots a short ball (%.0f px)" % (balls[0].distance if balls else 0.0))
	await _frames(40)
	_check(e.hits == 0, "the short ball does not reach 320 px")
	Input.action_press("fighter_attack_2")
	await _frames(70)
	_check(gun.charging and gun.charge == 1.0 and balls.size() == 1, "holding charges, nothing shot yet")
	Input.action_release("fighter_attack_2")
	await _frames(1)
	_check(balls.size() == 2 and is_equal_approx(balls[1].distance, PaperBallGun.PLACEHOLDER_MAX_DISTANCE), "release shoots a full-charge ball (%.0f px)" % (balls[1].distance if balls.size() > 1 else 0.0))
	var y0: float = balls[1].global_position.y
	await _frames(40)
	_check(e.hits == 1 and e.damage_taken == f.attack_damage * PaperBallGun.PLACEHOLDER_MAX_DAMAGE, "it flies straight and hits for %d" % e.damage_taken)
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
	var c := await _cards(["heal", "rage", "shield"])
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
	ui.try_play(deck.hand.find("heal"), {})
	_check("flip" in sfx.played, "card played -> flip")
	heard.call("chime", "Heal played")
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
	await _frames(20)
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
	var c := await _cards(["heal", "rage", "shield"])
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
	_check(deck.hand == ["rage"] and lost.size() == 2 and "heal" in lost and "shield" in deck.burned and deck.burned.size() == 2, "time up: the burning cards are lost, the new one stays")
	_check(not "heal" in deck.draw_pile and not "heal" in deck.played, "burned cards are gone for good")
	# Obiezione blocks the hit: nothing burns.
	c = await _cards(["heal", "rage"])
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
	var c := await _cards(["heal", "rage", "shield"])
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
	var c := await _cards(["heal", "rage", "shield"])
	var f: Fighter = c.f
	var fire := await _mob_in_arena("ember_imp", f.global_position + Vector2(240, 0), f)
	_check(fire is EmberImp and fire.is_in_group("enemies"), "the fire mob spawns as an enemy")
	await _frames(240)
	_check(c.deck.burn_left(0) > 0.0 and f.health < f.max_health, "its fireball hits: the hand burns")
	fire.queue_free()
	c = await _cards(["heal", "rage", "shield"])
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
	await _frames(20)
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
	await _frames(20)
	_check(hole.global_position == hx, "the Paper Hole is never shoved")
	feel.reset()
	feel.enabled = false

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
