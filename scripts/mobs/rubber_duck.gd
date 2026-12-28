extends Mob
class_name RubberDuck
## Kindergarten K04, Paperella di Gomma: moves only on puddles. Puffs up, squirts a straight water jet at the
## fighter and recoils backwards. The jet hurts a little and makes one random card in Player B's hand soggy
## (a "water" element hit: main.gd soaks the card). Stepping off the line dodges it. "QUA QUA!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 8
const PLACEHOLDER_SPEED := 70.0
const PLACEHOLDER_KEEP_DISTANCE := 170.0
const PLACEHOLDER_JET_LENGTH := 300.0      # px
const PLACEHOLDER_JET_WIDTH := 24.0        # px from the jet that still gets wet
const PLACEHOLDER_JET_DAMAGE := Damage.SCRATCH
const PLACEHOLDER_RECOIL := 26.0           # px backwards (only onto a puddle)
## Loop times (sketch "inflate" / "jet"): bobs, puffs up 0.72-1.6 s, squirts at 1.76 s, jet full at 2.08 s,
## gone at 2.72 s.
const SQUIRT_AT := 1.76
const JET_FULL := 2.08
const JET_END := 2.72
const BEAK := Vector2(30, -30)             # beak, baked sketch px from the anchor
const WATER := Color(0.25, 0.55, 0.92)

var squirts := 0
var _dir := Vector2.ZERO
var _jet_on := false
var _hit := false
var _followers_hit := {}                 # followers this jet already hurt

func _init() -> void:
	super()
	mob_id = "rubber_duck"
	max_health = act2_health(PLACEHOLDER_HEALTH)
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 0.72
	idle_range = Vector2(0.0, 0.7)
	art_scale = 0.8
	bubble_text = "QUA QUA!"
	bubble_at = 1.76                        # sketch: bubble pops at 44 %
	events = {"squirt": SQUIRT_AT}
	windups = {1.6: PLACEHOLDER_WINDUP}       # puffed up

func _on_puddle(p: Vector2) -> bool:
	var view := _floor() as FloorView
	return view == null or view.puddle_tiles.has(FloorView.tile_at(p))

## Length of the jet right now (0 = no jet).
func jet_length() -> float:
	if not _jet_on:
		return 0.0
	return PLACEHOLDER_JET_LENGTH * clampf((loop_t - SQUIRT_AT) / (JET_FULL - SQUIRT_AT), 0.0, 1.0)

func _on_event(e: String) -> void:
	if e != "squirt" or target == null or target.dead:
		return
	_dir = (target.global_position - art_point(BEAK)).normalized()
	_jet_on = true
	_hit = false
	_followers_hit.clear()
	squirts += 1
	if _on_puddle(global_position - _dir * PLACEHOLDER_RECOIL):
		move_and_collide(-_dir * PLACEHOLDER_RECOIL)

## Walks like any mob, but only where the next step is still a puddle. Shoved off its puddle, it waddles back
## to the nearest one.
func _velocity() -> Vector2:
	var view := _floor() as FloorView
	if view and not view.puddle_tiles.is_empty() and not _on_puddle(global_position):
		var best := Vector2.INF
		for t in view.puddle_tiles:
			var c := FloorView.tile_center(t)
			if c.distance_squared_to(global_position) < best.distance_squared_to(global_position):
				best = c
		return (best - global_position).normalized() * speed
	var v := super()
	for step in [v, Vector2(v.x, 0), Vector2(0, v.y)]:
		if step != Vector2.ZERO and _on_puddle(global_position + step.normalized() * 14.0):
			return step.normalized() * speed
	return Vector2.ZERO

func _physics_process(delta: float) -> void:
	super(delta)
	if not active or frozen_left > 0.0:
		return
	if _jet_on and (loop_t >= JET_END or loop_t < SQUIRT_AT):
		_jet_on = false
	var length := jet_length()
	if length > 0.0 and not is_on_strike():
		var start := art_point(BEAK)
		for fo in Follower.all(get_tree()):
			if not _followers_hit.has(fo) and Geometry2D.get_closest_point_to_segment(fo.global_position, start, start + _dir * length).distance_to(fo.global_position) <= PLACEHOLDER_JET_WIDTH:
				_followers_hit[fo] = true
				fo.take_damage(act2_damage(PLACEHOLDER_JET_DAMAGE))
	if length > 0.0 and not _hit and not is_on_strike() and target and not target.dead:
		var from := art_point(BEAK)
		var near := Geometry2D.get_closest_point_to_segment(target.global_position, from, from + _dir * length)
		if near.distance_to(target.global_position) <= PLACEHOLDER_JET_WIDTH:
			_hit = true
			target.take_element_hit(act2_damage(PLACEHOLDER_JET_DAMAGE), "water")

func _draw() -> void:
	var length := jet_length()
	if length > 0.0:
		var from := art_point(BEAK) - global_position
		var to := from + _dir * length
		draw_line(from, to, WATER, 7.0)
		draw_line(from, to, Color(0.8, 0.92, 1.0), 2.5)
		for k in 3:                             # drops at the jet's end
			draw_circle(to + _dir.rotated(-0.8 + 0.8 * k) * (8.0 + 4.0 * k), 3.5, WATER)
	super()
