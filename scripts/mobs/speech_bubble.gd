extends Node2D
class_name SpeechBubble
## Small combat line over a mob: pops, stays 2 s, disappears. Bottom-centre sits at this node.

signal spoke(line: String)

const PLACEHOLDER_SHOW_TIME := 2.0
const INK := Color(0.12, 0.11, 0.14)
const RED := Color(0.75, 0.22, 0.17)
const FONT_SIZE := 15

var text := ""
var time_left := 0.0
var _shown_for := PLACEHOLDER_SHOW_TIME
var _font: Font = ThemeDB.fallback_font

func _init() -> void:
	z_index = 20
	z_as_relative = false

## `line` may hold "\n" for more rows; long lines can stay up longer with `show_time`.
func say(line: String, show_time := PLACEHOLDER_SHOW_TIME) -> void:
	text = line
	time_left = show_time
	_shown_for = show_time
	queue_redraw()
	spoke.emit(line)

func is_showing() -> bool:
	return time_left > 0.0

func _process(delta: float) -> void:
	if time_left > 0.0:
		time_left = maxf(time_left - delta, 0.0)
		queue_redraw()

func _draw() -> void:
	if time_left <= 0.0:
		return
	var pop := clampf((_shown_for - time_left) / 0.08, 0.2, 1.0)   # quick pop-in
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * pop)
	var size := _font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
	var box := Rect2(Vector2(-size.x * 0.5 - 10, -size.y - 22), size + Vector2(20, 12))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.99, 0.96)
	sb.border_color = INK
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	draw_style_box(sb, box)
	draw_colored_polygon(PackedVector2Array([Vector2(-6, box.end.y - 2), Vector2(6, box.end.y - 2), Vector2(-2, -2)]), sb.bg_color)
	draw_polyline(PackedVector2Array([Vector2(-6, box.end.y), Vector2(-2, -2), Vector2(6, box.end.y)]), INK, 2.0)
	draw_multiline_string(_font, Vector2(box.position.x + 10, box.position.y + 6 + _font.get_ascent(FONT_SIZE)), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, -1, RED)
