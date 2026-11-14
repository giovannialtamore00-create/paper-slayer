extends CanvasLayer
class_name ScissorsPopup
## Act II, the very start (PAPER_SLAYER_ACT2.md section 2): a paper panel says the scissors are too sharp and hands
## over the Pastellone. Added by main.gd; the fighter, the dungeon and the cards stop under it.
## First line, then after a moment the second line with the Pastellone drawn; from then any key, pad button or
## click emits `dismissed` (main.gd closes it; online both games close at the same tick).
## Timed in physics ticks (same on both games online, fast in tests).

signal dismissed

const PLACEHOLDER_SECOND_LINE_TIME := 1.2   # s before "take this instead" and the crayon appear
const PLACEHOLDER_APPEAR_TIME := 0.4        # s they take to fade in
const TEXT_1 := "Le forbici sono troppo appuntite e pericolose!"   # EN: "Scissors are too sharp and dangerous!"
const TEXT_2 := "Prendi questo invece."                            # EN: "Take this instead."
const TEXT_HINT := "(premi un tasto)"                              # EN: "(press any button)"
const TEXT_SIZE := 30
const HINT_SIZE := 18
const PANEL_SIZE := Vector2(820, 400)
const CRAYON := Color(0.84, 0.27, 0.23)
const OUTLINE := Color(0.12, 0.11, 0.14)
const STOPPED := ["Fighter", "Dungeon", "Cards"]   # main's children that freeze under the pop-up

var t := 0.0
var _asked := false
var _canvas: Control
var _font: Font = ThemeDB.fallback_font

func _ready() -> void:
	layer = 15                                 # over the game and the cards, under the pause menu's story screens
	_set_stopped(true)
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP     # clicks do not reach the cards
	_canvas.draw.connect(_draw_canvas)
	add_child(_canvas)

func _set_stopped(stopped: bool) -> void:
	for n in STOPPED:
		var node := get_parent().get_node_or_null(n)
		if node:
			node.process_mode = Node.PROCESS_MODE_DISABLED if stopped else Node.PROCESS_MODE_INHERIT

func _physics_process(delta: float) -> void:
	t += delta
	_canvas.queue_redraw()

## True once the second line is on the page: only then a button closes the pop-up.
func can_close() -> bool:
	return t >= PLACEHOLDER_SECOND_LINE_TIME

func _input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventJoypadButton and event.pressed) or (event is InputEventMouseButton and event.pressed)
	if not pressed:
		return
	get_viewport().set_input_as_handled()      # the press does nothing else (no pause menu, no card)
	ask_close()

## A button was pressed: asks main.gd to close (once, and only when the whole message is shown).
func ask_close() -> bool:
	if _asked or not can_close():
		return false
	_asked = true
	dismissed.emit()
	return true

## The game goes on.
func close() -> void:
	_set_stopped(false)
	queue_free()

func _draw_canvas() -> void:
	var size := _canvas.size
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35))
	var r := Rect2((size - PANEL_SIZE) * 0.5, PANEL_SIZE)
	_canvas.draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.25))   # the sheet's shadow
	_canvas.draw_rect(r, PaperUI.PAPER)
	var y := r.position.y + 44.0
	while y < r.end.y - 8.0:
		_canvas.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), PaperUI.LINE, 1.0)
		y += 32.0
	PaperUI.ink_rect(_canvas, r, PaperUI.INK, 3.0)
	_canvas.draw_string(_font, Vector2(r.position.x, r.position.y + 78), TEXT_1, HORIZONTAL_ALIGNMENT_CENTER, r.size.x,
		TEXT_SIZE, PaperUI.INK)
	var a := clampf((t - PLACEHOLDER_SECOND_LINE_TIME) / PLACEHOLDER_APPEAR_TIME, 0.0, 1.0)
	if a <= 0.0:
		return
	_canvas.draw_string(_font, Vector2(r.position.x, r.position.y + 142), TEXT_2, HORIZONTAL_ALIGNMENT_CENTER, r.size.x,
		TEXT_SIZE, Color(PaperUI.INK, a))
	paint_crayon(_canvas, r.position + Vector2(r.size.x * 0.5, 262), 2.6, -0.35, a)
	_canvas.draw_string(_font, Vector2(r.position.x, r.end.y - 20), TEXT_HINT, HORIZONTAL_ALIGNMENT_CENTER, r.size.x,
		HINT_SIZE, Color(PaperUI.INK_SOFT, PaperUI.INK_SOFT.a * a))

## The Pastellone: a fat red wax crayon with a paper wrapper, lying across `centre`.
static func paint_crayon(ci: CanvasItem, centre: Vector2, scale: float, angle: float, alpha := 1.0) -> void:
	ci.draw_set_transform(centre, angle, Vector2.ONE * scale)
	var red := Color(CRAYON, alpha)
	var ink := Color(OUTLINE, alpha)
	var body := Rect2(-50, -11, 82, 22)
	var tip := PackedVector2Array([Vector2(32, -11), Vector2(58, 0), Vector2(32, 11)])
	ci.draw_rect(body, red)
	ci.draw_colored_polygon(tip, red)
	var wrapper := Rect2(-28, -11, 34, 22)
	ci.draw_rect(wrapper, Color(PaperUI.PAPER, alpha))
	ci.draw_line(Vector2(-20, -3), Vector2(-2, -3), Color(PaperUI.PENCIL, alpha), 1.2)
	ci.draw_line(Vector2(-20, 3), Vector2(-8, 3), Color(PaperUI.PENCIL, alpha), 1.2)
	ci.draw_rect(body, ink, false, 2.0)
	ci.draw_rect(wrapper, ink, false, 1.6)
	ci.draw_polyline(PackedVector2Array([tip[0], tip[1], tip[2]]), ink, 2.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
