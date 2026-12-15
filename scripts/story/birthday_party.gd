extends Node2D
class_name BirthdayParty
## End of Act II (PAPER_SLAYER_ACT2.md section 6): once all 4 playground areas are cleared, the Ingresso throws a
## birthday party. Added by main.gd to floor 0's FloorView (local coords = map coords) while `Game.party_ready`.
## Draws the decorations (bunting, balloons, banner, falling confetti), food tables, the big cake with candles,
## and the 13 Act II mobs as hatted guests around it (PartyGuest: can't be hit, solid).
## In the Ingresso no weapon or ability works and no card can be played.
## Sequence: walk in -> dialogue panel (confirm = next line) -> walk to the cake, interact -> wish panel -> confirm ->
## candles go out one by one, cheers, confetti -> black -> narration typed letter by letter (confirm = next screen)
## -> "ATTO III" -> `finished` (main.gd loads level 3). Confirm presses go out as `next_asked`; main.gd runs
## advance() (online on both games at the same tick). Timed in physics ticks; no autoload names (tests compile it).

signal next_asked                            # a confirm press on a panel
signal finished                              # the Act III title is over

enum Phase { WAITING, DIALOGUE, WALK, WISH, BLOW, FADE, OUTRO, TITLE, DONE }

const ROOM := "ingresso"
## Author's texts go here (placeholders until sent). Dialogue: one entry per line, "who" = speaker name ("" = none).
const PLACEHOLDER_PARTY_DIALOGUE := [{"who": "", "line": "(dialogo)"}]
const WISH_TITLE := "Esprimi un desiderio."
const PLACEHOLDER_WISH := "(desiderio)"
const PLACEHOLDER_ACT2_OUTRO := ["(narrazione)"]          # one string per screen
const PLACEHOLDER_CHEER := "Evviva!"
const PLACEHOLDER_BANNER := "BUON COMPLEANNO"
const TITLE := "ATTO III"
const SUBTITLE := "La Scuola Elementare"
const HINT := "(premi un tasto)"
const MIO_MIO_LINE := "...giochiamo insieme."
const PLACEHOLDER_CANDLES := 5
const PLACEHOLDER_PANEL_MIN_TIME := 0.3     # s a panel stays before a press counts (no double skips)
const PLACEHOLDER_CANDLE_TIME := 0.35       # s between two candles going out
const PLACEHOLDER_CHEER_TIME := 2.0         # s of cheering before the fade
const PLACEHOLDER_FADE_TIME := 1.5          # s to black
const PLACEHOLDER_LETTER_TIME := 0.05       # s per typed letter
const PLACEHOLDER_TITLE_TIME := 2.0         # s the act title stays
const PLACEHOLDER_GUEST_RING := 190.0       # px from the cake
const PLACEHOLDER_RING_GAP := 110.0         # degrees left open at the top (the doorway side)
const PLACEHOLDER_CAKE_RANGE := 110.0       # px: interact this close to the cake = the wish
const PLACEHOLDER_TALK_RANGE := 90.0        # px: interact this close to a guest = its bubble
const CAKE_TILE := Vector2i(11, 25)
const CAKE_TABLE_RADIUS := 58.0
## The guests: one of each Act II mob (K01-K12) + the Baule Mio-Mio.
const GUESTS := ["glue_bottle", "play_dough", "block_tower", "rubber_duck", "bubble_bottle", "torn_teddy",
	"wind_up_car", "worms", "dandelion", "big_worm", "sand_bucket", "snail", "toy_chest"]
const FOOD_TABLES := [Rect2i(4, 23, 1, 6), Rect2i(17, 23, 1, 6)]   # along the side walls (low furniture)
const CONFETTI := [Color(0.84, 0.27, 0.23), Color(0.2, 0.55, 0.85), Color(0.95, 0.75, 0.15), Color(0.35, 0.7, 0.35),
	Color(0.7, 0.4, 0.8), Color(0.13, 0.23, 0.55)]
const INK := Color(0.13, 0.23, 0.55)
const PAPER := Color(0.98, 0.96, 0.9)
const TEXT_SIZE := 30
const NAME_SIZE := 24
const HINT_SIZE := 18
const OUTRO_SIZE := 40
const TITLE_SIZE := 110
const SUBTITLE_SIZE := 46

var phase := Phase.WAITING
var t := 0.0                                # s in this phase
var line_index := 0                         # dialogue line shown
var screen_index := 0                       # narration screen shown
var candles_lit := PLACEHOLDER_CANDLES
var guests: Array[PartyGuest] = []
var fighter: Fighter
var view: FloorView
var room_rect := Rect2()                    # the Ingresso in map px
var cake_pos := Vector2.ZERO
var _asked := false
var _hushed := false                        # weapons and cards are off (she is in the room or a panel is up)
var _cheered := false
var _layer: CanvasLayer
var _canvas: Control
var _burst: CPUParticles2D
var _font: Font = ThemeDB.fallback_font

func setup(f: Fighter, floor_view: FloorView) -> void:
	fighter = f
	view = floor_view
	for r in view.data.rooms:
		if r.id == ROOM:
			room_rect = FloorView.px(r.rect)
	cake_pos = FloorView.tile_center(CAKE_TILE)

func _ready() -> void:
	z_index = 0
	_add_furniture()
	_add_guests()
	_add_confetti()
	_layer = CanvasLayer.new()
	_layer.layer = 15                         # over the game and the cards
	add_child(_layer)
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_canvas)
	_layer.add_child(_canvas)

func _exit_tree() -> void:
	_hush(false)
	_freeze_fighter(false)

# ---------- building the room ----------

func _add_furniture() -> void:
	for rect in FOOD_TABLES:
		_add_body(FloorView.px(rect), false)
	_add_body(Rect2(cake_pos - Vector2.ONE * CAKE_TABLE_RADIUS, Vector2.ONE * CAKE_TABLE_RADIUS * 2.0), true)

## Low furniture (layer 2): the fighter bumps into it, a roll passes under.
func _add_body(r: Rect2, circle: bool) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 2
	var shape := CollisionShape2D.new()
	if circle:
		var c := CircleShape2D.new()
		c.radius = r.size.x * 0.5
		shape.shape = c
	else:
		var b := RectangleShape2D.new()
		b.size = r.size
		shape.shape = b
	shape.position = r.get_center()
	body.add_child(shape)
	add_child(body)

func _add_guests() -> void:
	var from := -90.0 + PLACEHOLDER_RING_GAP * 0.5
	var step := (360.0 - PLACEHOLDER_RING_GAP) / float(GUESTS.size() - 1)
	for i in GUESTS.size():
		var id: String = GUESTS[i]
		var stats := FloorView.make_mob(id)
		var line: String = MIO_MIO_LINE if id == "toy_chest" else stats.bubble_text
		stats.free()
		var g := PartyGuest.new()
		g.setup(id, line, i)
		var a := deg_to_rad(from + step * i)
		g.position = cake_pos + Vector2(cos(a), sin(a)) * PLACEHOLDER_GUEST_RING
		add_child(g)
		g.face(to_global(cake_pos))
		guests.append(g)

## Paper bits falling all over the room all the time, plus a burst over the cake when the candles are out.
func _add_confetti() -> void:
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array()
	colors.colors = PackedColorArray()
	for i in CONFETTI.size():
		colors.add_point(float(i) / (CONFETTI.size() - 1), CONFETTI[i])
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var rain := CPUParticles2D.new()
	rain.name = "Confetti"
	rain.z_index = 3
	rain.position = Vector2(room_rect.get_center().x, room_rect.position.y)
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(room_rect.size.x * 0.5, 4.0)
	rain.amount = 80
	rain.lifetime = 5.5
	rain.preprocess = 6.0
	rain.direction = Vector2.DOWN
	rain.spread = 8.0
	rain.gravity = Vector2(0, 20)
	rain.initial_velocity_min = 60.0
	rain.initial_velocity_max = 110.0
	rain.angular_velocity_min = -220.0
	rain.angular_velocity_max = 220.0
	rain.scale_amount_min = 3.0
	rain.scale_amount_max = 6.0
	rain.color_initial_ramp = colors
	add_child(rain)
	_burst = CPUParticles2D.new()
	_burst.name = "Burst"
	_burst.z_index = 3
	_burst.position = cake_pos
	_burst.one_shot = true
	_burst.emitting = false
	_burst.explosiveness = 0.95
	_burst.amount = 120
	_burst.lifetime = 2.0
	_burst.spread = 180.0
	_burst.gravity = Vector2(0, 160)
	_burst.initial_velocity_min = 160.0
	_burst.initial_velocity_max = 340.0
	_burst.angular_velocity_min = -300.0
	_burst.angular_velocity_max = 300.0
	_burst.scale_amount_min = 3.0
	_burst.scale_amount_max = 7.0
	_burst.color_initial_ramp = colors
	add_child(_burst)

# ---------- the sequence ----------

func _physics_process(delta: float) -> void:
	t += delta
	match phase:
		Phase.WAITING:
			_hush(in_room())
			if in_room():
				_set_phase(Phase.DIALOGUE)
		Phase.WALK:
			_hush(in_room())
			if FighterInput.pressed("fighter_interact") and not fighter.dead:
				_interact()
		Phase.BLOW:
			var out := mini(int(t / PLACEHOLDER_CANDLE_TIME) + 1, PLACEHOLDER_CANDLES)
			if PLACEHOLDER_CANDLES - out < candles_lit:
				candles_lit = PLACEHOLDER_CANDLES - out
				_sfx("whoosh", 1.8)                    # a puff
				queue_redraw()
			if candles_lit == 0 and not _cheered:
				_cheered = true
				for g in guests:
					g.bubble.say(PLACEHOLDER_CHEER)
				_burst.restart()
				_sfx("chime", 1.0)
			if t >= PLACEHOLDER_CANDLE_TIME * PLACEHOLDER_CANDLES + PLACEHOLDER_CHEER_TIME:
				_set_phase(Phase.FADE)
		Phase.FADE:
			if t >= PLACEHOLDER_FADE_TIME:
				_set_phase(Phase.OUTRO)
		Phase.TITLE:
			if t >= PLACEHOLDER_TITLE_TIME:
				_set_phase(Phase.DONE)
				finished.emit()
	_canvas.queue_redraw()

func in_room() -> bool:
	return fighter != null and view.room_at(fighter.global_position) == ROOM

## Interact while free to walk: the cake (close enough) starts the wish, else the nearest guest in range talks.
func _interact() -> void:
	var p := to_local(fighter.global_position)
	if p.distance_to(cake_pos) <= PLACEHOLDER_CAKE_RANGE:
		_set_phase(Phase.WISH)
		return
	var best: PartyGuest = null
	for g in guests:
		var dist := p.distance_to(g.position)
		if dist <= PLACEHOLDER_TALK_RANGE and (best == null or dist < p.distance_to(best.position)):
			best = g
	if best:
		best.talk()

func _set_phase(p: Phase) -> void:
	phase = p
	t = 0.0
	_asked = false
	var panel := p in [Phase.DIALOGUE, Phase.WISH, Phase.BLOW, Phase.FADE, Phase.OUTRO, Phase.TITLE]
	_freeze_fighter(panel)
	if panel:
		_hush(true)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP if panel else Control.MOUSE_FILTER_IGNORE

## A confirm press (main.gd runs this; online on both games at the same tick).
func advance() -> void:
	match phase:
		Phase.DIALOGUE:
			line_index += 1
			if line_index >= PLACEHOLDER_PARTY_DIALOGUE.size():
				_set_phase(Phase.WALK)
				return
		Phase.WISH:
			_set_phase(Phase.BLOW)
			return
		Phase.OUTRO:
			screen_index += 1
			if screen_index >= PLACEHOLDER_ACT2_OUTRO.size():
				_set_phase(Phase.TITLE)
				return
	t = 0.0
	_asked = false

## True when a press would move on: a panel is up, shown long enough, and a narration screen is fully typed.
func can_confirm() -> bool:
	if phase not in [Phase.DIALOGUE, Phase.WISH, Phase.OUTRO] or t < PLACEHOLDER_PANEL_MIN_TIME:
		return false
	return phase != Phase.OUTRO or shown_outro() == outro_text()

func panel_up() -> bool:
	return phase in [Phase.DIALOGUE, Phase.WISH, Phase.BLOW, Phase.FADE, Phase.OUTRO, Phase.TITLE]

func _input(event: InputEvent) -> void:
	if not panel_up():
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventJoypadButton and event.pressed) or (event is InputEventMouseButton and event.pressed)
	if not pressed:
		return
	get_viewport().set_input_as_handled()      # nothing else gets it (no pause menu, no card)
	ask_next()

## Asks main.gd to move on (once per screen, only when it can).
func ask_next() -> bool:
	if _asked or not can_confirm():
		return false
	_asked = true
	next_asked.emit()
	return true

func outro_text() -> String:
	return PLACEHOLDER_ACT2_OUTRO[mini(screen_index, PLACEHOLDER_ACT2_OUTRO.size() - 1)]

## The narration typed so far.
func shown_outro() -> String:
	if phase != Phase.OUTRO:
		return ""
	return outro_text().substr(0, int(t / PLACEHOLDER_LETTER_TIME) + 1)

## 0..1: how black the screen is.
func darkness() -> float:
	match phase:
		Phase.FADE: return clampf(t / PLACEHOLDER_FADE_TIME, 0.0, 1.0)
		Phase.OUTRO, Phase.TITLE, Phase.DONE: return 1.0
	return 0.0

func _freeze_fighter(on: bool) -> void:
	if fighter and is_instance_valid(fighter):
		fighter.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT

## No weapon or ability, no card: the fighter is silenced and the card hand stops.
func _hush(on: bool) -> void:
	if on == _hushed or fighter == null or not is_instance_valid(fighter):
		return
	_hushed = on
	fighter.silenced = on
	var cards := fighter.get_parent().get_node_or_null("Cards")
	if cards:
		cards.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT

func _sfx(sound: String, pitch: float) -> void:
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play(sound, pitch)

# ---------- drawing: the room ----------

func _draw() -> void:
	var r := room_rect
	_draw_bunting(Vector2(r.position.x + 8, r.position.y + 6), Vector2(r.end.x - 8, r.position.y + 6))
	_draw_bunting(Vector2(r.position.x + 6, r.position.y + 20), Vector2(r.position.x + 6, r.end.y - 30))
	_draw_bunting(Vector2(r.end.x - 6, r.position.y + 20), Vector2(r.end.x - 6, r.end.y - 30))
	_draw_banner(Vector2(cake_pos.x, r.position.y + 40))
	for i in 4:
		var corner := Vector2(r.position.x + 40 if i % 2 == 0 else r.end.x - 40, r.position.y + 90 if i < 2 else r.end.y - 70)
		_draw_balloons(corner, i)
	for rect in FOOD_TABLES:
		_draw_food_table(FloorView.px(rect))
	_draw_cake()

func _draw_bunting(a: Vector2, b: Vector2) -> void:
	var n := int(a.distance_to(b) / 34.0)
	var along := (b - a) / float(n)
	var side := Vector2(-along.y, along.x).normalized()
	if side.dot(room_rect.get_center() - a) < 0.0:
		side = -side                           # flags hang into the room
	var prev := a
	for i in n:
		var p0 := a + along * i
		var p1 := a + along * (i + 1)
		var sag := side * 6.0 * sin(PI * (i + 0.5) / n)
		var tip := (p0 + p1) * 0.5 + side * 22.0 + sag
		draw_colored_polygon(PackedVector2Array([p0 + sag * 0.5, p1 + sag * 0.5, tip]), Color(CONFETTI[i % 5], 0.85))
		draw_polyline(PackedVector2Array([p0 + sag * 0.5, tip, p1 + sag * 0.5]), INK, 1.4, true)
		draw_line(prev, p1 + sag * 0.5, INK, 1.6, true)
		prev = p1 + sag * 0.5

func _draw_banner(centre: Vector2) -> void:
	var w := _font.get_string_size(PLACEHOLDER_BANNER, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 50.0
	var rect := Rect2(centre - Vector2(w * 0.5, 22), Vector2(w, 44))
	draw_rect(Rect2(rect.position + Vector2(4, 5), rect.size), Color(0, 0, 0, 0.15))
	draw_rect(rect, PAPER)
	draw_rect(rect, INK, false, 2.0)
	draw_line(rect.position, rect.position + Vector2(-26, -24), INK, 1.4)
	draw_line(Vector2(rect.end.x, rect.position.y), Vector2(rect.end.x + 26, rect.position.y - 24), INK, 1.4)
	draw_string(_font, Vector2(rect.position.x, centre.y + 11), PLACEHOLDER_BANNER, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x,
		30, CONFETTI[0])

func _draw_balloons(at: Vector2, seed_i: int) -> void:
	for k in 3:
		var off := Vector2((k - 1) * 20.0, -abs(k - 1) * 10.0 - 30.0)
		var c := at + off
		draw_line(c + Vector2(0, 20), at + Vector2(0, 26), INK, 1.2, true)
		draw_set_transform(c, 0.0, Vector2(1.0, 1.2))
		draw_circle(Vector2.ZERO, 15.0, CONFETTI[(seed_i + k) % 5])
		draw_arc(Vector2.ZERO, 15.0, 0, TAU, 20, INK, 1.6, true)
		draw_circle(Vector2(-5, -5), 3.5, Color(1, 1, 1, 0.7))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_food_table(rect: Rect2) -> void:
	draw_rect(Rect2(rect.position + Vector2(3, 5), rect.size), Color(0, 0, 0, 0.12))
	draw_rect(rect, PAPER)
	draw_rect(rect, INK, false, 2.0)
	var x := rect.get_center().x
	var y := rect.position.y + 26.0
	var k := 0
	while y < rect.end.y - 16.0:
		var p := Vector2(x, y)
		match k % 4:
			0:   # pizza slice
				draw_colored_polygon(PackedVector2Array([p + Vector2(-12, -10), p + Vector2(12, -10), p + Vector2(0, 14)]), Color(0.95, 0.78, 0.35))
				draw_circle(p + Vector2(-3, -3), 3.0, CONFETTI[0])
				draw_circle(p + Vector2(4, 1), 2.5, CONFETTI[0])
				draw_polyline(PackedVector2Array([p + Vector2(-12, -10), p + Vector2(12, -10), p + Vector2(0, 14), p + Vector2(-12, -10)]), INK, 1.4, true)
			1:   # crisps bowl
				draw_circle(p, 14.0, Color(0.85, 0.85, 0.95))
				for j in 5:
					draw_circle(p + Vector2(cos(j * 1.3) * 7, sin(j * 1.3) * 7), 3.5, Color(0.98, 0.82, 0.3))
				draw_arc(p, 14.0, 0, TAU, 20, INK, 1.6, true)
			2:   # juice carton
				var box := Rect2(p - Vector2(8, 13), Vector2(16, 24))
				draw_rect(box, Color(0.98, 0.65, 0.2))
				draw_rect(box, INK, false, 1.4)
				draw_line(p + Vector2(4, -13), p + Vector2(8, -20), INK, 2.0)
			3:   # paper cups
				for j in 2:
					var cup := p + Vector2((j - 0.5) * 16, 0)
					draw_circle(cup, 7.0, CONFETTI[2 + j])
					draw_arc(cup, 7.0, 0, TAU, 14, INK, 1.2, true)
		y += 44.0
		k += 1

func _draw_cake() -> void:
	var c := cake_pos
	draw_set_transform(c + Vector2(4, 8), 0.0, Vector2(1.0, 0.9))
	draw_circle(Vector2.ZERO, CAKE_TABLE_RADIUS, Color(0, 0, 0, 0.12))          # shadow
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(c, CAKE_TABLE_RADIUS, PAPER)                                        # round table
	draw_arc(c, CAKE_TABLE_RADIUS, 0, TAU, 40, INK, 2.0, true)
	draw_circle(c, 40.0, Color(0.96, 0.7, 0.78))                                     # cake, pink icing
	for i in 12:                                                                     # icing scallops
		var a := TAU * i / 12.0
		draw_circle(c + Vector2(cos(a), sin(a)) * 36.0, 6.0, Color(1, 0.94, 0.96))
	draw_arc(c, 40.0, 0, TAU, 40, INK, 2.0, true)
	draw_arc(c, 24.0, 0, TAU, 30, Color(INK, 0.4), 1.2, true)
	for i in PLACEHOLDER_CANDLES:
		var p := candle_pos(i)
		draw_rect(Rect2(p - Vector2(3, 14), Vector2(6, 16)), CONFETTI[i % 5])
		draw_rect(Rect2(p - Vector2(3, 14), Vector2(6, 16)), INK, false, 1.2)
		if i < candles_lit:
			var f := PackedVector2Array([p + Vector2(-4, -16), p + Vector2(0, -30), p + Vector2(4, -16), p + Vector2(0, -12)])
			draw_colored_polygon(f, Color(1.0, 0.7, 0.15))
			draw_circle(p + Vector2(0, -18), 2.5, Color(1, 0.95, 0.6))
		else:                                                                        # a wisp of smoke
			draw_arc(p + Vector2(3, -22), 5.0, PI * 0.6, PI * 1.6, 8, Color(0.5, 0.5, 0.5, 0.6), 1.4)

## Where candle `i` stands on the cake (map px).
func candle_pos(i: int) -> Vector2:
	var a := -PI * 0.5 + TAU * i / PLACEHOLDER_CANDLES
	return cake_pos + Vector2(cos(a), sin(a)) * 16.0 + Vector2(0, 6)

# ---------- drawing: panels and narration (screen) ----------

func _draw_canvas() -> void:
	var size := _canvas.size
	var dark := darkness()
	if dark > 0.0:
		_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, dark))
	match phase:
		Phase.DIALOGUE:
			var entry: Dictionary = PLACEHOLDER_PARTY_DIALOGUE[mini(line_index, PLACEHOLDER_PARTY_DIALOGUE.size() - 1)]
			var r := Rect2(Vector2((size.x - 1000.0) * 0.5, size.y * 0.52), Vector2(1000, 190))
			_paper_panel(r)
			if entry.who != "":
				_canvas.draw_string(_font, r.position + Vector2(36, 48), entry.who, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, CONFETTI[0])
			_canvas.draw_string(_font, r.position + Vector2(36, 104), entry.line, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 72, TEXT_SIZE, INK)
			_hint(r)
		Phase.WISH:
			var r := Rect2((size - Vector2(820, 320)) * 0.5, Vector2(820, 320))
			_paper_panel(r)
			_canvas.draw_string(_font, Vector2(r.position.x, r.position.y + 84), WISH_TITLE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x,
				TEXT_SIZE + 8, INK)
			_canvas.draw_string(_font, Vector2(r.position.x + 40, r.position.y + 170), PLACEHOLDER_WISH, HORIZONTAL_ALIGNMENT_CENTER,
				r.size.x - 80, TEXT_SIZE, Color(INK, 0.85))
			_hint(r)
		Phase.OUTRO:
			var full := _font.get_string_size(outro_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, OUTRO_SIZE).x
			_canvas.draw_string(_font, Vector2(maxf((size.x - full) * 0.5, 40.0), size.y * 0.5), shown_outro(), HORIZONTAL_ALIGNMENT_LEFT,
				size.x - 80, OUTRO_SIZE, Color.WHITE)
			if can_confirm():
				_canvas.draw_string(_font, Vector2(0, size.y - 60), HINT, HORIZONTAL_ALIGNMENT_CENTER, size.x, HINT_SIZE, Color(1, 1, 1, 0.6))
		Phase.TITLE, Phase.DONE:
			_canvas.draw_string(_font, Vector2(0, size.y * 0.5), TITLE, HORIZONTAL_ALIGNMENT_CENTER, size.x, TITLE_SIZE, Color.WHITE)
			_canvas.draw_string(_font, Vector2(0, size.y * 0.5 + 80), SUBTITLE, HORIZONTAL_ALIGNMENT_CENTER, size.x, SUBTITLE_SIZE, Color.WHITE)

func _paper_panel(r: Rect2) -> void:
	_canvas.draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.25))
	_canvas.draw_rect(r, PaperUI.PAPER)
	var y := r.position.y + 44.0
	while y < r.end.y - 8.0:
		_canvas.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), PaperUI.LINE, 1.0)
		y += 32.0
	PaperUI.ink_rect(_canvas, r, PaperUI.INK, 3.0)

func _hint(r: Rect2) -> void:
	if can_confirm():
		_canvas.draw_string(_font, Vector2(r.position.x, r.end.y - 16), HINT, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, HINT_SIZE,
			PaperUI.INK_SOFT)
