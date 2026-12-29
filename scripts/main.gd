extends Node2D
## Root of the game. Wires HUD to state, builds Player B's deck, handles restart and debug keys.
## Debug: run with `-- --shot=<file.png>` to save a screenshot after a few frames and quit.
## Online (Net): card plays and debug keys become commands that run on both games at the same tick.

@onready var fighter: Fighter = $Fighter
@onready var health_label: Label = get_node_or_null("HUD/Health")   # old card arena only; the level draws a health bar
@onready var help_label: Label = get_node_or_null("HUD/Help")
var pause_menu: PauseMenu
@onready var stats_label: Label = $HUD/Stats
@onready var hand_ui: CardHandUI = $Cards/CardHand

var deck := Deck.new()
var _shot_path := ""
var _shot_frames := 10
var _debug_spawns := 0

func _ready() -> void:
	Net.attach(self)
	Game.reset()
	deck.setup(CardLibrary.PLACEHOLDER_STARTING_DECK, 1, Net.next_seed() if Net.online else -1)
	hand_ui.setup(deck, fighter)
	if Net.online:      # only drawing and clicks: a click during hit stop or a wait for the partner still counts
		hand_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	fighter.element_hit.connect(_on_element_hit)
	if Net.bot_cards and not Net.online:             # solo: the computer is Player B
		var bot := CardBot.new()
		bot.name = "CardBot"
		bot.setup(self)
		hand_ui.bot_driven = true
		add_child(bot)
	if Net.bot_fighter and not Net.online:           # solo: the computer is Player A, in fights
		var fight_bot := FighterBot.new()
		fight_bot.name = "FighterBot"
		fight_bot.setup(self)
		add_child(fight_bot)
	var intro := false
	if Net.resume_progress != null:
		intro = Net.resume_progress.get("intro", false)
		apply_progress(Net.resume_progress)
		Net.resume_progress = null
	fighter.health_changed.connect(_on_health_changed)
	_on_health_changed(fighter.health, fighter.max_health)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	_on_settings_changed()
	Settings.changed.connect(_on_settings_changed)
	var dungeon := get_node_or_null("Dungeon") as Dungeon
	Game.act = dungeon.act if dungeon else 1
	fighter.set_act(Game.act)                        # Act II: Bimba with the Pastellone in slot 1
	if intro and Game.act == 2:
		show_scissors_popup()
	if dungeon:
		dungeon.loot_smashed.connect(_on_loot_smashed)
		dungeon.room_cleared.connect(_on_room_cleared)
		dungeon.floor_changed.connect(func(_i, _n): _hook_story())
		_hook_story()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_path = arg.trim_prefix("--shot=")
		elif arg.begins_with("--shot-frames="):      # screenshot: how many frames to wait first
			_shot_frames = int(arg.trim_prefix("--shot-frames="))
		elif arg == "--act-break":                   # debug: plays the Act I -> Act II break at once
			start_act_break.call_deferred()
		elif arg == "--forget-cards":                # debug / screenshot: a played-through deck at the "remember one" pick
			for id in CardLibrary.act1_ids():
				deck.add_card(id)
			_show_forget_pick.call_deferred()
		elif arg == "--act2" and Game.act == 1:      # debug: straight into Act II
			go_to_act.call_deferred(2)
		elif arg == "--act3" and Game.act < 3:       # debug: straight into the Act III stub
			go_to_act.call_deferred(3)
		elif arg == "--party":                       # debug (level_2.tscn): playground cleared, outside the party
			_debug_party.call_deferred()
		elif arg.begins_with("--party-phase="):      # screenshot (with --party): the party at that step
			_show_party_phase.call_deferred(int(arg.trim_prefix("--party-phase=")))
		elif arg == "--showcase-crayon":             # screenshot (level_2.tscn): Bimba mid-swipe inside a scribble ring
			_show_crayon.call_deferred()
		elif arg == "--showcase":
			_show_new_cards()
		elif arg == "--showcase-law":
			_show_law_cards()
		elif arg == "--showcase-history":
			_show_history_cards()
		elif arg == "--showcase-hammer":
			_show_hammer_cards()
		elif arg == "--showcase-followers":         # follower cards in hand, a Stagista following the fighter, roaring
			_show_follower_cards()
			CardLibrary.apply.call_deferred("stagista", {"fighter": fighter})
			CardLibrary.apply.call_deferred("ruggito", {"fighter": fighter})
			CardLibrary.apply.call_deferred("incoraggiamento", {"fighter": fighter})
		elif arg == "--boss":                        # screenshot: the boss fight, after his first spell
			go_to_boss.call_deferred()
			_shot_frames = 200
		elif arg == "--showcase-elements":           # screenshot: a burning hand with one frozen card
			deck.freeze_random_card()
			deck.ignite_hand()
			deck.tick(3.0)                            # 2 s left: shows the char creeping up
			spawn_debug_mob.call_deferred("ember_imp")
			spawn_debug_mob.call_deferred("frost_imp")
		elif arg.begins_with("--spawn="):            # debug / screenshot: that mob appears near the fighter, attacking
			spawn_debug_mob.call_deferred(arg.trim_prefix("--spawn="))
		elif arg == "--showcase-soggy":              # screenshot: two soggy cards in hand
			deck.soak_random_card()
			deck.soak_random_card()
		elif arg == "--showcase-chest":              # screenshot (level_2.tscn): the Sala Giochi fight, 2 weapons to steal
			_show_chest.call_deferred()
		elif arg == "--showcase-backpack":            # screenshot: paper balls in hand, scissors and hammer on her back
			CardLibrary.apply("martellone", {"fighter": fighter})
			CardLibrary.apply("palline_carta", {"fighter": fighter})
		elif arg == "--showcase-bidello":            # screenshot (with --floor=2): the Bidello saying his line
			_show_bidello.call_deferred()
		elif arg == "--showcase-mom":                # screenshot (with --floor=3): the Proud Mom by the gate
			_show_proud_mom.call_deferred()
		elif arg == "--showcase-kinder":             # debug / screenshot: the 13 Act II cards in hand
			_show_kinder_cards()
		elif arg.begins_with("--play="):             # debug / screenshot: these cards are played at once, `--play=id,id`
			for id in arg.trim_prefix("--play=").split(","):
				CardLibrary.apply.call_deferred(id, {"fighter": fighter, "deck": deck})
		elif arg.begins_with("--fx="):               # screenshot: the burst / eating of these cards starts over and over
			_loop_card_fx.call_deferred(arg.trim_prefix("--fx=").split(","))
		elif arg == "--showcase-gear":               # screenshot: boots, Mudino, Palla ombra ring, 2 timed effects
			for id in ["fast_boost", "mudino", "palla_ombra", "devastazione", "rilassamento"]:
				CardLibrary.apply(id, {"fighter": fighter})
			fighter.teleport_to(FloorView.tile_center(Vector2i(20, 27)))
			_shot_frames = 40
		elif arg == "--pause-menu":                  # screenshot: the pause menu open (the shot still runs while paused)
			process_mode = Node.PROCESS_MODE_ALWAYS
			pause_menu.open.call_deferred()
		elif arg == "--showcase-loot":               # screenshot (with --floor=1): smashing a pile (x3) + a reward offer
			_show_loot.call_deferred()
		elif arg.begins_with("--showcase-hurt="):    # screenshot: the fighter just took that much damage
			_show_hurt.call_deferred(int(arg.trim_prefix("--showcase-hurt=")))
			_shot_frames = 34
		elif arg == "--showcase-scraps":             # screenshot: hit scraps (ink + paper) next to the fighter
			_show_scraps.call_deferred()

func _on_settings_changed() -> void:
	if help_label:
		help_label.visible = Settings.show_debug_help

const ABILITY_KEYS := ["K", "L", "O", "P"]       # ability buttons (pad Triangle / L2, Circle / R2, L1, R1)
const ITEM_NAMES := {"scissors": "Scissors", "pastellone": "Pastellone", "martellone": "Martellone", "palline": "Palline di carta",
	"fast_boots": "Fast Boots"}

## HUD top left, under the floor name: stats and gear on one line, what each button does on the next.
func _stats_text() -> String:
	var gear := []
	for item in fighter.equipment.values() + Array(fighter.passives):
		gear.append(_item_name(item))
	var line1 := "DMG %d   ARMOR %d   SHIELD %d   SPEED %d" % [fighter.attack_damage, fighter.damage_reduction, fighter.shield, fighter.move_speed]
	if not gear.is_empty():
		line1 += "   ·   " + ", ".join(gear)
	var slots := []
	if fighter.weapon != "":
		slots.append("Click %s" % _item_name(fighter.weapon))
	if not fighter.backpack.is_empty():
		slots.append("(back: %s)" % ", ".join(Array(fighter.backpack).map(_item_name)))
	for i in fighter.ability_buttons.size():
		if fighter.ability_buttons[i] != "":
			slots.append("%s %s" % [ABILITY_KEYS[i], _item_name(fighter.ability_buttons[i])])
	return line1 + "\n" + "   ".join(slots)

func _item_name(id: String) -> String:
	if ITEM_NAMES.has(id):
		return ITEM_NAMES[id]
	for group in [CardLibrary.CARDS, CardLibrary.NEW_CARDS, CardLibrary.LAW_CARDS, CardLibrary.HISTORY_CARDS, CardLibrary.HAMMER_CARDS, CardLibrary.UPGRADE_CARDS, CardLibrary.KINDER_CARDS]:
		if group.has(id):
			return group[id].name
	return id.capitalize()

func _exit_tree() -> void:
	Net.detach(self)

## Burning / frozen cards run on game time, so a card burns away on the same tick on both games online.
func _physics_process(delta: float) -> void:
	if hand_ui.process_mode != Node.PROCESS_MODE_DISABLED:     # stopped behind the act break screen
		deck.tick(delta)
	if Net.online and hand_ui.process_mode == Node.PROCESS_MODE_INHERIT:    # a story screen gave it back
		hand_ui.process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart") and not Net.online and not pause_menu.visible:
		get_tree().reload_current_scene()
	stats_label.text = _stats_text()
	if _shot_path != "":
		_shot_frames -= 1
		if _shot_frames == 0:
			get_viewport().get_texture().get_image().save_png(_shot_path)
			get_tree().quit()

## Debug stand-ins for things the fighter branch will do.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var cmd := {}
	match event.physical_keycode:
		KEY_F1:
			var ids := CardLibrary.ids()
			cmd = {"debug": "add_card", "id": ids[randi() % ids.size()]}
		KEY_F2:
			cmd = {"debug": "mana"}
		KEY_F3:
			cmd = {"debug": "hurt"}
		KEY_F4:
			cmd = {"debug": "new_cards"}
		KEY_F5:
			cmd = {"debug": "law_cards"}
		KEY_F6:
			cmd = {"debug": "hammer_cards"}
		KEY_F7:
			cmd = {"debug": "spawn", "id": "ember_imp"}
		KEY_F8:
			cmd = {"debug": "spawn", "id": "frost_imp"}
		KEY_F9:
			cmd = {"debug": "boss"}
		KEY_F10:
			cmd = {"debug": "follower_cards"}
		KEY_F11:
			cmd = {"debug": "history_cards"}
	if cmd.is_empty():
		return
	if Net.running:
		Net.queue_command(cmd)
	else:
		execute_command(cmd)

## Runs a command (a card play, a card bought or a debug key). Online, Net calls this on both games at the same tick.
func execute_command(cmd: Dictionary) -> void:
	if cmd.has("play"):
		hand_ui.run_play(cmd)
		return
	if cmd.has("draw"):
		hand_ui.run_draw()
		return
	if cmd.has("shred"):
		hand_ui.run_shred()
		return
	if cmd.has("reward"):
		deck.choose_reward(cmd.reward)
		return
	if cmd.has("remember"):
		forget_cards(cmd.remember)
		return
	if cmd.has("popup"):
		close_scissors_popup()
		return
	if cmd.has("party"):
		advance_party()
		return
	match cmd.get("debug", ""):
		"add_card": deck.add_card(cmd.id)
		"mana": Game.add_mana(-3)
		"hurt": fighter.take_damage(3)
		"new_cards": _show_new_cards()
		"law_cards": _show_law_cards()
		"history_cards": _show_history_cards()
		"hammer_cards": _show_hammer_cards()
		"follower_cards": _show_follower_cards()
		"spawn": spawn_debug_mob(cmd.id)
		"boss": go_to_boss()

## Debug (F9 / `--boss`): Law and History count as cleared and the fighter stands in the Great Auditorium,
## so the Book Golem wakes at once.
func go_to_boss() -> void:
	var d := get_node_or_null("Dungeon") as Dungeon
	if d == null or d.act != 1:
		return
	for fi in [1, 2]:
		for r in LevelData.FLOORS[fi].rooms:
			d.cleared[r.id] = true
	d.go_to_floor(0, Vector2i(28, 16))

## Story NPCs on the floor just built: the Proud Mom's last interact starts the act break.
func _hook_story() -> void:
	var d := get_node_or_null("Dungeon") as Dungeon
	_add_party(d)
	for npc in d.view.npcs:
		if npc.has_signal("story_told") and not npc.story_told.is_connected(start_act_break):
			npc.story_told.connect(start_act_break)

## Act I -> Act II: black screen, typed text, act title (ActBreak), then level 2. Everything else stops meanwhile.
func start_act_break() -> void:
	if has_node("ActBreak"):
		return
	var b := ActBreak.new()
	b.name = "ActBreak"
	b.finished.connect(start_forget_cards)
	add_child(b)

## After the act title: the card player forgets the Act I cards and keeps one (ForgetCards panel, over the black
## screen). Owning none skips the panel. Then level 2.
func start_forget_cards() -> void:
	if has_node("ForgetCards"):
		return
	if ForgetCards.options(deck).is_empty():
		forget_cards("")
		return
	var panel := ForgetCards.new()
	panel.name = "ForgetCards"
	panel.setup(deck)
	panel.picked.connect(_on_card_remembered)
	add_child(panel)

func _on_card_remembered(id: String) -> void:
	if Net.running:
		Net.queue_command({"remember": id})      # both games forget at the same tick
	else:
		forget_cards(id)

## Act I cards leave the deck except one copy of `keep` ("" = none), mana is full again, gear is gone (new body),
## and Act II loads.
func forget_cards(keep: String) -> void:
	deck.forget(CardLibrary.act1_ids() + CardLibrary.HAMMER_ONLY_CARDS, keep)
	Game.add_mana(Game.MAX_MANA - Game.mana)
	go_to_act(2, true)

func _show_forget_pick() -> void:
	start_forget_cards()
	var panel := get_node("ForgetCards") as ForgetCards
	panel.phase = ForgetCards.Phase.PICK
	panel.focus = 2

## Loads that act's level. The deck, mana and the fighter's stats and gear come along (the same way an online
## rejoin restarts a game: progress()); the new act starts on its first floor with nothing cleared.
## `new_body`: weapons, ability buttons, passives and pets stay behind (stats and worn gear are kept).
func go_to_act(act: int, new_body := false) -> void:
	var p := progress()
	p.intro = true                                  # the act opens with its pop-up (not saved: a rejoin skips it)
	p.act = act
	p.floor = 0
	p.cleared = []
	if new_body:
		p.weapon = Fighter.BASIC_WEAPONS.get(act, "scissors")
		p.backpack = []
		p.card_levels = {}
		p.passives = []
		p.abilities = []
		p.quake = false
		p.pets = 0
		p.ability_uses = {}
	Net.resume_progress = p
	get_tree().change_scene_to_file(Net.scene_for_act(act))

## Act II start: "scissors are too sharp, take this instead" (ScissorsPopup). The game under it waits.
func show_scissors_popup() -> void:
	if has_node("ScissorsPopup"):
		return
	var popup := ScissorsPopup.new()
	popup.name = "ScissorsPopup"
	popup.dismissed.connect(_on_popup_dismissed)
	add_child(popup)

func _on_popup_dismissed() -> void:
	if Net.running:
		Net.queue_command({"popup": "close"})      # both games go on at the same tick
	else:
		close_scissors_popup()

func close_scissors_popup() -> void:
	var popup := get_node_or_null("ScissorsPopup") as ScissorsPopup
	if popup:
		popup.name = "ScissorsPopup_closed"
		popup.close()

## Fire hit: the whole hand starts burning. Ice hit: one more card freezes.
func _on_element_hit(element: String) -> void:
	if element == "fire":
		deck.ignite_hand()
	elif element == "ice":
		deck.freeze_random_card()
	elif element == "water":                         # the Paperella's jet: one card gets soggy
		deck.soak_random_card()

## Debug: a placeholder fire / ice mob appears near the fighter and attacks at once (not part of any room).
func _show_bidello() -> void:
	var dungeon := get_node_or_null("Dungeon") as Dungeon
	for npc in dungeon.view.npcs:
		if npc is Bidello:
			fighter.teleport_to(npc.global_position + Vector2(-70, 0))
			npc.talk()

func _show_crayon() -> void:
	fighter._spawn_trail(CutTrail.Kind.SPIN, fighter.global_position, fighter.global_position + fighter.facing, 3)
	fighter.attack()

func _show_proud_mom() -> void:
	var dungeon := get_node_or_null("Dungeon") as Dungeon
	for npc in dungeon.view.npcs:
		if npc is ProudMom:
			fighter.teleport_to(npc.global_position + Vector2(-80, -10))
			npc.talk()

func _show_loot() -> void:
	var dungeon := get_node_or_null("Dungeon") as Dungeon
	var pile: DocumentPile = dungeon.view.piles.values()[0]
	fighter.teleport_to(pile.global_position + Vector2(-50, 10))
	for k in 3:
		pile.hit(fighter)
	pile.hits = 34
	deck.add_rewards(2, CardLibrary.ids())
func _show_scraps() -> void:
	for i in 6:
		await get_tree().process_frame     # the dungeon places her first
	for i in 3:
		HitScraps.spawn(self, fighter.global_position + Vector2(80 + 70 * i, -30), Vector2.RIGHT)

func _loop_card_fx(ids: PackedStringArray) -> void:
	for i in 100:
		CardHandUI.show_card_fx(fighter, ids[i % ids.size()])
		await get_tree().create_timer(0.7).timeout

func _show_hurt(amount: int) -> void:
	for i in 28:
		await get_tree().process_frame     # the dungeon places her first
	fighter.take_damage(amount)

func spawn_debug_mob(mob_id: String) -> Mob:
	var dungeon := get_node_or_null("Dungeon") as Dungeon
	var parent: Node = dungeon.view if dungeon and dungeon.view else self
	var mob := FloorView.make_mob(mob_id)
	_debug_spawns += 1
	mob.position = parent.to_local(fighter.global_position + Vector2(260, -100 + 90 * (_debug_spawns % 3)))
	parent.add_child(mob)
	mob.activate(fighter)
	return mob

## Debug: the 4 indoor rooms count as cleared and she stands in the Sala Giochi, next to the Baule Mio-Mio, with
## the Paletta and the Palline di carta.
func _show_chest() -> void:
	var d := get_node("Dungeon") as Dungeon
	for id in ["aula", "bagno", "mensa", "nanna"]:
		d.cleared[id] = true
	d.go_to_floor(0, Vector2i(50, 27))
	for id in ["paletta", "palline_carta"]:
		CardLibrary.apply(id, {"fighter": fighter})

## A loot pile burst. Act I: reward offers. Act II (toy piles): one Act II card not found yet.
func _on_loot_smashed(_room: String, rewards: int) -> void:
	if Game.act == 2:
		deck.find_kinder_card()
	else:
		hand_ui.show_loot(rewards)

## Act II: clearing a playground area (the outdoor floor) drops one more Act II card.
func _on_room_cleared(_room: String) -> void:
	var d := get_node_or_null("Dungeon") as Dungeon
	if Game.act == 2 and d and d.floors[d.floor_index].get("outdoor", false):
		deck.find_kinder_card()
		if not Game.party_ready and PARTY_AREAS.all(func(id): return d.cleared.has(id)):
			start_party_call()

const PARTY_AREAS := ["pista", "prato", "sabbiera", "orto"]   # all cleared -> the Ingresso throws the party (A11)
const PLACEHOLDER_PARTY_CALL := "...musica?"                  # what Bimba hears from inside (author's text later)

## Act II end (A11): the 4 playground areas are cleared. A bell rings and music comes from the Ingresso.
func start_party_call() -> void:
	Game.party_ready = true
	for i in 3:
		get_tree().create_timer(0.25 * i).timeout.connect(func(): Sfx.play("ding", 1.0 + 0.2 * i))
	var bubble := SpeechBubble.new()
	bubble.name = "PartyCall"
	bubble.position = Vector2(0, -90)
	fighter.add_child(bubble)
	bubble.say(PLACEHOLDER_PARTY_CALL)

## The party in the Ingresso (floor 0 of Act II, once `Game.party_ready`).
func _add_party(d: Dungeon) -> void:
	if Game.act != 2 or d.floor_index != 0 or not Game.party_ready or d.view.has_node("BirthdayParty"):
		return
	var party := BirthdayParty.new()
	party.name = "BirthdayParty"
	party.setup(fighter, d.view)
	party.next_asked.connect(_on_party_next)
	party.finished.connect(func(): go_to_act(3))
	d.view.add_child(party)

func _on_party_next() -> void:
	if Net.running:
		Net.queue_command({"party": "next"})     # both games move on at the same tick
	else:
		advance_party()

func advance_party() -> void:
	var d := get_node_or_null("Dungeon") as Dungeon
	var party := d.view.get_node_or_null("BirthdayParty") as BirthdayParty if d else null
	if party:
		party.advance()

## Debug `--party`: the 4 playground areas count as cleared and the fighter is in the hall outside the Ingresso.
func _debug_party() -> void:
	var d := get_node_or_null("Dungeon") as Dungeon
	if d == null or d.act != 2:
		return
	for r in d.floors[1].rooms:
		d.cleared[r.id] = true
	Game.party_ready = true
	d.go_to_floor(0, Vector2i(10, 17))

## Screenshot: the party at step `n` (0 walking among the guests, 1 dialogue, 2 wish, 3 candles out + confetti,
## 4 narration, 5 act title).
func _show_party_phase(n: int) -> void:
	var d := get_node_or_null("Dungeon") as Dungeon
	var party := d.view.get_node_or_null("BirthdayParty") as BirthdayParty if d else null
	if party == null:
		return
	fighter.teleport_to(FloorView.tile_center(Vector2i(11, 22)))
	var phases := [BirthdayParty.Phase.WALK, BirthdayParty.Phase.DIALOGUE, BirthdayParty.Phase.WISH,
		BirthdayParty.Phase.BLOW, BirthdayParty.Phase.OUTRO, BirthdayParty.Phase.TITLE]
	party._set_phase(phases[clampi(n, 0, 5)])
	if n == 0:
		party.guests[0].talk()
	elif n == 3:
		party.t = 2.0                               # all candles out, cheering
	elif n == 4:
		party.t = 0.6                               # halfway typed

## Debug: the hand becomes the 13 Act II cards.
func _show_kinder_cards() -> void:
	deck.hand.assign(CardLibrary.kinder_ids())
	deck.hand_state.clear()
	deck.changed.emit()

## Debug: the hand becomes the 5 author's cards (to try them quickly).
func _show_new_cards() -> void:
	deck.hand.assign(CardLibrary.new_ids())
	deck.hand_state.clear()
	deck.changed.emit()

## Debug: the hand becomes the 11 Law cards.
func _show_law_cards() -> void:
	deck.hand.assign(CardLibrary.law_ids())
	deck.hand_state.clear()
	deck.changed.emit()

## Debug: the hand becomes the 11 History cards.
func _show_history_cards() -> void:
	deck.hand.assign(CardLibrary.history_ids())
	deck.hand_state.clear()
	deck.changed.emit()

## Debug: the hand becomes the 5 hammer + paper ball cards.
func _show_hammer_cards() -> void:
	deck.hand.assign(CardLibrary.hammer_ids())
	deck.hand_state.clear()
	deck.changed.emit()

## Debug: the hand becomes the follower cards (Mudino + the follower group).
func _show_follower_cards() -> void:
	deck.hand.assign(["mudino"] + CardLibrary.follower_ids())
	deck.hand_state.clear()
	deck.changed.emit()

func _on_health_changed(health: int, max_health: int) -> void:
	if health_label:
		health_label.text = "HP %d/%d" % [health, max_health]

# ---------- online: keeping both games the same ----------

func _enemies() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(e): return "health" in e)

## The numbers that matter, the same on both games when they are in sync.
func snapshot() -> Array:
	var mobs := []
	for e in _enemies():
		mobs.append([e.global_position, e.health])
	return [fighter.global_position, fighter.health, Game.mana, _floor(), mobs]

## Everything the guest needs to become the host's game again (sent only when the two drifted apart).
func full_state() -> Dictionary:
	var d := get_node_or_null("Dungeon") as Dungeon
	var mobs := []
	for e in _enemies():
		mobs.append([_mob_key(e), StateCopy.save(e, true)])
	return {"floor": _floor(), "cleared": d.cleared.keys() if d else [], "fighter": StateCopy.save(fighter), "mobs": mobs,
		"game": StateCopy.save(Game), "deck": StateCopy.save(deck, true), "debug_spawns": _debug_spawns}

## Which mob is which on both games: its room and place in the room's list (spawned ones: -1, by kind and order).
func _mob_key(e: Node) -> String:
	return "%s|%s|%s" % [e.get("room_id"), e.get("spawn_index"), (e.get_script() as Script).get_global_name()]

func state_hash() -> int:
	return hash([snapshot(), deck.hand, deck.hand_state])

## Guest: become the host's game again. Mobs already dead there die here, mobs still alive there come back.
func apply_full_state(st: Dictionary) -> void:
	var d := get_node_or_null("Dungeon") as Dungeon
	if d:
		if st.floor != _floor():
			d.cleared.clear()
			for id in st.cleared:
				d.cleared[id] = true
			d.go_to_floor(st.floor, d.arrival_tile(st.floor))
	var mine := {}                                  # key -> own mobs, oldest first
	for e in _enemies():
		mine.get_or_add(_mob_key(e), []).append(e)
	var ordered: Array = []                         # own mobs in the host's order
	for m in st.mobs:
		var v: Dictionary = m[1]
		var e: Node = null
		if not mine.get(m[0], []).is_empty():
			e = mine[m[0]].pop_front()
		elif v.get("mob_id", "") != "":
			e = _bring_back(v)
		if e == null:
			continue
		if e is Mob and v.get("active", false) and not e.active:
			e.activate(fighter)
		elif e is Mob and v.get("notice_left", 0.0) > 0.0 and not e.is_alerted():
			e.alert(fighter, v.notice_left)
		StateCopy.restore(e, v)
		ordered.append(e)
	for list in mine.values():
		for e in list:
			if e is Mob:
				e.execute()                             # its room opens like on any other kill
			else:
				e.queue_free()
	_same_order(ordered)
	if d:
		for id in st.cleared:
			d.cleared[id] = true
	StateCopy.restore(fighter, st.fighter)
	fighter.health_changed.emit(fighter.health, fighter.max_health)
	StateCopy.restore(Game, st.game)
	Game.mana_changed.emit(Game.mana, Game.MAX_MANA)
	StateCopy.restore(deck, st.deck)
	_debug_spawns = st.debug_spawns
	deck.changed.emit()

## A mob the host still has and this game lost.
func _bring_back(v: Dictionary) -> Mob:
	var d := get_node_or_null("Dungeon") as Dungeon
	var e: Mob = d.view.restore_mob(v.room_id, v.spawn_index) if d and d.view else null
	if e:
		return e
	e = FloorView.make_mob(v.mob_id)
	if e == null:
		return null
	e.position = v.position
	if d and d.view and v.room_id != "":
		d.view.adopt_mob(e, v.room_id)
	else:
		(d.view if d and d.view else self as Node).add_child(e)
	return e

## Mobs move and hit in the order they have in the tree, so both games need the same one.
func _same_order(mobs: Array) -> void:
	var by_parent := {}
	for e in mobs:
		by_parent.get_or_add(e.get_parent(), []).append(e)
	for parent in by_parent:
		var places: Array = by_parent[parent].map(func(e): return e.get_index())
		places.sort()
		for i in places.size():
			parent.move_child(by_parent[parent][i], places[i])

## Online rejoin: what both games restart from. Timed card effects end; the room being fought resets
## (fighter back at the floor's arrival point, like after a death). Cleared rooms stay cleared.
func progress() -> Dictionary:
	var d := get_node_or_null("Dungeon")
	var f := fighter
	var gear := f.equipment.duplicate()
	var boots: bool = gear.get("boots") == "fast_boots"      # Fast Boost is timed: it ends too
	gear.erase("boots")
	return {"act": Game.act, "floor": _floor(), "cleared": d.cleared.keys() if d else [],
		"hp": f.max_health if f.dead else f.health, "max_hp": f.max_health,
		"speed": f.move_speed - (CardLibrary.PLACEHOLDER_BOOTS_SPEED if boots else 0.0),
		"damage": f.attack_damage - f.rage_bonus, "armor": f.damage_reduction, "equipment": gear,
		"shield": f.shield, "ability_uses": f.ability_uses.duplicate(),
		"weapon": f.weapon, "backpack": Array(f.backpack), "passives": Array(f.passives),
		# Weapon, ability and passive levels (timed effects end on a restart, and their levels with them).
		"card_levels": _kept_levels(),
		"quake": f.has_node("Hammer") and f.get_node("Hammer").quake,
		"abilities": Array(f.abilities), "block": f.block_hits, "next_hit": f.next_hit_multiplier,
		"pets": get_children().filter(func(n): return n is Mudino).size(), "mana": Game.mana,
		"draw": Array(deck.draw_pile), "hand": Array(deck.hand), "played": Array(deck.played),
		"free": deck.free_cards, "rewards": deck.pending_rewards, "found": deck.found.duplicate(),
		"stolen": f.stolen.duplicate(true),                 # the Baule Mio-Mio still holds them after the rejoin
		"greed": f.card_level("greed"),                     # Greed stays on: its level comes along
		"party": Game.party_ready}

func _kept_levels() -> Dictionary:
	var kept := {}
	for id in fighter.card_levels:
		if id in CardLibrary.LEVELED:
			kept[id] = fighter.card_levels[id]
	return kept

## The held weapon and the ones on her back, as they were. The basic one is always the loaded act's.
func _restore_weapons(p: Dictionary) -> void:
	if not p.has("weapon"):
		return
	var basic: String = Fighter.BASIC_WEAPONS.get(p.get("act", 1), "scissors")
	fighter.weapon = ""
	fighter.backpack.clear()
	for w in p.get("backpack", []):
		if Fighter.is_basic(w):
			fighter.add_weapon(basic)
		else:
			CardLibrary.give_weapon(fighter, w)
	var held: String = p.weapon
	if Fighter.is_basic(held):
		fighter.weapon = basic
	elif held != "":
		CardLibrary.give_weapon(fighter, held)
		fighter.equip_weapon(held)

func apply_progress(p: Dictionary) -> void:
	if p.is_empty():
		return
	fighter.stolen = p.get("stolen", []).duplicate(true)
	Game.party_ready = p.get("party", false) and p.get("act", 1) == 2
	var d := get_node_or_null("Dungeon")
	if d:
		d.cleared.clear()
		for id in p.cleared:
			d.cleared[id] = true
		d.go_to_floor(p.floor, d.arrival_tile(p.floor))
	fighter.max_health = p.max_hp
	fighter.health = p.hp
	fighter.move_speed = p.speed
	fighter.attack_damage = p.damage
	fighter.damage_reduction = p.armor
	fighter.block_hits = p.block
	fighter.next_hit_multiplier = p.next_hit
	for slot in p.equipment:
		fighter.equip(slot, p.equipment[slot])
	if not p.equipment.is_empty():
		CardLibrary._equipment_visual(fighter).queue_redraw()
	_restore_weapons(p)
	if p.get("quake", false) and fighter.has_node("Hammer"):
		fighter.get_node("Hammer").quake = true
	for id in p.get("passives", []):
		CardLibrary.apply(id, {"fighter": fighter})
	for id in p.abilities:
		CardLibrary.apply(id, {"fighter": fighter})     # gives the ability back with its node
	for i in p.pets:
		CardLibrary.apply("mudino", {"fighter": fighter})
	for i in p.get("greed", 0):
		CardLibrary.apply("greed", {"fighter": fighter, "deck": deck})
	fighter.shield = p.get("shield", 0)                     # limited buffs keep their uses left
	fighter.card_levels = p.get("card_levels", {}).duplicate()
	fighter.ability_uses.merge(p.get("ability_uses", {}), true)
	fighter.health_changed.emit(fighter.health, fighter.max_health)
	Game.add_mana(p.mana - Game.mana)
	deck.draw_pile.assign(p.draw)
	deck.hand.assign(p.hand)
	deck.hand_state.clear()                          # burning / frozen marks end on a rejoin
	deck.played.assign(p.played)
	deck.free_cards = p.free
	deck.found.assign(p.get("found", []))            # Act II cards already found stay found
	if p.get("rewards", 0) > 0:                      # loot picks not made yet (new offers)
		deck.add_rewards(p.rewards, CardLibrary.ids())
	deck.changed.emit()

## Browser test hooks (Net): state summary and playing a card at a map point.
func debug_state() -> Dictionary:
	var p := fighter.global_position
	return {"fx": p.x, "fy": p.y, "hp": fighter.health, "mana": Game.mana, "hand": deck.hand,
		"floor": _floor(), "mobs": _enemies().size(), "hash": state_hash(), "played": deck.played}

func debug_play(i: int, target: Vector2) -> void:
	if Net.controls_cards():
		hand_ui.try_play(i, {"target": target})

func _floor() -> int:
	var d := get_node_or_null("Dungeon")
	return d.floor_index if d else 0
