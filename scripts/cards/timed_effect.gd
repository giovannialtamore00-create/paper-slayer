extends Node2D
class_name TimedEffect
## A card effect that lasts a while, living on the fighter (one node per effect; playing the card
## again restarts the timer). Devastazione: hits reach farther (pierce). Rilassamento: standing
## still gives mana. A small ring above the fighter shows the time left.

const PLACEHOLDER_DEVASTAZIONE_TIME := 15.0
const PLACEHOLDER_DEVASTAZIONE_REACH := 2.0     # attack reach multiplier
const PLACEHOLDER_RILASSAMENTO_TIME := 20.0
const PLACEHOLDER_RILASSAMENTO_MANA_EVERY := 1.0  # s standing still per +1 mana
const STILL_SPEED := 5.0                          # px/s: below this the fighter "does not move"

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
	e.duration = PLACEHOLDER_DEVASTAZIONE_TIME if effect == "devastazione" else PLACEHOLDER_RILASSAMENTO_TIME
	e.time_left = e.duration
	if effect == "devastazione":
		f.reach_multiplier = PLACEHOLDER_DEVASTAZIONE_REACH
	return e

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
		queue_free()
	queue_redraw()

func _draw() -> void:
	var c := Vector2(-16 if kind == "devastazione" else 16, -Fighter.RADIUS - 14)
	var col := Color(0.75, 0.2, 0.2) if kind == "devastazione" else Color(0.2, 0.55, 0.3)
	draw_circle(c, 5, col)
	draw_arc(c, 8, -PI / 2, -PI / 2 + TAU * clampf(time_left / duration, 0.0, 1.0), 20, col, 2.0)
