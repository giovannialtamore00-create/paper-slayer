extends Mob
class_name BigWorm
## Kindergarten K09, Lombricone: a big worm of 6 segments. It crawls in a wave (its body hurts to touch), rears
## and lunges head first in a straight line. A hit on a middle segment cuts it in 2 worms: the back half grows
## a new face. Pieces of 2 segments are minis: harmless, they run away. "ADESSO SIAMO IN DUE!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 18             # for all 6 segments; a piece has its share
const PLACEHOLDER_SEGMENTS := 6
const PLACEHOLDER_MIN_PIECE := 2           # segments: a cut never leaves less, and a piece this short is a mini
const PLACEHOLDER_SPEED := 55.0
const PLACEHOLDER_TOUCH_DAMAGE := Damage.SCRATCH
const PLACEHOLDER_TOUCH_COOLDOWN := 1.0    # s between two touch hits
const PLACEHOLDER_TOUCH_WIDTH := 14.0      # px from its body line
const PLACEHOLDER_LUNGE_DISTANCE := 170.0  # px
const PLACEHOLDER_LUNGE_DAMAGE := Damage.SMALL
const PLACEHOLDER_LUNGE_PUSH := 360.0
const PLACEHOLDER_LUNGE_WIDTH := 26.0      # px from its body line
const PLACEHOLDER_MINI_SPEED := 120.0      # px/s running away
const PLACEHOLDER_MINI_FLEE_DISTANCE := 260.0   # px: a mini runs when the fighter is this close
const PLACEHOLDER_CUT_APART := 30.0        # px the back half jumps back
## Loop times (sketch "crawl" / "front"): crawls 0-1.04 s, rears, lunges 1.52-1.76 s, gathers itself.
const REAR_AT := 1.04
const LUNGE_AT := 1.52
const LUNGE_TIME := 0.24
const CRAWL_LOOP := 1.0                    # s of the loop a mini keeps playing (the crawl)
## The baked frame: head on the right, then the body segments.
const HEAD_W := 29.0                       # px
const SEG_W := 22.0                        # px

var segments := PLACEHOLDER_SEGMENTS
var lunges := 0
var cuts := 0
var _dir := Vector2.RIGHT
var _lunge_left := 0.0
var _lunge_hit := false
var _followers_hit := {}                 # followers this lunge already hurt
var _touch_wait := 0.0

func _init() -> void:
	super()
	mob_id = "big_worm"
	max_health = act2_health(PLACEHOLDER_HEALTH)
	speed = PLACEHOLDER_SPEED
	walk_until = REAR_AT
	idle_range = Vector2(0.0, 1.0)
	art_scale = 0.9
	bubble_text = "ADESSO SIAMO IN DUE!"
	bubble_at = 1.76                        # sketch: bubble pops at 44 %
	events = {"rear": REAR_AT, "lunge": LUNGE_AT}
	windups = {1.48: PLACEHOLDER_WINDUP}       # reared up

func _ready() -> void:
	max_health = health_for(segments)
	super()
	_fit_art()

static func health_for(segs: int) -> int:
	return ceili(act2_health(PLACEHOLDER_HEALTH) * segs / float(PLACEHOLDER_SEGMENTS))

func is_mini() -> bool:
	return segments <= PLACEHOLDER_MIN_PIECE

func is_lunging() -> bool:
	return _lunge_left > 0.0

## Width of the worm in baked px: its head and its segments.
func art_width() -> float:
	return HEAD_W + SEG_W * segments

## Half its length on the floor, px.
func half_length() -> float:
	return art_width() * 0.5 * art_scale

## Shows only the head and the segments it still has (the tail end of the drawing is cut away); the mob stands
## under the middle of what is left.
func _fit_art() -> void:
	if is_mini():
		bubble_at = -1.0                    # minis say nothing
	if _frames.is_empty():
		return
	var full := float(_frames[0].get_width())
	var w := minf(art_width(), full)
	sprite.region_enabled = true
	sprite.region_rect = Rect2(full - w, 0, w, _frames[0].get_height())
	sprite.offset = Vector2(-w * 0.5, -_anchor.y)

## Its body on the floor: [tail end, head end].
func body_line() -> Array:
	var along := Vector2(signf(body.scale.x) * half_length(), 0)
	return [global_position - along, global_position + along]

func _near_body(p: Vector2, width: float) -> bool:
	var line := body_line()
	return Geometry2D.get_closest_point_to_segment(p, line[0], line[1]).distance_to(p) <= width + Fighter.RADIUS

func _on_event(e: String) -> void:
	if is_mini() or target == null or target.dead:
		return
	if e == "rear":
		var to := target.global_position - global_position
		_dir = to.normalized() if to != Vector2.ZERO else Vector2.RIGHT
	elif e == "lunge":
		_lunge_left = LUNGE_TIME
		_lunge_hit = false
		_followers_hit.clear()
		lunges += 1

func _velocity() -> Vector2:
	if is_mini():
		var away := global_position - target.global_position
		return away.normalized() * PLACEHOLDER_MINI_SPEED if away.length() < PLACEHOLDER_MINI_FLEE_DISTANCE else Vector2.ZERO
	if is_lunging():
		return _dir * (PLACEHOLDER_LUNGE_DISTANCE / LUNGE_TIME)
	return super()

func _physics_process(delta: float) -> void:
	faces_target = not is_mini() and not is_lunging()
	super(delta)
	if is_mini() and active and target and absf(velocity.x) > 4.0:
		body.scale.x = absf(body.scale.x) * signf(velocity.x)      # a mini looks where it runs
	_touch_wait = maxf(_touch_wait - delta, 0.0)
	if not active or frozen_left > 0.0 or is_mini() or is_on_strike() or is_scared() or target == null or target.dead:
		_lunge_left = 0.0
		return
	if is_lunging():
		_lunge_left = maxf(_lunge_left - delta, 0.0)
		for fo in Follower.all(get_tree()):
			if not _followers_hit.has(fo) and _near_body(fo.global_position, PLACEHOLDER_LUNGE_WIDTH):
				_followers_hit[fo] = true
				fo.take_damage(act2_damage(PLACEHOLDER_LUNGE_DAMAGE))
		if not _lunge_hit and _near_body(target.global_position, PLACEHOLDER_LUNGE_WIDTH):
			_lunge_hit = true
			target.take_damage(act2_damage(PLACEHOLDER_LUNGE_DAMAGE))
			target.knockback(_dir * PLACEHOLDER_LUNGE_PUSH)
			_touch_wait = PLACEHOLDER_TOUCH_COOLDOWN
	elif _touch_wait <= 0.0 and not target.is_rolling() and _near_body(target.global_position, PLACEHOLDER_TOUCH_WIDTH):
		_touch_wait = PLACEHOLDER_TOUCH_COOLDOWN
		target.take_damage(act2_damage(PLACEHOLDER_TOUCH_DAMAGE))

func _show_frame() -> void:
	if is_mini() and not _frames.is_empty():       # a mini only crawls: never the rear / lunge frames
		sprite.texture = _frames[int(fmod(loop_t, CRAWL_LOOP) * _fps) % _frames.size()]
		sprite.modulate = Color(1, 0.55, 0.55) if _flash > 0.0 else Color.WHITE
		queue_redraw()
		return
	super()

## Which body segment the fighter stands next to, counted from the tail (0); -1 = the head or past an end.
func segment_at(p: Vector2) -> int:
	var x := (p.x - global_position.x) * signf(body.scale.x) / art_scale + art_width() * 0.5
	if x < 0.0 or x >= SEG_W * segments:
		return -1
	return int(x / SEG_W)

func take_damage(amount: float) -> void:
	var seg := segment_at(target.global_position) if target and is_instance_valid(target) else -1
	var before := health
	super(amount)
	# a middle segment (not the tail end, not the one behind the head); both pieces keep at least
	# PLACEHOLDER_MIN_PIECE segments, so the cut moves along the body if it has to
	if health < before and health > 0 and not is_queued_for_deletion() \
			and segments >= PLACEHOLDER_MIN_PIECE * 2 and seg >= 1 and seg <= segments - 2:
		_cut(clampi(seg + 1, PLACEHOLDER_MIN_PIECE, segments - PLACEHOLDER_MIN_PIECE))

## Cuts the worm: the `back_segs` tail segments become a new worm with its own face, this one keeps the rest.
func _cut(back_segs: int) -> void:
	var front_segs := segments - back_segs
	var facing := signf(body.scale.x)
	var old_tail := global_position.x - facing * half_length()
	var old_head := global_position.x + facing * half_length()
	var total := health
	var back := BigWorm.new()
	back.segments = back_segs
	back.position = Vector2(old_tail + facing * back.half_length(), position.y)
	var view := _floor() as FloorView
	if view and room_id != "":
		view.adopt_mob(back, room_id)        # it counts for clearing the room
	else:
		_floor().add_child(back)
	segments = front_segs
	max_health = health_for(segments)
	health = clampf(ceilf(total * front_segs / float(front_segs + back_segs)), 1.0, max_health)
	back.health = clampf(total - health, 1.0, back.max_health)
	_fit_art()
	global_position.x = old_head - facing * half_length()
	back.body.scale.x = absf(back.body.scale.x) * facing
	if active:
		back.activate(target)
		back.loop_t = fposmod(loop_t + LOOP * 0.5, LOOP)     # the two attack in turns
	back.move_and_collide(Vector2(-facing * PLACEHOLDER_CUT_APART, 0))
	cuts += 1
	bubble.say(bubble_text)
	queue_redraw()
