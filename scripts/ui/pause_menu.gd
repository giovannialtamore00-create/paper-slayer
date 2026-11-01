extends CanvasLayer
class_name PauseMenu
## In-game pause menu (Esc / pad Start): Resume, Options, Restart, Back to menu, and the cheat-key list.
## Local play pauses the game. Online the game keeps running (both games must stay in step): it is only an overlay,
## and Restart is hidden.

const CHEATS := "F1 the fighter finds a card   F2 lose 3 mana   F3 fighter takes 3 damage\nF4 new cards   F5 Law cards   F6 hammer cards   F7 fire mob   F8 ice mob   F9 boss   R restart"

var panel: Control
var options: OptionsPanel
var resume_btn: PaperButton
var restart_btn: PaperButton
var _box: VBoxContainer

func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

func _ready() -> void:
	panel = Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.theme = PaperUI.theme()
	panel.draw.connect(_draw_backdrop)
	add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	_box.custom_minimum_size = Vector2(360, 0)
	panel.add_child(_box)
	var title := Label.new()
	title.text = "Paused"
	title.add_theme_font_size_override("font_size", 44)
	_box.add_child(title)
	resume_btn = PaperButton.new("Resume", close)
	_box.add_child(resume_btn)
	_box.add_child(PaperButton.new("Options", _open_options))
	restart_btn = PaperButton.new("Restart", _restart)
	_box.add_child(restart_btn)
	_box.add_child(PaperButton.new("Back to menu", _to_menu))
	var cheats := Label.new()
	cheats.text = CHEATS
	cheats.add_theme_font_size_override("font_size", 14)
	cheats.add_theme_color_override("font_color", PaperUI.PENCIL)
	_box.add_child(cheats)
	options = OptionsPanel.new()
	options.visible = false
	options.closed.connect(_close_options)
	panel.add_child(options)

func is_open() -> bool:
	return visible

func open() -> void:
	visible = true
	restart_btn.visible = not Net.online
	_box.visible = true
	options.visible = false
	if not Net.online:
		get_tree().paused = true
	resume_btn.grab_focus.call_deferred()

func close() -> void:
	visible = false
	if not Net.online:
		get_tree().paused = false

func _process(_delta: float) -> void:
	if not visible:
		return
	var sz := panel.size
	_box.position = Vector2((sz.x - _box.size.x) * 0.5, sz.y * 0.18)
	options.size = options.custom_minimum_size
	options.position = (sz - options.size) * 0.5
	panel.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if not visible:
			open()
		elif options.visible:
			_close_options()
		else:
			close()
	elif visible and event.is_action_pressed("ui_cancel") and not options.visible:
		get_viewport().set_input_as_handled()
		close()

func _open_options() -> void:
	_box.visible = false
	options.open()

func _close_options() -> void:
	options.visible = false
	_box.visible = true
	resume_btn.grab_focus()

func _restart() -> void:
	close()
	get_tree().reload_current_scene()

func _to_menu() -> void:
	close()
	if Net.online:
		Net.leave()          # goes back to the menu itself
	else:
		get_tree().change_scene_to_file(Net.MENU_SCENE)

func _draw_backdrop() -> void:
	panel.draw_rect(Rect2(Vector2.ZERO, panel.size), Color(PaperUI.PAPER, 0.82))
	if _box.visible:
		var r := Rect2(_box.position - Vector2(40, 24), _box.size + Vector2(80, 48))
		panel.draw_rect(r, Color(1.0, 0.995, 0.97))
		PaperUI.ink_rect(panel, r, PaperUI.INK, 2.0)
