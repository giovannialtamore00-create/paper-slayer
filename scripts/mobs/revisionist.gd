extends Mob
class_name Revisionist
## History: a tiny hooded scribe with a giant eraser. Harmless prankster: tiptoes to the nearest
## obstacle of its room (column, tomb, pedestal, table...), scrubs it off the page (gone, grey smudge,
## walkable), checks nobody saw and tiptoes away from the fighter. Never erases room walls.
## Must still be beaten to unlock the room. "THAT NEVER HAPPENED!"

const PLACEHOLDER_HEALTH := 6
const PLACEHOLDER_SPEED := 85.0
const PLACEHOLDER_ERASE_REACH := 40.0      # px from the obstacle's edge
## Loop times (sketch "walk"): tiptoes 0-1.12 s, scrubs 1.16-2.32 s, sneaks off 2.64-3.76 s.
const SCRUB_UNTIL := 2.32
const SNEAK_FROM := 2.64
const SNEAK_UNTIL := 3.76

var erases := 0
var goal := {}                             # obstacle being walked to: {"kind", "rect"}, empty = none

func _init() -> void:
	super()
	mob_id = "revisionist"
	max_health = PLACEHOLDER_HEALTH
	speed = PLACEHOLDER_SPEED
	walk_until = 1.12
	idle_range = Vector2(2.4, 2.6)          # stands still, looking around
	art_scale = 0.7
	faces_target = false
	bubble_text = "THAT NEVER HAPPENED!"
	bubble_at = 1.2                         # sketch: bubble pops at 30 %
	events = {"erase": SCRUB_UNTIL}         # sketch: patch fully gone at 58 %

func _view() -> FloorView:
	return _floor() as FloorView

func _pick_goal() -> void:
	goal = {}
	var view := _view()
	if view == null:
		return
	var best := INF
	for o in view.erasable_obstacles(room_id):
		var d := _gap_to(o.rect)
		if d < best:
			best = d
			goal = o

## Distance from the mob to the edge of an obstacle (px).
func _gap_to(rect: Rect2i) -> float:
	var r := FloorView.px(rect)
	var closest := Vector2(clampf(global_position.x, r.position.x, r.end.x), clampf(global_position.y, r.position.y, r.end.y))
	return global_position.distance_to(closest)

func _velocity() -> Vector2:
	if loop_t < walk_until:
		if goal.is_empty() or _view().erased.has(goal.rect):
			_pick_goal()
		if goal.is_empty() or _gap_to(goal.rect) <= PLACEHOLDER_ERASE_REACH * 0.5:
			return Vector2.ZERO
		return (FloorView.px(goal.rect).get_center() - global_position).normalized() * speed
	if loop_t >= SNEAK_FROM and loop_t < SNEAK_UNTIL:
		return (global_position - target.global_position).normalized() * speed
	return Vector2.ZERO

func _on_event(e: String) -> void:
	if e == "erase" and not goal.is_empty() and _gap_to(goal.rect) <= PLACEHOLDER_ERASE_REACH:
		_view().erase_obstacle(goal.rect)
		erases += 1
		goal = {}

func _physics_process(delta: float) -> void:
	super(delta)
	# The sketch faces right while walking/scrubbing and is drawn facing left while sneaking off.
	if absf(velocity.x) > 1.0:
		var sneaking := loop_t >= SNEAK_FROM
		body.scale.x = absf(body.scale.x) * signf(velocity.x) * (-1.0 if sneaking else 1.0)
	elif active and loop_t < SNEAK_FROM and not goal.is_empty():
		var dx := FloorView.px(goal.rect).get_center().x - global_position.x
		if absf(dx) > 4.0:
			body.scale.x = absf(body.scale.x) * signf(dx)
