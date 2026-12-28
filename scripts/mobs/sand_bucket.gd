extends Mob
class_name SandBucket
## Kindergarten K12, Secchiello: a shadow marks where the fighter stands, it leaps there (can't be hit in the
## air) and slams down: ring damage + push. Then it hops off and a sand castle is left on the spot. Castles are
## solid and take 2 hits to break; a bucket keeps at most 3 standing. "IL MIO CASTELLO!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 12
const PLACEHOLDER_SPEED := 60.0
const PLACEHOLDER_KEEP_DISTANCE := 150.0
const PLACEHOLDER_LEAP_RANGE := 300.0      # px it jumps at most
const PLACEHOLDER_SLAM_RADIUS := 60.0
const PLACEHOLDER_SLAM_DAMAGE := Damage.SMALL
const PLACEHOLDER_SLAM_PUSH := 380.0
const PLACEHOLDER_MAX_CASTLES := 3
const PLACEHOLDER_HOP_OFF := 70.0          # px it hops away from its castle
const LEAP_HEIGHT := 90.0                  # px
const HOP_HEIGHT := 16.0                   # px
## Loop times (sketch "crouch" / "tele" / "castle"): shadow from 1.12 s, leaps 1.28 s, slams at 1.88 s, hops
## off, the castle is up at 2.12 s.
const AIM_AT := 1.12
const LEAP_AT := 1.28
const SLAM_AT := 1.88
const CASTLE_AT := 2.12

var slams := 0
var castles: Array = []                    # its SandCastle nodes still standing
var _spot := Vector2.INF                   # where it will land (INF = not aiming)
var _landed := Vector2.INF                 # where it slammed down: the castle goes there
var _off := Vector2.ZERO                   # direction of the hop off

func _init() -> void:
	super()
	mob_id = "sand_bucket"
	max_health = act2_health(PLACEHOLDER_HEALTH)
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 0.8
	idle_range = Vector2(0.0, 0.8)
	art_scale = 0.85
	bubble_text = "IL MIO CASTELLO!"
	bubble_at = 2.12                        # as its castle rises
	events = {"aim": AIM_AT, "slam": SLAM_AT, "castle": CASTLE_AT}
	windups = {1.24: PLACEHOLDER_WINDUP}       # shadow down, before the leap

func is_airborne() -> bool:
	return active and _spot != Vector2.INF and loop_t >= LEAP_AT and loop_t < SLAM_AT

func can_be_hit() -> bool:
	return not is_airborne()

func castle_count() -> int:
	castles = castles.filter(func(c): return is_instance_valid(c) and not c.is_queued_for_deletion())
	return castles.size()

func _on_event(e: String) -> void:
	if e == "aim":
		_spot = Vector2.INF
		if target and not target.dead:
			_spot = global_position + (target.global_position - global_position).limit_length(PLACEHOLDER_LEAP_RANGE)
	elif e == "slam" and _spot != Vector2.INF:
		slams += 1
		_landed = global_position
		Follower.hurt_near(get_tree(), global_position, PLACEHOLDER_SLAM_RADIUS, act2_damage(PLACEHOLDER_SLAM_DAMAGE))
		_spot = Vector2.INF
		_off = Vector2.RIGHT
		if target and not target.dead:
			var to := target.global_position - global_position
			_off = -to.normalized() if to != Vector2.ZERO else Vector2.RIGHT
			if to.length() <= PLACEHOLDER_SLAM_RADIUS:
				target.take_ground_hit(act2_damage(PLACEHOLDER_SLAM_DAMAGE))
				target.knockback((to.normalized() if to != Vector2.ZERO else Vector2.DOWN) * PLACEHOLDER_SLAM_PUSH)
	elif e == "castle" and _landed != Vector2.INF:
		if castle_count() < PLACEHOLDER_MAX_CASTLES:
			var c := SandCastle.new()
			c.position = _landed
			_floor().add_child(c)
			castles.append(c)
		_landed = Vector2.INF

func _physics_process(delta: float) -> void:
	if is_on_strike() or is_scared():        # no leap left half done
		_spot = Vector2.INF
		_landed = Vector2.INF
	super(delta)

func _velocity() -> Vector2:
	if _spot != Vector2.INF and loop_t >= LEAP_AT and loop_t < SLAM_AT:
		var to := _spot - global_position
		var left := maxf(SLAM_AT - loop_t, 1.0 / 60.0)
		return to / left
	if _landed != Vector2.INF and loop_t >= SLAM_AT and loop_t < CASTLE_AT:
		return _off * (PLACEHOLDER_HOP_OFF / (CASTLE_AT - SLAM_AT))
	if loop_t >= AIM_AT and loop_t < CASTLE_AT:
		return Vector2.ZERO
	return super()

## Height of the bucket above the floor at loop time `t` (px, up = negative).
func lift(t: float) -> float:
	if t >= LEAP_AT and t < SLAM_AT and _spot != Vector2.INF:
		var u := (t - LEAP_AT) / (SLAM_AT - LEAP_AT)
		return -LEAP_HEIGHT * 4.0 * u * (1.0 - u)
	if t >= SLAM_AT and t < CASTLE_AT and _landed != Vector2.INF:
		return -HOP_HEIGHT * sin(PI * (t - SLAM_AT) / (CASTLE_AT - SLAM_AT))
	return 0.0

func _show_frame() -> void:
	super()
	if body:
		body.position.y = lift(loop_t) if active else 0.0
		bubble.position.y = body.position.y - _anchor.y * art_scale - 6

func _draw() -> void:
	if active and _spot != Vector2.INF:        # the shadow that marks the spot
		draw_set_transform(_spot - global_position, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, PLACEHOLDER_SLAM_RADIUS, Color(0.35, 0.32, 0.27, 0.22))
		draw_arc(Vector2.ZERO, PLACEHOLDER_SLAM_RADIUS, 0, TAU, 32, Color(0.35, 0.32, 0.27, 0.6), 2.0)
		draw_set_transform(Vector2.ZERO)
	if not is_airborne():
		super()
