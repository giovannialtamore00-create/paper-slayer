extends StaticBody2D
class_name DocumentPile
## Pile of Documents: loot at the back of a mob room. Hittable any time with Square (no mana, no
## cooldown, no combo). 3 hits within 1 s start the smash: 7.5 s of spamming, the hero stands still.
## Every 10 hits = 1 card reward. Then it bursts and is gone for good.

signal smashed(rewards: int)

const PLACEHOLDER_SMASH_TIME := 7.5        # s of spamming once the smash starts
const PLACEHOLDER_START_HITS := 3          # hits needed...
const PLACEHOLDER_START_WINDOW := 1.0      # ...within this many seconds to start the smash
const PLACEHOLDER_HITS_PER_CARD := 10
const PLACEHOLDER_HIT_RANGE := 80.0        # px from the pile's centre the fighter can hit it from
const PLACEHOLDER_SMASH_RANGE := 140.0     # while smashing (knockbacks can push her a little)
const PLACEHOLDER_PROMPT_RANGE := 170.0    # the Square prompt shows when the fighter is this close
const SIZE := Vector2(40, 30)
const INK := Color(0.13, 0.23, 0.55)
const GLOW := Color(1.0, 0.78, 0.2)
const PAPER := Color(0.99, 0.98, 0.94)

enum State { IDLE, SMASHING, DONE }

var room_id := ""
var toys := false             # Act II: drawn as a "Mucchio di Giocattoli" (same rules)
var state := State.IDLE
var hits := 0                 # hits counted toward rewards (the 3 starting hits included)
var smash_left := 0.0
var fighter: Fighter          # set by the dungeon (for the prompt) and by each hit
var _recent: Array[float] = []   # times of the last hits while idle
var _t := 0.0
var _burst_t := -1.0          # >= 0 while the paper bits fly after the burst
var _font: Font = ThemeDB.fallback_font

func _ready() -> void:
	add_to_group("loot_piles")
	collision_layer = Fighter.LAYER_WALLS
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = SIZE
	shape.shape = rect
	add_child(shape)

func rewards() -> int:
	return hits / PLACEHOLDER_HITS_PER_CARD

func can_hit_from(p: Vector2) -> bool:
	if state == State.DONE:
		return false
	var r := PLACEHOLDER_SMASH_RANGE if state == State.SMASHING else PLACEHOLDER_HIT_RANGE
	return global_position.distance_to(p) <= r

## One Square press on the pile.
func hit(by: Fighter) -> void:
	if state == State.DONE:
		return
	fighter = by
	if state == State.SMASHING:
		hits += 1
		return
	_recent.append(_t)
	_recent = _recent.filter(func(x): return _t - x <= PLACEHOLDER_START_WINDOW)
	if _recent.size() >= PLACEHOLDER_START_HITS:
		state = State.SMASHING
		hits = _recent.size()
		smash_left = PLACEHOLDER_SMASH_TIME
		fighter.rooted = true

## Game ticks, not screen frames: online both games must end the smash on the same tick.
func _physics_process(delta: float) -> void:
	_t += delta
	if state == State.SMASHING:
		smash_left -= delta
		if smash_left <= 0.0:
			_burst()
	elif state == State.DONE and _burst_t >= 0.0:
		_burst_t += delta
		if _burst_t > 0.9:
			queue_free()

func _process(_delta: float) -> void:
	queue_redraw()

func _burst() -> void:
	smash_left = 0.0
	state = State.DONE
	_burst_t = 0.0
	if fighter:
		fighter.rooted = false
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)
	smashed.emit(rewards())

## Stops a smash without rewards (the floor is leaving or the fighter died).
func cancel() -> void:
	if state == State.SMASHING and fighter:
		fighter.rooted = false

func _exit_tree() -> void:
	cancel()

func _draw() -> void:
	if state == State.DONE:
		_draw_bits()
		return
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	if state == State.SMASHING:
		pulse = 1.0
	# soft glow, then the outline: shows it is worth something
	for k in 3:
		var g := Rect2(-SIZE * 0.5 - Vector2(16, 18), SIZE + Vector2(32, 26)).grow(k * 5.0)
		draw_rect(g, Color(GLOW, (0.10 + 0.08 * pulse) / (k + 1)))
	var shake := Vector2(sin(_t * 60.0) * 2.0, 0) if state == State.SMASHING else Vector2.ZERO
	var sheets := [Vector2(-4, 6), Vector2(3, 0), Vector2(-2, -6), Vector2(4, -12), Vector2(-1, -18)]
	if toys:
		_draw_toys(shake)
		sheets = []
	for k in sheets.size():
		var r := Rect2(-SIZE * 0.5 + sheets[k] + shake, SIZE)
		draw_rect(r, PAPER)
		draw_rect(r, INK, false, 2.0)
		for l in 3:
			var y: float = r.position.y + 8 + l * 7
			draw_line(Vector2(r.position.x + 6, y), Vector2(r.end.x - 6 - l * 4, y), Color(INK, 0.4), 1.0)
	var outline := Rect2(-SIZE * 0.5 + Vector2(-8, -22), SIZE + Vector2(16, 32))
	draw_rect(outline, Color(GLOW, 0.55 + 0.45 * pulse), false, 3.0)
	_draw_prompt()
	if state == State.SMASHING:
		_draw_counter()
		# time left: a shrinking line under the pile
		var w := 60.0 * smash_left / PLACEHOLDER_SMASH_TIME
		draw_line(Vector2(-30, 24), Vector2(-30 + w, 24), GLOW, 4.0)

## A heap of toys: letter blocks, a ball, a teddy's head on top.
func _draw_toys(shake: Vector2) -> void:
	var cols: Array = KinderProps.CRAYONS
	var blocks := [Vector2(-20, 2), Vector2(2, 4), Vector2(-10, -14), Vector2(12, -12)]
	for k in blocks.size():
		var r := Rect2(blocks[k] + shake, Vector2(18, 18))
		draw_rect(r, PAPER)
		draw_rect(r, cols[k % cols.size()])
		draw_rect(r, INK, false, 2.0)
		draw_string(_font, r.position + Vector2(4, 14), "ABCD"[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	draw_circle(Vector2(-22, 14) + shake, 9.0, cols[1])
	draw_arc(Vector2(-22, 14) + shake, 9.0, 0, TAU, 12, INK, 2.0, true)
	var head := Vector2(1, -30) + shake
	for ear in [Vector2(-9, -8), Vector2(9, -8)]:
		draw_circle(head + ear, 5.0, Color(0.72, 0.5, 0.3))
		draw_arc(head + ear, 5.0, 0, TAU, 8, INK, 1.5, true)
	draw_circle(head, 11.0, Color(0.72, 0.5, 0.3))
	draw_arc(head, 11.0, 0, TAU, 12, INK, 2.0, true)

## The Square button bobbing up and down fast: "press me again and again".
func _draw_prompt() -> void:
	if fighter == null or (state == State.IDLE and fighter.global_position.distance_to(global_position) > PLACEHOLDER_PROMPT_RANGE):
		return
	var down := fmod(_t * 7.0, 1.0) < 0.5          # 7 presses per second
	var c := Vector2(0, -62 + (5.0 if down else 0.0))
	var r := Rect2(c - Vector2(16, 16), Vector2(32, 32))
	if not down:
		draw_rect(Rect2(r.position + Vector2(0, 5), r.size), Color(INK, 0.5))   # button side
	draw_rect(r, PAPER)
	draw_rect(r, INK, false, 2.5)
	draw_rect(Rect2(c - Vector2(7, 7), Vector2(14, 14)), Color(0.85, 0.35, 0.6), false, 2.5)   # the □ symbol
	draw_string(_font, c + Vector2(20, 6), "J", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)

## Live reward count: a small card icon x N.
func _draw_counter() -> void:
	var p := Vector2(30, -40)
	var card := Rect2(p, Vector2(18, 25))
	draw_rect(card, PAPER)
	draw_rect(card, INK, false, 2.0)
	draw_rect(Rect2(p + Vector2(4, 4), Vector2(10, 9)), Color(GLOW, 0.8))
	var n := rewards()
	var col := INK if n > 0 else Color(INK, 0.45)
	draw_string_outline(_font, p + Vector2(22, 20), "x%d" % n, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 4, PAPER)
	draw_string(_font, p + Vector2(22, 20), "x%d" % n, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)

func _draw_bits() -> void:
	var a := clampf(1.0 - _burst_t / 0.9, 0.0, 1.0)
	for k in 10:
		var d := Vector2.from_angle(k * 0.63 + 0.3)
		var p := d * (20.0 + _burst_t * 160.0) + Vector2(0, _burst_t * _burst_t * 120.0)
		var r := Rect2(p - Vector2(6, 4), Vector2(12, 8))
		draw_rect(r, Color(PAPER, a))
		draw_rect(r, Color(INK, a), false, 1.5)
