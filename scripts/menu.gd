extends Control
## Start menu, drawn as a notebook page: play both players on this screen, host an online room (get a code),
## join one by code, Options, Quit. Browser test shortcuts: ?host=fighter|cards (&code=ABCD) hosts at once,
## ?join=ABCD joins at once.

const TITLE := "Paper Slashers"
const LEFT := 150.0            # text column starts right of the red margin
const RED := Color(0.85, 0.2, 0.2)

var _buttons: Array[Button] = []
var _code_edit: LineEdit
var _status: Label
var _code_label: Label
var _cancel: Button
var _options: OptionsPanel
var _main_box: VBoxContainer
var _hero: Array[Texture2D] = []
var _mob: Array[Texture2D] = []
var _t := 0.0
var _font: Font = ThemeDB.fallback_font

func _ready() -> void:
	if "--act2" in OS.get_cmdline_user_args():        # debug: straight into Act II
		get_tree().change_scene_to_file.call_deferred(Net.ACT2_SCENE)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = PaperUI.theme()
	_main_box = VBoxContainer.new()
	_main_box.position = Vector2(LEFT, 240)
	_main_box.custom_minimum_size = Vector2(440, 0)
	_main_box.add_theme_constant_override("separation", 10)
	add_child(_main_box)
	var play := _button("Play on this screen (2 players)", _play_local)
	_main_box.add_child(play)
	_main_box.add_child(_button("Solo: you fight, the computer plays cards", _play_solo))
	_main_box.add_child(_button("Solo: you play cards, the computer fights", _play_solo_cards))
	_main_box.add_child(_label("Online with a friend", 17, PaperUI.PENCIL))
	_main_box.add_child(_button("Host a room as the Fighter", _host.bind(Net.ROLE_FIGHTER)))
	_main_box.add_child(_button("Host a room as the Card player", _host.bind(Net.ROLE_CARDS)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_code_edit = LineEdit.new()
	_code_edit.placeholder_text = "Room code"
	_code_edit.max_length = 8
	_code_edit.custom_minimum_size = Vector2(250, 44)
	_code_edit.add_theme_font_size_override("font_size", 22)
	_code_edit.text_submitted.connect(func(_t): _join())
	row.add_child(_code_edit)
	var join := _button("Join", _join)
	join.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(join)
	_main_box.add_child(row)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 6
	_main_box.add_child(spacer)
	_main_box.add_child(_button("Options", _open_options))
	var quit := _button("Quit", func(): get_tree().quit())
	quit.visible = OS.get_name() != "Web"
	_main_box.add_child(quit)
	_code_label = _label("", 56, RED)
	_main_box.add_child(_code_label)
	_status = _label("", 18, PaperUI.INK)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD
	_main_box.add_child(_status)
	_cancel = _button("Cancel", _on_cancel)
	_cancel.visible = false
	_main_box.add_child(_cancel)
	_build_lobby()
	_options = OptionsPanel.new()
	_options.visible = false
	_options.closed.connect(_close_options)
	add_child(_options)
	_load_art()
	Net.lobby_status.connect(_on_status)
	_url_start.call_deferred()
	play.grab_focus.call_deferred()

func _load_art() -> void:
	for i in 48:
		var p := "res://assets/hero/pigtails/idle/frame_%02d.png" % i
		if ResourceLoader.exists(p):
			_hero.append(load(p))
		var m := "res://assets/mobs/goblin_judges/frame_%02d.png" % i
		if ResourceLoader.exists(m):
			_mob.append(load(m))

func _process(delta: float) -> void:
	_t += delta
	_refresh_lobby()
	_debug_shot()
	_options.size = _options.custom_minimum_size
	_options.position = (size - _options.size) * 0.5 + Vector2(0, 40)
	queue_redraw()

## Debug: `-- --shot=<file.png>` saves the menu after a few frames and quits (`--options` opens Options first).
var _shot_frames := 12
func _debug_shot() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--options" and _shot_frames == 12:
			_open_options()
		if arg.begins_with("--shot="):
			_shot_frames -= 1
			if _shot_frames == 0:
				get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--shot="))
				get_tree().quit()

func _label(text: String, size_px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", size_px)
	return l

func _button(text: String, cb: Callable) -> Button:
	var b := PaperButton.new(text, cb)
	_buttons.append(b)
	return b

func _busy(on: bool) -> void:
	for b in _buttons:
		b.disabled = on
	_code_edit.editable = not on
	_cancel.visible = on
	_cancel.disabled = false

func _open_options() -> void:
	_main_box.visible = false
	_options.open()

func _close_options() -> void:
	_options.visible = false
	_main_box.visible = true
	_buttons[0].grab_focus()

func _play_solo_cards() -> void:
	Net.bot_cards = false
	Net.bot_fighter = true
	get_tree().change_scene_to_file(Net.GAME_SCENE)

func _play_solo() -> void:
	Net.bot_cards = true
	Net.bot_fighter = false
	get_tree().change_scene_to_file(Net.GAME_SCENE)

func _play_local() -> void:
	Net.bot_cards = false
	Net.bot_fighter = false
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
		_status.text = "Waiting for a player… Give this code to your friend."
	else:
		_status.text = text
	if Net.reopening or Net.lobby_partner:
		return
	if Net.link == null or Net.link.is_lost():
		_busy(false)
		_code_label.text = ""

func _on_cancel() -> void:
	Net.leave()

# ---------- lobby: both players connected, waiting for Start ----------

var _lobby_box: VBoxContainer
var _lobby_code: Label
var _lobby_roles: Label
var _lobby_wait: Label
var _start: Button

func _build_lobby() -> void:
	_lobby_box = VBoxContainer.new()
	_lobby_box.position = Vector2(LEFT, 240)
	_lobby_box.custom_minimum_size = Vector2(440, 0)
	_lobby_box.add_theme_constant_override("separation", 10)
	_lobby_box.visible = false
	add_child(_lobby_box)
	_lobby_box.add_child(_label("Lobby", 30, PaperUI.INK))
	_lobby_code = _label("", 56, RED)
	_lobby_box.add_child(_lobby_code)
	_lobby_box.add_child(_label("Partner connected", 20, PaperUI.INK))
	_lobby_roles = _label("", 20, PaperUI.INK)
	_lobby_box.add_child(_lobby_roles)
	_start = PaperButton.new("Start", Net.start_game)
	_lobby_box.add_child(_start)
	_lobby_wait = _label("Waiting for host to start…", 20, PaperUI.PENCIL)
	_lobby_box.add_child(_lobby_wait)
	_lobby_box.add_child(PaperButton.new("Leave", _on_cancel))

func _refresh_lobby() -> void:
	var on := Net.lobby_partner and not _options.visible
	if on == _lobby_box.visible:
		return
	_lobby_box.visible = on
	_main_box.visible = not on and not _options.visible
	if not on:
		return
	_lobby_code.text = "ROOM %s" % Net.code
	var me := "you" + (" (host)" if Net.is_host else "")
	var friend := "your friend" + ("" if Net.is_host else " (host)")
	var fighter_is_me := Net.role == Net.ROLE_FIGHTER
	_lobby_roles.text = "Fighter: %s\nCard player: %s" % [me if fighter_is_me else friend, friend if fighter_is_me else me]
	_start.visible = Net.is_host
	_lobby_wait.visible = not Net.is_host
	if Net.is_host:
		_start.grab_focus()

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

# ---------- drawing: notebook page, slashed title, the two players ----------

func _draw() -> void:
	PaperUI.notebook(self, size)
	_draw_title(Vector2(LEFT - 8, 150))
	draw_string(_font, Vector2(LEFT, 196), "A fighter and a card player on one sheet of paper.", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PaperUI.PENCIL)
	if _options.visible:
		return
	var feet := Vector2(size.x * 0.7, size.y * 0.7)
	_shadow(feet, 80.0)
	_shadow(feet + Vector2(210, -6), 70.0)
	if not _hero.is_empty():
		_draw_frame(_hero[int(_t * 12.0) % _hero.size()], feet, 1.6)
	if not _mob.is_empty():
		_draw_frame(_mob[int(_t * 12.0) % _mob.size()], feet + Vector2(210, -6), 1.2)
	draw_string(_font, Vector2(size.x - 300, size.y - 28), "In game, Esc pauses (options too)", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PaperUI.PENCIL)

func _shadow(c: Vector2, w: float) -> void:
	draw_set_transform(c, 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, w * 0.5, Color(PaperUI.INK, 0.12))
	draw_set_transform(Vector2.ZERO)

## A baked sprite frame standing with its bottom middle on `feet`.
func _draw_frame(tex: Texture2D, feet: Vector2, s: float) -> void:
	var sz := tex.get_size() * s
	draw_texture_rect(tex, Rect2(feet - Vector2(sz.x * 0.5, sz.y), sz), false)

## The title written in ink, then cut through by one scissor slash, with the scissors still going.
func _draw_title(pos: Vector2) -> void:
	var fs := 92
	var w := _font.get_string_size(TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	for o in [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1), Vector2.ZERO]:   # thicker pen
		draw_string(_font, pos + o, TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, PaperUI.INK)
	# the cut: a paper-coloured gap across the letters, with a fine edge on each side
	var a := pos + Vector2(-10, 22)
	var b := pos + Vector2(w + 24, -96)
	var n := (b - a).orthogonal().normalized()
	var gap := 4.0
	draw_colored_polygon(PackedVector2Array([a + n * gap, b + n * gap, b - n * gap, a - n * gap]), PaperUI.PAPER)
	draw_line(a + n * gap, b + n * gap, Color(PaperUI.INK, 0.5), 1.0, true)
	draw_line(a - n * gap, b - n * gap, Color(PaperUI.INK, 0.5), 1.0, true)
	# dashed "cut here" line running on past the word, then the scissors
	var dir := (b - a).normalized()
	var t := 0.0
	while t < 60.0:
		draw_line(b + dir * t, b + dir * minf(t + 7.0, 60.0), PaperUI.INK_SOFT, 2.0, true)
		t += 13.0
	_draw_scissors(b + dir * 96.0, dir.angle())

func _draw_scissors(c: Vector2, angle: float) -> void:
	draw_set_transform(c, angle + PI)
	var open := 0.35 + 0.15 * sin(_t * 6.0)
	for s in [-1.0, 1.0]:
		draw_line(Vector2.ZERO, Vector2(-34, 0).rotated(open * s * 0.5), PaperUI.INK, 4.0, true)
		var ring := Vector2(16, 10 * s).rotated(-open * s * 0.3)
		draw_line(Vector2.ZERO, ring, PaperUI.INK, 3.0, true)
		draw_arc(ring + Vector2(7, 3 * s), 8.0, 0, TAU, 16, RED, 3.0, true)
	draw_circle(Vector2.ZERO, 3.0, PaperUI.INK)
	draw_set_transform(Vector2.ZERO)
