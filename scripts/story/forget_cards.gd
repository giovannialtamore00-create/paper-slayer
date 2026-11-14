extends CanvasLayer
class_name ForgetCards
## Act II start: "you forgot your cards" (PAPER_SLAYER_ACT2.md section 2). Added by main.gd after the act title,
## over the black screen; the game under it is still stopped.
## All the cards owned are shown; the Act I cards (CardLibrary.act1_ids()) fade to blank paper one by one, the
## generic ones stay. Then the forgotten cards come back in a row and the card player picks the one to remember
## (left / right + play, or a click). No timer. `picked` -> main.gd changes the deck and loads level 2.
## The fade is timed in physics ticks (same on both games online); only the card player can pick.

signal picked(id: String)

enum Phase { INTRO, FADING, PICK, DONE }

const PLACEHOLDER_INTRO_TIME := 1.5         # s all the cards are shown before any fades
const PLACEHOLDER_FADE_EACH := 0.4          # s one card takes to fade
const PLACEHOLDER_FADE_TOTAL := 4.0         # s all the fading takes at most (many cards fade faster)
const PLACEHOLDER_AFTER_FADE := 0.8         # s the blank cards stay before the pick
const TEXT_FORGOT := "Hai dimenticato le tue carte..."   # EN: "You forgot your cards..."
const TEXT_PICK := "Ne ricordi solo una."                # EN: "You remember only one."
const TEXT_SIZE := 40
const PAPER := Color(0.97, 0.95, 0.89)
const INK := Color(0.17, 0.29, 0.54)
const GRID_COLUMNS := 12
const GRID_CARD_W := 84.0
const PICK_CARD_W := 150.0
const GAP := 10.0
const CARD_RATIO := 184.0 / 130.0            # card height / width (CardHandUI.CARD_SIZE)

var phase := Phase.INTRO
var t := 0.0                                # s spent in this phase
var shown: Array = []                       # every card owned, sorted (duplicates too)
var choices: Array = []                     # the Act I cards owned, one of each
var focus := 0                              # the choice the pad is on
var _canvas: Control
var _font: Font = ThemeDB.fallback_font

## The Act I cards in that deck, one of each, in library order.
static func options(deck: Deck) -> Array:
	var owned := deck.owned()
	return CardLibrary.act1_ids().filter(func(id): return id in owned)

func setup(deck: Deck) -> void:
	shown = deck.owned()
	shown.sort()
	choices = options(deck)

func _ready() -> void:
	layer = 21                                # over the act break's black screen
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_canvas)
	_canvas.gui_input.connect(_on_gui_input)
	add_child(_canvas)

func _physics_process(delta: float) -> void:
	if phase == Phase.INTRO or phase == Phase.FADING:
		t += delta
		if t >= (PLACEHOLDER_INTRO_TIME if phase == Phase.INTRO else fade_time() + PLACEHOLDER_AFTER_FADE):
			t = 0.0
			phase = (phase + 1) as Phase
	_canvas.queue_redraw()

func _process(_delta: float) -> void:
	if phase != Phase.PICK or not Net.controls_cards():
		return
	if Input.is_action_just_pressed("cards_left"):
		focus = posmod(focus - 1, choices.size())
	if Input.is_action_just_pressed("cards_right"):
		focus = posmod(focus + 1, choices.size())
	if Input.is_action_just_pressed("cards_play"):
		confirm(focus)

func _on_gui_input(event: InputEvent) -> void:
	if phase != Phase.PICK or not Net.controls_cards():
		return
	if event is InputEventMouseMotion and choice_at(event.position) >= 0:
		focus = choice_at(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		confirm(choice_at(event.position))

## Remembers choice k (only during the pick, only once).
func confirm(k: int) -> bool:
	if phase != Phase.PICK or k < 0 or k >= choices.size():
		return false
	focus = k
	phase = Phase.DONE
	picked.emit(choices[k])
	return true

## s one card takes to fade.
func fade_each() -> float:
	return minf(PLACEHOLDER_FADE_EACH, PLACEHOLDER_FADE_TOTAL / maxf(forgotten_count(), 1.0))

func fade_time() -> float:
	return fade_each() * forgotten_count()

func forgotten_count() -> int:
	return shown.filter(func(id): return not CardLibrary.is_generic(id)).size()

## 1 = shown card i is fully there, 0 = blank paper. Generic cards never fade.
func card_alpha(i: int) -> float:
	if CardLibrary.is_generic(shown[i]) or phase == Phase.INTRO:
		return 1.0
	if phase != Phase.FADING:
		return 0.0
	var before := shown.slice(0, i).filter(func(id): return not CardLibrary.is_generic(id)).size()
	return clampf(1.0 - (t - before * fade_each()) / fade_each(), 0.0, 1.0)

func grid_rect(i: int) -> Rect2:
	var sz := Vector2(GRID_CARD_W, GRID_CARD_W * CARD_RATIO)
	var columns := mini(GRID_COLUMNS, shown.size())
	var x0 := (_size().x - columns * (sz.x + GAP) + GAP) * 0.5
	@warning_ignore("integer_division")
	return Rect2(Vector2(x0 + (i % GRID_COLUMNS) * (sz.x + GAP), 150.0 + (i / GRID_COLUMNS) * (sz.y + GAP)), sz)

func choice_rect(k: int) -> Rect2:
	var n := choices.size()
	var w := minf(PICK_CARD_W, (_size().x - 80.0) / n - GAP)
	var sz := Vector2(w, w * CARD_RATIO)
	var x0 := (_size().x - n * (w + GAP) + GAP) * 0.5
	return Rect2(Vector2(x0 + k * (w + GAP), _size().y * 0.5 - sz.y * 0.5 + 30.0), sz)

func choice_at(p: Vector2) -> int:
	for k in choices.size():
		if choice_rect(k).has_point(p):
			return k
	return -1

func _size() -> Vector2:
	return _canvas.size if _canvas else Vector2(1280, 720)

func _draw_canvas() -> void:
	_canvas.draw_rect(Rect2(Vector2.ZERO, _size()), PAPER)
	var picking := phase == Phase.PICK or phase == Phase.DONE
	_canvas.draw_string(_font, Vector2(0, 90), TEXT_PICK if picking else TEXT_FORGOT, HORIZONTAL_ALIGNMENT_CENTER,
		_size().x, TEXT_SIZE, INK)
	if picking:
		for k in choices.size():
			var r := choice_rect(k)
			if k == focus:
				r.position.y -= 18.0
				_canvas.draw_rect(r.grow(3), INK, false, 3.0)
			CardHandUI.paint_card(_canvas, r, choices[k], CardLibrary.cost(choices[k]), true, 1.0 if k == focus else 0.5)
		return
	for i in shown.size():
		var r := grid_rect(i)
		var a := card_alpha(i)
		if a < 1.0:                              # blank paper where the card was
			_canvas.draw_rect(r, Color(1, 1, 1, 0.6))
			_canvas.draw_rect(r, Color(INK, 0.35), false, 1.5)
		if a > 0.0:
			CardHandUI.paint_card(_canvas, r, shown[i], CardLibrary.cost(shown[i]), true, a)
