extends Mob
class_name WindUpCar
## Kindergarten K01, Macchinina a Carica: stands still while its key winds, then zooms in a straight line down
## the road lane (it drives only on road tiles). Running the fighter over hurts and pushes. At a corner, the
## lane's end or a wall it spins out and sits dazed (free hits). "BRUM BRUM!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 10
const PLACEHOLDER_ZOOM_SPEED := 620.0
const PLACEHOLDER_ZOOM_DAMAGE := Damage.SMALL
const PLACEHOLDER_ZOOM_PUSH := 460.0
const PLACEHOLDER_HIT_RADIUS := 32.0       # px between car and fighter
const PLACEHOLDER_DAZE_TIME := 1.5         # s dazed after a spin-out
const PLACEHOLDER_ZOOM_CAP := 3.0          # s: a drive never lasts longer
## Loop times (sketch "drive"): key winds 0-1.6 s, drives from 1.6 s, spins out, dazed 2.4-3.04 s.
const ZOOM_AT := 1.6
const ZOOM_FRAME := 2.0                    # frame held while it drives (speed lines)
const DAZE_FRAME := 2.6                    # frame held while dazed (stars)
const DAZE_END := 3.04

var zooms := 0
var spin_outs := 0
var _dir := Vector2.ZERO
var _to_road := false                      # shoved off the road: it drives back to the nearest road tile
var _hit := false
var _followers_hit := {}                 # followers this zoom already hurt
var _daze_left := 0.0
var _zoom_time := 0.0

func _init() -> void:
	super()
	mob_id = "wind_up_car"
	max_health = act2_health(PLACEHOLDER_HEALTH)
	speed = 0.0
	idle_range = Vector2(0.0, 1.5)
	art_scale = 0.7
	faces_target = false
	bubble_text = "BRUM BRUM!"
	bubble_at = 1.76                        # sketch: bubble pops at 44 %
	events = {"zoom": ZOOM_AT}
	windups = {1.56: PLACEHOLDER_WINDUP}       # key wound

func is_zooming() -> bool:
	return _dir != Vector2.ZERO

func is_dazed() -> bool:
	return _daze_left > 0.0

func _on_event(e: String) -> void:
	if e != "zoom" or target == null or target.dead:
		return
	_dir = _road_dir()
	if _dir == Vector2.ZERO:
		return
	_hit = false
	_followers_hit.clear()
	_zoom_time = 0.0
	zooms += 1
	if absf(_dir.x) > 0.05:
		body.scale.x = absf(body.scale.x) * signf(_dir.x)

## Direction of the next drive: along the road, the way that leads most toward the fighter. Off the road: toward
## the nearest road tile. No road at all (not a kindergarten floor): straight at the fighter, left / right / up / down.
func _road_dir() -> Vector2:
	var to := (target.global_position - global_position).normalized()
	var view := _floor() as FloorView
	_to_road = false
	if view == null or view.road_tiles.is_empty():
		return Vector2(signf(to.x), 0) if absf(to.x) >= absf(to.y) else Vector2(0, signf(to.y))
	var here := FloorView.tile_at(global_position)
	if not view.is_road(here):
		var best := Vector2.INF
		for t in view.road_tiles:
			var c := FloorView.tile_center(t)
			if c.distance_squared_to(global_position) < best.distance_squared_to(global_position):
				best = c
		_to_road = true
		return (best - global_position).normalized()
	var pick := Vector2.ZERO
	var score := -2.0
	for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		if view.is_road(here + d) and Vector2(d).dot(to) > score:
			score = Vector2(d).dot(to)
			pick = Vector2(d)
	return pick

func _velocity() -> Vector2:
	return _dir * PLACEHOLDER_ZOOM_SPEED if is_zooming() else Vector2.ZERO

func _physics_process(delta: float) -> void:
	super(delta)
	if not active or frozen_left > 0.0:
		return
	if is_dazed():
		_daze_left -= delta
		if _daze_left <= 0.0:
			_daze_left = 0.0
			loop_hold = false
			loop_t = DAZE_END
		return
	if not is_zooming():
		return
	if loop_t >= ZOOM_FRAME:
		loop_hold = true
	_zoom_time += delta
	var view := _floor() as FloorView
	if not is_on_strike():
		Follower.hurt_near(get_tree(), global_position, PLACEHOLDER_HIT_RADIUS, act2_damage(PLACEHOLDER_ZOOM_DAMAGE), _followers_hit)
	if not _hit and not is_on_strike() and target and not target.dead \
			and global_position.distance_to(target.global_position) <= PLACEHOLDER_HIT_RADIUS:
		_hit = true
		target.take_damage(act2_damage(PLACEHOLDER_ZOOM_DAMAGE))
		target.knockback(_dir * PLACEHOLDER_ZOOM_PUSH)
	if _to_road:
		if view.is_road(FloorView.tile_at(global_position)) or get_slide_collision_count() > 0 or _zoom_time >= PLACEHOLDER_ZOOM_CAP:
			_dir = Vector2.ZERO                  # back on the road: no spin-out
			loop_hold = false
		return
	var lane_ends := view != null and not view.road_tiles.is_empty() and not view.is_road(FloorView.tile_at(global_position + _dir * 30.0))
	if lane_ends or get_slide_collision_count() > 0 or _zoom_time >= PLACEHOLDER_ZOOM_CAP:
		_spin_out()

func _spin_out() -> void:
	_dir = Vector2.ZERO
	_daze_left = PLACEHOLDER_DAZE_TIME
	loop_hold = true
	loop_t = DAZE_FRAME
	spin_outs += 1
