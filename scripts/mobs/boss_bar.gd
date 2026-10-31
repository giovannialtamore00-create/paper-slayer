extends CanvasLayer
class_name BossBar
## Boss health bar across the top of the screen (pen outline on paper, red ink fill), with the boss's name.

const PLACEHOLDER_NAME := "BOOK GOLEM"
const INK := Color(0.13, 0.23, 0.55)
const TOP := 40.0

var boss: Mob
var _c: Control

func _ready() -> void:
	layer = 5
	_c = Control.new()
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.draw.connect(_draw_bar)
	add_child(_c)

func _process(_delta: float) -> void:
	_c.queue_redraw()

func _draw_bar() -> void:
	if not is_instance_valid(boss) or boss.health <= 0:
		return
	var vw := _c.get_viewport_rect().size
	var w := minf(560.0, vw.x * 0.6)
	var r := Rect2(Vector2((vw.x - w) * 0.5, TOP), Vector2(w, 14))
	var font := ThemeDB.fallback_font
	_c.draw_string(font, Vector2(r.position.x, r.position.y - 6), PLACEHOLDER_NAME, HORIZONTAL_ALIGNMENT_CENTER, w, 18, INK)
	_c.draw_rect(r, Color(0.98, 0.96, 0.9, 0.95))
	_c.draw_rect(Rect2(r.position, Vector2(w * boss.health / boss.max_health, r.size.y)), Color(0.75, 0.2, 0.2))
	_c.draw_rect(r, INK, false, 2.0)
