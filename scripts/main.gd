extends Node2D
## Root of the game. Wires HUD to state, builds Player B's deck, handles restart and debug keys.
## Debug: run with `-- --shot=<file.png>` to save a screenshot after a few frames and quit.
## Online (Net): card plays and debug keys become commands that run on both games at the same tick.

@onready var fighter: Fighter = $Fighter
@onready var health_label: Label = $HUD/Health
@onready var stats_label: Label = $HUD/Stats
@onready var hand_ui: CardHandUI = $Cards/CardHand

var deck := Deck.new()
var _shot_path := ""
var _shot_frames := 10

func _ready() -> void:
	Net.attach(self)
	Game.reset()
	deck.setup(CardLibrary.ids(), Deck.PLACEHOLDER_COPIES_PER_CARD, Net.next_seed() if Net.online else -1)
	hand_ui.setup(deck, fighter)
	if Net.resume_progress != null:
		apply_progress(Net.resume_progress)
		Net.resume_progress = null
	fighter.health_changed.connect(_on_health_changed)
	_on_health_changed(fighter.health, fighter.max_health)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_path = arg.trim_prefix("--shot=")
		elif arg == "--showcase":
			_show_new_cards()
		elif arg == "--showcase-law":
			_show_law_cards()

func _exit_tree() -> void:
	Net.detach(self)

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart") and not Net.online:
		get_tree().reload_current_scene()
	var gear: Array = fighter.equipment.values()
	stats_label.text = "DMG %d  ARMOR %d  SPEED %d  %s" % [fighter.attack_damage, fighter.damage_reduction,
		fighter.move_speed, ", ".join(gear + fighter.abilities)]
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
	if cmd.is_empty():
		return
	if Net.running:
		Net.queue_command(cmd)
	else:
		execute_command(cmd)

## Runs a command (a card play or a debug key). Online, Net calls this on both games at the same tick.
func execute_command(cmd: Dictionary) -> void:
	if cmd.has("play"):
		hand_ui.run_play(cmd)
		return
	match cmd.get("debug", ""):
		"add_card": deck.add_card(cmd.id)
		"mana": Game.add_mana(-3)
		"hurt": fighter.take_damage(3)
		"new_cards": _show_new_cards()
		"law_cards": _show_law_cards()

## Debug: the hand becomes the 5 author's cards (to try them quickly).
func _show_new_cards() -> void:
	deck.hand.assign(CardLibrary.new_ids())
	deck.changed.emit()

## Debug: the hand becomes the 11 Law cards.
func _show_law_cards() -> void:
	deck.hand.assign(CardLibrary.law_ids())
	deck.changed.emit()

func _on_health_changed(health: int, max_health: int) -> void:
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

func state_hash() -> int:
	return hash([snapshot(), deck.hand])

## Guest: take the host's numbers after the games drifted apart.
func apply_snapshot(snap: Array) -> void:
	if snap[3] != _floor():
		return
	fighter.global_position = snap[0]
	if fighter.health != snap[1]:
		fighter.health = snap[1]
		fighter.health_changed.emit(fighter.health, fighter.max_health)
	Game.add_mana(snap[2] - Game.mana)
	var mobs := _enemies()
	if mobs.size() == snap[4].size():
		for i in mobs.size():
			mobs[i].global_position = snap[4][i][0]
			mobs[i].health = snap[4][i][1]

## Online rejoin: what both games restart from. Timed card effects end; the room being fought resets
## (fighter back at the floor's arrival point, like after a death). Cleared rooms stay cleared.
func progress() -> Dictionary:
	var d := get_node_or_null("Dungeon")
	var f := fighter
	return {"floor": _floor(), "cleared": d.cleared.keys() if d else [],
		"hp": f.max_health if f.dead else f.health, "max_hp": f.max_health, "speed": f.move_speed,
		"damage": f.attack_damage, "armor": f.damage_reduction, "equipment": f.equipment.duplicate(),
		"abilities": Array(f.abilities), "block": f.block_hits, "next_hit": f.next_hit_multiplier,
		"pets": get_children().filter(func(n): return n is Mudino).size(), "mana": Game.mana,
		"draw": Array(deck.draw_pile), "hand": Array(deck.hand), "played": Array(deck.played),
		"free": deck.free_cards}

func apply_progress(p: Dictionary) -> void:
	if p.is_empty():
		return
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
	for id in p.abilities:
		CardLibrary.apply(id, {"fighter": fighter})     # gives the ability back with its node
	for i in p.pets:
		CardLibrary.apply("mudino", {"fighter": fighter})
	fighter.health_changed.emit(fighter.health, fighter.max_health)
	Game.add_mana(p.mana - Game.mana)
	deck.draw_pile.assign(p.draw)
	deck.hand.assign(p.hand)
	deck.played.assign(p.played)
	deck.free_cards = p.free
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
