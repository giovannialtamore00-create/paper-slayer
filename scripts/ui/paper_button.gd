extends Button
class_name PaperButton
## Menu button: text written in ink, an ink box drawn around it, a highlighter swipe when hovered or focused.
## The text is drawn here (over the highlighter), so the built-in text is made invisible.

const FONT_SIZE := 22

func _init(label := "", cb := Callable()) -> void:
	text = label
	custom_minimum_size = Vector2(0, 44)
	focus_mode = Control.FOCUS_ALL
	add_theme_font_size_override("font_size", FONT_SIZE)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		add_theme_color_override(c, Color(0, 0, 0, 0))
	if cb.is_valid():
		pressed.connect(cb)
	mouse_entered.connect(func(): if not disabled: grab_focus())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size).grow(-3)
	var lit := (has_focus() or is_hovered()) and not disabled
	if lit:
		PaperUI.highlight(self, r.grow_individual(-4, -6, -4, -6))
	PaperUI.ink_rect(self, r, Color(PaperUI.INK, 0.35 if disabled else (1.0 if lit else 0.6)), 2.5 if lit else 1.8)
	var font := get_theme_font("font")
	var base := (size.y + font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5
	draw_string(font, Vector2(16, base), text, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, FONT_SIZE,
		Color(PaperUI.INK, 0.35 if disabled else 1.0))
	if lit:
		# a little pen tick in front of the focused choice
		var y := size.y * 0.5
		PaperUI.ink_line(self, Vector2(-26, y - 2), Vector2(-18, y + 6), PaperUI.INK, 3.0)
		PaperUI.ink_line(self, Vector2(-18, y + 6), Vector2(-4, y - 10), PaperUI.INK, 3.0)
