extends Control
class_name OptionsPanel
## Options page (start menu and in-game pause menu): sound on/off, volume, fullscreen, debug keys on screen.
## Changes apply at once through the Settings autoload. Emits `closed` on Back / Esc.

signal closed

var sound_btn: PaperButton
var volume_slider: HSlider
var volume_label: Label
var fullscreen_btn: PaperButton
var debug_btn: PaperButton
var back_btn: PaperButton

func _ready() -> void:
	theme = PaperUI.theme()
	custom_minimum_size = Vector2(520, 400)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 44
	box.offset_right = -36
	box.offset_top = 28
	box.offset_bottom = -24
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	var title := Label.new()
	title.text = "Options"
	title.add_theme_font_size_override("font_size", 34)
	box.add_child(title)
	sound_btn = PaperButton.new("", func(): Settings.set_sound(not Settings.sound_on))
	box.add_child(sound_btn)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var vl := Label.new()
	vl.text = "Volume"
	vl.custom_minimum_size.x = 96
	row.add_child(vl)
	volume_slider = HSlider.new()
	volume_slider.min_value = Settings.MIN_VOLUME * 100.0
	volume_slider.max_value = 100.0
	volume_slider.step = 0.1
	volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	volume_slider.value_changed.connect(func(v): Settings.set_volume(v / 100.0))
	row.add_child(volume_slider)
	volume_label = Label.new()
	volume_label.custom_minimum_size.x = 70
	volume_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(volume_label)
	box.add_child(row)
	fullscreen_btn = PaperButton.new("", func(): Settings.set_fullscreen(not Settings.fullscreen))
	fullscreen_btn.visible = OS.get_name() != "Web"
	box.add_child(fullscreen_btn)
	debug_btn = PaperButton.new("", func(): Settings.set_debug_help(not Settings.show_debug_help))
	box.add_child(debug_btn)
	var note := Label.new()
	note.text = "Sound always starts off when the game opens."
	note.add_theme_font_size_override("font_size", 15)
	note.add_theme_color_override("font_color", PaperUI.PENCIL)
	box.add_child(note)
	back_btn = PaperButton.new("Back", func(): closed.emit())
	box.add_child(back_btn)
	Settings.changed.connect(_refresh)
	_refresh()

func open() -> void:
	visible = true
	sound_btn.grab_focus.call_deferred()

func _refresh() -> void:
	sound_btn.text = "Sound: %s" % ("on" if Settings.sound_on else "off")
	volume_slider.set_value_no_signal(Settings.volume * 100.0)
	volume_label.text = ("%.1f%%" if Settings.volume < 0.1 else "%d%%") % (Settings.volume * 100.0 if Settings.volume < 0.1 else roundi(Settings.volume * 100.0))
	fullscreen_btn.text = "Fullscreen: %s" % ("on" if Settings.fullscreen else "off")
	debug_btn.text = "Cheat keys on screen: %s" % ("on" if Settings.show_debug_help else "off")

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()

func _draw() -> void:
	# an index card pinned on the page
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r.grow(4), Color(0, 0, 0, 0.08))
	draw_rect(r, Color(1.0, 0.995, 0.97))
	var y := 78.0
	while y < size.y - 10:
		draw_line(Vector2(10, y), Vector2(size.x - 10, y), PaperUI.LINE, 1.0)
		y += 30.0
	draw_line(Vector2(0, 66), Vector2(size.x, 66), PaperUI.MARGIN_RED, 1.5)
	PaperUI.ink_rect(self, r, PaperUI.INK, 2.0)
