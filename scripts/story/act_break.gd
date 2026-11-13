extends CanvasLayer
class_name ActBreak
## The break between Act I and Act II (PAPER_SLAYER_ACT2.md section 1). Added by main.gd over everything; the
## fighter, the dungeon and the cards stop (no inputs) while it plays:
## fade to black -> "Lascia che ti racconti..." typed letter by letter -> holds, kids playing far away fades in
## -> text fades -> "ATTO II" + "L'Asilo" -> `finished` (main.gd loads level 2).
## Timed in physics ticks, so it runs the same on both games online and steps fast in tests.

signal finished

enum Phase { FADE, TYPE, HOLD, TEXT_OUT, TITLE, DONE }

const PLACEHOLDER_FADE_TIME := 1.0          # s to black
const PLACEHOLDER_LETTER_TIME := 0.07       # s per typed letter
const PLACEHOLDER_HOLD_TIME := 2.5          # s the full text stays
const PLACEHOLDER_TEXT_OUT_TIME := 1.0      # s the text takes to fade
const PLACEHOLDER_TITLE_TIME := 2.0         # s the act title stays
const PLACEHOLDER_AMBIENCE_FADE := 2.0      # s the playground sound takes to fade in
const TEXT := "Lascia che ti racconti..."   # EN: "Let me tell you a story..."
const TITLE := "ATTO II"
const SUBTITLE := "L'Asilo"
const TEXT_SIZE := 44
const TITLE_SIZE := 110
const SUBTITLE_SIZE := 46
const STOPPED := ["Fighter", "Dungeon", "Cards"]   # main's children that freeze during the break

var phase := Phase.FADE
var t := 0.0                                # s spent in this phase
var _canvas: Control
var _font: Font = ThemeDB.fallback_font

func _ready() -> void:
	layer = 20
	for n in STOPPED:
		var node := get_parent().get_node_or_null(n)
		if node:
			node.process_mode = Node.PROCESS_MODE_DISABLED
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP     # clicks do not reach the cards
	_canvas.draw.connect(_draw_canvas)
	add_child(_canvas)

func _physics_process(delta: float) -> void:
	if phase == Phase.DONE:
		return
	t += delta
	if t >= _phase_time():
		t = 0.0
		phase = (phase + 1) as Phase
		var sfx := get_node_or_null("/root/Sfx")
		if phase == Phase.HOLD and sfx:
			sfx.start_loop("playground", PLACEHOLDER_AMBIENCE_FADE)
		elif phase == Phase.DONE:
			if sfx:
				sfx.stop_loop(1.0)
			finished.emit()
	_canvas.queue_redraw()

func _phase_time() -> float:
	match phase:
		Phase.FADE: return PLACEHOLDER_FADE_TIME
		Phase.TYPE: return PLACEHOLDER_LETTER_TIME * TEXT.length()
		Phase.HOLD: return PLACEHOLDER_HOLD_TIME
		Phase.TEXT_OUT: return PLACEHOLDER_TEXT_OUT_TIME
		Phase.TITLE: return PLACEHOLDER_TITLE_TIME
	return 0.0

## The part of the text typed so far ("" before and after the text phases).
func shown_text() -> String:
	match phase:
		Phase.TYPE: return TEXT.substr(0, int(t / PLACEHOLDER_LETTER_TIME) + 1)
		Phase.HOLD, Phase.TEXT_OUT: return TEXT
	return ""

func title_showing() -> bool:
	return phase == Phase.TITLE or phase == Phase.DONE

## 0..1: how black the screen is.
func darkness() -> float:
	return clampf(t / PLACEHOLDER_FADE_TIME, 0.0, 1.0) if phase == Phase.FADE else 1.0

func _draw_canvas() -> void:
	var size := _canvas.size
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, darkness()))
	var text := shown_text()
	if text != "":
		var alpha := 1.0 - t / PLACEHOLDER_TEXT_OUT_TIME if phase == Phase.TEXT_OUT else 1.0
		var full := _font.get_string_size(TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x   # letters do not shift as it types
		_canvas.draw_string(_font, Vector2((size.x - full) * 0.5, size.y * 0.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			TEXT_SIZE, Color(1, 1, 1, alpha))
	if title_showing():
		_canvas.draw_string(_font, Vector2(0, size.y * 0.5), TITLE, HORIZONTAL_ALIGNMENT_CENTER, size.x, TITLE_SIZE, Color.WHITE)
		_canvas.draw_string(_font, Vector2(0, size.y * 0.5 + 80), SUBTITLE, HORIZONTAL_ALIGNMENT_CENTER, size.x,
			SUBTITLE_SIZE, Color.WHITE)
