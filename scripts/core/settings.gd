extends Node
## Player options (menu > Options, or Esc in game). Autoload name: Settings.
## Sound always starts OFF on every launch (game rule); only the volume, fullscreen and debug-help choices are saved.
## Headless runs (tests) never read or write the file, so a saved choice can't change a test.

signal changed

const PATH := "user://settings.cfg"
const MIN_VOLUME := 0.001       # the dial goes down to 0.1%
const DEFAULT_VOLUME := 0.3     # 30% of the engine default (same as Game.DEFAULT_VOLUME)

var sound_on := false
var volume := DEFAULT_VOLUME
var fullscreen := false
var show_debug_help := false    # the F-key cheat list at the top of the game screen

func _ready() -> void:
	if not _headless():
		var cfg := ConfigFile.new()
		if cfg.load(PATH) == OK:
			volume = clampf(cfg.get_value("audio", "volume", DEFAULT_VOLUME), MIN_VOLUME, 1.0)
			fullscreen = cfg.get_value("video", "fullscreen", false)
			show_debug_help = cfg.get_value("game", "debug_help", false)
	apply()

func set_sound(on: bool) -> void:
	sound_on = on
	_changed()

func set_volume(v: float) -> void:
	volume = clampf(v, MIN_VOLUME, 1.0)
	_changed()

func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_changed()

func set_debug_help(on: bool) -> void:
	show_debug_help = on
	_changed()

func apply() -> void:
	var master := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(master, linear_to_db(volume))
	AudioServer.set_bus_mute(master, not sound_on)
	if not _headless() and OS.get_name() != "Web":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and (fullscreen or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN):
			DisplayServer.window_set_mode(want)

func _changed() -> void:
	apply()
	if not _headless():
		var cfg := ConfigFile.new()
		cfg.set_value("audio", "volume", volume)
		cfg.set_value("video", "fullscreen", fullscreen)
		cfg.set_value("game", "debug_help", show_debug_help)
		cfg.save(PATH)
	changed.emit()

func _headless() -> bool:
	return DisplayServer.get_name() == "headless"
