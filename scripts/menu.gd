extends Control
## Start menu: play both players on this screen, host an online room (get a code), or join one by code.
## Browser test shortcuts: ?host=fighter|cards (&code=ABCD) hosts at once, ?join=ABCD joins at once.

const INK := Color(0.17, 0.29, 0.54)
const RED := Color(0.85, 0.2, 0.2)

var _buttons: Array[Button] = []
var _code_edit: LineEdit
var _status: Label
var _code_label: Label
var _cancel: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(400, 0)
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)
	var title := _label("PAPER SLAYER", 48)
	box.add_child(title)
	box.add_child(_button("Play here (2 players, one screen)", _play_local))
	box.add_child(_label("Online with a friend", 20))
	box.add_child(_button("Host a room - I'm the Fighter", _host.bind(Net.ROLE_FIGHTER)))
	box.add_child(_button("Host a room - I'm the Card player", _host.bind(Net.ROLE_CARDS)))
	var row := HBoxContainer.new()
	_code_edit = LineEdit.new()
	_code_edit.placeholder_text = "Room code"
	_code_edit.max_length = 8
	_code_edit.custom_minimum_size = Vector2(240, 40)
	_code_edit.text_submitted.connect(func(_t): _join())
	row.add_child(_code_edit)
	var join := _button("Join", _join)
	join.custom_minimum_size.x = 150
	row.add_child(join)
	box.add_child(row)
	_code_label = _label("", 56)
	_code_label.add_theme_color_override("font_color", RED)
	box.add_child(_code_label)
	_status = _label("", 18)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(_status)
	_cancel = _button("Cancel", _on_cancel)
	_cancel.visible = false
	box.add_child(_cancel)
	Net.lobby_status.connect(_on_status)
	_url_start.call_deferred()

func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", INK)
	l.add_theme_font_size_override("font_size", size)
	return l

func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 40)
	b.pressed.connect(cb)
	_buttons.append(b)
	return b

func _busy(on: bool) -> void:
	for b in _buttons:
		b.disabled = on
	_code_edit.editable = not on
	_cancel.visible = on
	_cancel.disabled = false

func _play_local() -> void:
	get_tree().change_scene_to_file(Net.GAME_SCENE)

func _host(role: String) -> void:
	_busy(true)
	Net.host(role)
	_code_label.text = Net.code
	_status.text = "Contacting the room server…"

func _join() -> void:
	var c := NetLink.clean_code(_code_edit.text)
	if c.length() < 4:
		_status.text = "Type the 4-letter room code your friend sees."
		return
	_busy(true)
	_code_label.text = ""
	Net.join(c)

func _on_status(text: String) -> void:
	if text == "Room open":
		_status.text = "Give this code to your friend. Waiting for them to join…"
	else:
		_status.text = text
	if Net.link and Net.link.is_lost():
		_busy(false)
		_code_label.text = ""

func _on_cancel() -> void:
	Net.leave()

func _url_start() -> void:
	if Net.url_start_used:      # only on page load, not when coming back to the menu
		return
	Net.url_start_used = true
	for arg in Net._url_args():
		if arg.begins_with("host="):
			_host(arg.trim_prefix("host="))
		elif arg.begins_with("join="):
			_code_edit.text = arg.trim_prefix("join=")
			_join()
