extends Node2D
## Root of the game. Wires HUD to state and handles restart.
## Debug: run with `-- --shot=<file.png>` to save a screenshot after a few frames and quit.

@onready var fighter: Fighter = $Fighter
@onready var health_label: Label = $HUD/Health
@onready var mana_label: Label = $HUD/Mana

var _shot_path := ""
var _shot_frames := 10

func _ready() -> void:
	Game.reset()
	fighter.health_changed.connect(_on_health_changed)
	Game.mana_changed.connect(_on_mana_changed)
	_on_health_changed(fighter.health, fighter.max_health)
	_on_mana_changed(Game.mana, Game.MAX_MANA)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_path = arg.trim_prefix("--shot=")

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
	if _shot_path != "":
		_shot_frames -= 1
		if _shot_frames == 0:
			get_viewport().get_texture().get_image().save_png(_shot_path)
			get_tree().quit()

func _on_health_changed(health: int, max_health: int) -> void:
	health_label.text = "HP %d/%d" % [health, max_health]

func _on_mana_changed(mana: int, max_mana: int) -> void:
	mana_label.text = "Mana %d/%d" % [mana, max_mana]
