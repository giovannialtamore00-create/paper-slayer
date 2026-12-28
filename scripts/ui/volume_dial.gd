extends Control
class_name VolumeDial
## Round volume knob in ink. Turn it: drag around it, mouse wheel, or left / right when focused. Click the middle
## (or Enter) = sound on/off. Turning it also switches the sound on, otherwise it would seem broken.
## Used big on the Options page and small (`compact`) at the top right of the screen.

const MIN_VOLUME := preload("res://scripts/core/settings.gd").MIN_VOLUME
const START_ANGLE := deg_to_rad(135.0)     # 0.1%, bottom left
const SWEEP := deg_to_rad(270.0)           # clockwise to 100%, bottom right
const TICKS := 11
const STEP := 0.02                         # share of the full turn per wheel notch / key press
const MIDDLE := 0.45                       # share of the radius that is the on/off button

var compact := false
var caption := "":                         # small text under the compact dial (sound board)
	set(v):
		caption = v
		queue_redraw()
var _dragging := false
var _settings: Node                        # the autoload, looked up: Sfx (and the tests) compile before its name exists

func _ready() -> void:
	_settings = get_node("/root/Settings")
	custom_minimum_size = Vector2(56, 56) if compact else Vector2(170, 170)
	size = custom_minimum_size
	focus_mode = Control.FOCUS_NONE if compact else Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_settings.changed.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

## Knob position 0..1 <-> volume 0.1%..100%. Cubic: finer at the quiet end, so quiet levels are easy to set.
static func to_volume(turn: float) -> float:
	return pow(lerpf(pow(MIN_VOLUME, 1.0 / 3.0), 1.0, clampf(turn, 0.0, 1.0)), 3.0)

static func to_turn(volume: float) -> float:
	return clampf(inverse_lerp(pow(MIN_VOLUME, 1.0 / 3.0), 1.0, pow(volume, 1.0 / 3.0)), 0.0, 1.0)

func turn_to(turn: float) -> void:
	_settings.set_volume(to_volume(turn))
	if not _settings.sound_on:
		_settings.set_sound(true)

func _radius() -> float:
	return minf(size.x, size.y) * 0.5 - (4.0 if compact else 14.0)

## The knob position under a point; the gap at the bottom belongs to the nearer end.
func _turn_at(point: Vector2) -> float:
	var a := fposmod((point - size * 0.5).angle() - START_ANGLE, TAU)
	if a > SWEEP:
		return 1.0 if a < (SWEEP + TAU) * 0.5 else 0.0
	return a / SWEEP

func _gui_input(event: InputEvent) -> void:
	var now := to_turn(_settings.volume)
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if not event.pressed:
				_dragging = false
			elif event.position.distance_to(size * 0.5) < _radius() * MIDDLE:
				_settings.set_sound(not _settings.sound_on)
			else:
				_dragging = true
				turn_to(_turn_at(event.position))
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			turn_to(now + STEP)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			turn_to(now - STEP)
		accept_event()
	elif event is InputEventMouseMotion:
		if _dragging:
			var t := _turn_at(event.position)
			if absf(t - now) < 0.7:        # never jump across the gap from quiet to full
				turn_to(t)
			accept_event()
	elif event.is_action_pressed("ui_right", true):
		turn_to(now + STEP)
		accept_event()
	elif event.is_action_pressed("ui_left", true):
		turn_to(now - STEP)
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		_settings.set_sound(not _settings.sound_on)
		accept_event()

func _draw() -> void:
	var c := size * 0.5
	var r := _radius()
	var on: bool = _settings.sound_on
	var ink := PaperUI.INK if on else PaperUI.PENCIL
	var turn := to_turn(_settings.volume)
	var end := START_ANGLE + SWEEP * turn
	if has_focus():
		draw_circle(c, r + 12.0, Color(PaperUI.HIGHLIGHT, 0.6))
	draw_circle(c, r, Color(1.0, 0.995, 0.97))
	var w := 4.0 if compact else 9.0
	draw_arc(c, r - w, START_ANGLE, START_ANGLE + SWEEP, 48, Color(PaperUI.INK, 0.16), w, true)
	if on and turn > 0.0:
		draw_arc(c, r - w, START_ANGLE, end, 48, ink, w, true)
	draw_arc(c, r, 0.0, TAU, 64, ink, 1.5 if compact else 2.0, true)
	if not compact:
		for i in TICKS:
			var d := Vector2.from_angle(START_ANGLE + SWEEP * i / (TICKS - 1))
			draw_line(c + d * (r + 4.0), c + d * (r + 10.0), ink, 1.5, true)
	var dir := Vector2.from_angle(end)
	draw_line(c + dir * r * 0.5, c + dir * (r - w * 0.5), PaperUI.MARGIN_RED if on else ink, 3.0 if compact else 5.0, true)
	var font := ThemeDB.fallback_font
	if compact:
		_draw_speaker(c, 0.8, ink, on)
		if caption != "":
			draw_string(font, Vector2(-80, size.y + 14), caption, HORIZONTAL_ALIGNMENT_RIGHT, size.x + 80, 14, ink)
	else:
		_draw_speaker(c - Vector2(0, 10), 1.1, ink, on)
		draw_string(font, Vector2(0, c.y + 24), percent_text(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, ink)

func percent_text() -> String:
	var p: float = _settings.volume * 100.0
	return "%.1f%%" % p if p < 10.0 else "%d%%" % roundi(p)

func _draw_speaker(at: Vector2, s: float, col: Color, on: bool) -> void:
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(-9, -3) * s, at + Vector2(-5, -3) * s, at + Vector2(1, -8) * s,
		at + Vector2(1, 8) * s, at + Vector2(-5, 3) * s, at + Vector2(-9, 3) * s]), col)
	if on:
		draw_arc(at + Vector2(2, 0) * s, 4.0 * s, -0.9, 0.9, 8, col, 1.5, true)
		draw_arc(at + Vector2(2, 0) * s, 8.0 * s, -0.9, 0.9, 10, col, 1.5, true)
	else:
		draw_line(at + Vector2(4, -4) * s, at + Vector2(10, 4) * s, col, 1.8, true)
		draw_line(at + Vector2(10, -4) * s, at + Vector2(4, 4) * s, col, 1.8, true)
