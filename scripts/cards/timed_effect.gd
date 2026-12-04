extends Node2D
class_name TimedEffect
## A card effect that lasts a while, living on the fighter (one node per effect; playing the card
## again adds one more full duration and a level). Devastazione: hits reach farther (pierce). Rilassamento: standing
## still gives mana. Risarcimento: health lost comes back as mana. A small ring above the fighter shows the time left.

signal ended   # the time ran out (sounds hook here)

const PLACEHOLDER_DEVASTAZIONE_TIME := 15.0
const PLACEHOLDER_DEVASTAZIONE_REACH := 2.0     # attack reach multiplier
const PLACEHOLDER_RILASSAMENTO_TIME := 20.0
const PLACEHOLDER_RILASSAMENTO_MANA_EVERY := 1.0  # s standing still per +1 mana
const PLACEHOLDER_RISARCIMENTO_TIME := 10.0
const STILL_SPEED := 5.0                         # px/s: below this the fighter "does not move"

var kind := ""
var duration := 0.0
var time_left := 0.0
var _still := 0.0

## Starts (or restarts) the effect `kind` on the fighter.
static func start(f: Fighter, effect: String) -> TimedEffect:
	var node_name := "Effect_" + effect
	var e: TimedEffect = f.get_node_or_null(node_name)
	if e == null:
		e = TimedEffect.new()
		e.name = node_name
		e.kind = effect
		f.add_child(e)
		if effect == "risarcimento":
			f.damaged.connect(e._on_damaged)
	# Played again while on: one more full duration on top of the time left, and a level up (+damage).
	var base: float = {"devastazione": PLACEHOLDER_DEVASTAZIONE_TIME, "rilassamento": PLACEHOLDER_RILASSAMENTO_TIME,
		"risarcimento": PLACEHOLDER_RISARCIMENTO_TIME}[effect]
	e.time_left = maxf(e.time_left, 0.0) + base
	e.duration = e.time_left
	f.level_up(effect)
	if effect == "devastazione":
		f.reach_multiplier = PLACEHOLDER_DEVASTAZIONE_REACH
		f.free_combos = true
	return e

## Risarcimento: mana back equal to the health lost.
func _on_damaged(amount: int) -> void:
	get_node("/root/Game").add_mana(amount)

func _physics_process(delta: float) -> void:
	var f := get_parent() as Fighter
	time_left -= delta
	if kind == "rilassamento" and f and not f.dead:
		if f.velocity.length() < STILL_SPEED:
			_still += delta
			if _still >= PLACEHOLDER_RILASSAMENTO_MANA_EVERY:
				_still -= PLACEHOLDER_RILASSAMENTO_MANA_EVERY
				get_node("/root/Game").add_mana(1)   # by path: tests compile card scripts without autoloads
		else:
			_still = 0.0
	if time_left <= 0.0:
		if kind == "devastazione" and f:
			f.reach_multiplier = 1.0
			f.free_combos = false
		if f:
			f.card_levels.erase(kind)    # used up: the level starts again from 1
		ended.emit()
		queue_free()
	queue_redraw()

func _draw() -> void:
	var x: float = {"devastazione": -16.0, "rilassamento": 16.0, "risarcimento": 32.0}[kind]
	var c := Vector2(x, -Fighter.RADIUS - 14)
	var col: Color = {"devastazione": Color(0.75, 0.2, 0.2), "rilassamento": Color(0.2, 0.55, 0.3),
		"risarcimento": Color(0.29, 0.56, 0.85)}[kind]
	draw_circle(c, 5, col)
	draw_arc(c, 8, -PI / 2, -PI / 2 + TAU * clampf(time_left / duration, 0.0, 1.0), 20, col, 2.0)
