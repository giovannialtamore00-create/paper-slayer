extends Node2D
## Root of the game. Wires HUD to state, builds Player B's deck, handles restart and debug keys.
## Debug: run with `-- --shot=<file.png>` to save a screenshot after a few frames and quit.

@onready var fighter: Fighter = $Fighter
@onready var health_label: Label = $HUD/Health
@onready var stats_label: Label = $HUD/Stats
@onready var hand_ui: CardHandUI = $Cards/CardHand

var deck := Deck.new()
var _shot_path := ""
var _shot_frames := 10
var _debug_spawns := 0

func _ready() -> void:
	Game.reset()
	deck.setup(CardLibrary.ids())
	hand_ui.setup(deck, fighter)
	fighter.element_hit.connect(_on_element_hit)
	fighter.health_changed.connect(_on_health_changed)
	_on_health_changed(fighter.health, fighter.max_health)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_path = arg.trim_prefix("--shot=")
		elif arg == "--showcase":
			_show_new_cards()
		elif arg == "--showcase-law":
			_show_law_cards()
		elif arg == "--showcase-hammer":
			_show_hammer_cards()
		elif arg == "--showcase-elements":           # screenshot: a burning hand with one frozen card
			deck.freeze_random_card()
			deck.ignite_hand()
			deck.tick(3.0)                            # 2 s left: shows the char creeping up
			spawn_debug_mob.call_deferred("ember_imp")
			spawn_debug_mob.call_deferred("frost_imp")
		elif arg == "--showcase-durability":          # screenshot: hammer 7 uses left, paper balls 10 (ticks under her)
			CardLibrary.apply("martellone", {"fighter": fighter})
			CardLibrary.apply("palline_carta", {"fighter": fighter})
			fighter.weapon_uses["martellone"] = 7
		elif arg == "--showcase-bidello":            # screenshot (with --floor=2): the Bidello saying his line
			_show_bidello.call_deferred()
		elif arg == "--showcase-mom":                # screenshot (with --floor=2): the Proud Mom by her window
			_show_proud_mom.call_deferred()
		elif arg == "--showcase-scraps":             # screenshot: hit scraps (ink + paper) next to the fighter
			_show_scraps.call_deferred()

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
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
	match event.physical_keycode:
		KEY_F1:
			var ids := CardLibrary.ids()
			deck.add_card(ids[randi() % ids.size()])
		KEY_F2:
			Game.add_mana(-3)
		KEY_F3:
			fighter.take_damage(3)
		KEY_F4:
			_show_new_cards()
		KEY_F5:
			_show_law_cards()
		KEY_F6:
			_show_hammer_cards()
		KEY_F7:
			spawn_debug_mob("ember_imp")
		KEY_F8:
			spawn_debug_mob("frost_imp")

## Fire hit: the whole hand starts burning. Ice hit: one more card freezes.
func _on_element_hit(element: String) -> void:
	if element == "fire":
		deck.ignite_hand()
	elif element == "ice":
		deck.freeze_random_card()

## Debug: a placeholder fire / ice mob appears near the fighter and attacks at once (not part of any room).
func _show_bidello() -> void:
	var dungeon := get_node_or_null("Dungeon") as Dungeon
	for npc in dungeon.view.npcs:
		if npc is Bidello:
			fighter.teleport_to(npc.global_position + Vector2(-70, 0))
			npc.talk()

func _show_proud_mom() -> void:
	var dungeon := get_node_or_null("Dungeon") as Dungeon
	for npc in dungeon.view.npcs:
		if npc is ProudMom:
			fighter.teleport_to(npc.global_position + Vector2(-80, -10))
			npc.talk()

func _show_scraps() -> void:
	for i in 6:
		await get_tree().process_frame     # the dungeon places her first
	for i in 3:
		HitScraps.spawn(self, fighter.global_position + Vector2(80 + 70 * i, -30), Vector2.RIGHT)

func spawn_debug_mob(mob_id: String) -> Mob:
	var dungeon := get_node_or_null("Dungeon") as Dungeon
	var parent: Node = dungeon.view if dungeon and dungeon.view else self
	var mob := FloorView.make_mob(mob_id)
	_debug_spawns += 1
	mob.position = parent.to_local(fighter.global_position + Vector2(260, -100 + 90 * (_debug_spawns % 3)))
	parent.add_child(mob)
	mob.activate(fighter)
	return mob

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

## Debug: the hand becomes the 5 hammer + paper ball cards.
func _show_hammer_cards() -> void:
	deck.hand.assign(CardLibrary.hammer_ids())
	deck.hand_state.clear()
	deck.changed.emit()

func _on_health_changed(health: int, max_health: int) -> void:
	health_label.text = "HP %d/%d" % [health, max_health]
