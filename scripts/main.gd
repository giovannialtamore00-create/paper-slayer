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

func _ready() -> void:
	Game.reset()
	deck.setup(CardLibrary.ids())
	hand_ui.setup(deck, fighter)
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

## Debug: the hand becomes the 5 author's cards (to try them quickly).
func _show_new_cards() -> void:
	deck.hand.assign(CardLibrary.new_ids())
	deck.changed.emit()

## Debug: the hand becomes the 11 Law cards.
func _show_law_cards() -> void:
	deck.hand.assign(CardLibrary.law_ids())
	deck.changed.emit()

## Debug: the hand becomes the 5 hammer + paper ball cards.
func _show_hammer_cards() -> void:
	deck.hand.assign(CardLibrary.hammer_ids())
	deck.changed.emit()

func _on_health_changed(health: int, max_health: int) -> void:
	health_label.text = "HP %d/%d" % [health, max_health]
