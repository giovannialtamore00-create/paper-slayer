extends Mob
class_name FootMonster
## History: the "footnote" became a foot. Hops 3 times closer, leaps out of view (can't be hit), its
## shadow slides under the fighter, then it stomps down: ring damage + push, the floor cracks
## (decoration). Dashing out of the shadow dodges it. "SEE BELOW!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 8
const PLACEHOLDER_SPEED := 90.0            # while hopping
const PLACEHOLDER_SHADOW_SPEED := 340.0    # shadow following the fighter while airborne
const PLACEHOLDER_STOMP_RADIUS := 70.0
const PLACEHOLDER_STOMP_DAMAGE := Damage.SMALL
const PLACEHOLDER_STOMP_PUSH := 400.0
const HOP_HEIGHT := 18.0                   # px
const LEAP_HEIGHT := 420.0                 # px: out of view
## Loop times (sketch "my"): 3 hops 0-1.2 s, leaps 1.2-1.52 s, in the air to 2.08 s, falls, stomps at 2.2 s.
const HOPS_UNTIL := 1.2
const UP_UNTIL := 1.52
const FALL_FROM := 2.08
const STOMP_AT := 2.2
const SHADOW_LOCK := 1.96                  # s: the shadow stops following, so the stomp can be dodged
const CRACK_UNTIL := 2.9

var stomps := 0

func _init() -> void:
	super()
	mob_id = "foot_monster"
	max_health = PLACEHOLDER_HEALTH
	speed = PLACEHOLDER_SPEED
	walk_until = HOPS_UNTIL
	idle_range = Vector2(0.0, 1.2)
	art_scale = 0.66
	bubble_text = "SEE BELOW!"
	bubble_at = 2.0                         # sketch: bubble pops at 50 %
	events = {"stomp": STOMP_AT}
	windups = {1.2: PLACEHOLDER_WINDUP}       # crouched, before the leap

func is_airborne() -> bool:
	return active and loop_t >= HOPS_UNTIL + 0.16 and loop_t < STOMP_AT

func can_be_hit() -> bool:
	return not is_airborne()

func _velocity() -> Vector2:
	if loop_t >= UP_UNTIL and loop_t < SHADOW_LOCK:
		var to := target.global_position - global_position
		return to.normalized() * minf(PLACEHOLDER_SHADOW_SPEED, to.length() * 60.0) if to.length() > 1.0 else Vector2.ZERO
	return super()

## Height of the foot above its shadow at loop time `t` (px, up = negative).
func lift(t: float) -> float:
	if t < HOPS_UNTIL:
		return -HOP_HEIGHT * sin(PI * fmod(t, 0.4) / 0.4)
	if t < UP_UNTIL:
		return -LEAP_HEIGHT * pow((t - HOPS_UNTIL) / (UP_UNTIL - HOPS_UNTIL), 2.0)
	if t < FALL_FROM:
		return -LEAP_HEIGHT
	if t < STOMP_AT:
		return -LEAP_HEIGHT * (1.0 - pow((t - FALL_FROM) / (STOMP_AT - FALL_FROM), 2.0))
	return 0.0

func _on_event(e: String) -> void:
	if e != "stomp":
		return
	stomps += 1
	Follower.hurt_near(get_tree(), global_position, PLACEHOLDER_STOMP_RADIUS, PLACEHOLDER_STOMP_DAMAGE)
	if target and not target.dead:
		var to := target.global_position - global_position
		if to.length() <= PLACEHOLDER_STOMP_RADIUS:
			target.take_ground_hit(PLACEHOLDER_STOMP_DAMAGE)
			target.knockback((to.normalized() if to != Vector2.ZERO else Vector2.DOWN) * PLACEHOLDER_STOMP_PUSH)

func _show_frame() -> void:
	super()
	if body:
		body.position.y = lift(loop_t) if active else lift(fmod(loop_t, HOPS_UNTIL))
		body.modulate.a = 1.0 + body.position.y / LEAP_HEIGHT     # fades out of view at the top
		bubble.position.y = body.position.y - _anchor.y * art_scale - 6

func _draw() -> void:
	# Shadow on the floor (grows as the foot falls), and the crack after the stomp.
	var h := clampf(-lift(loop_t) / LEAP_HEIGHT, 0.0, 1.0) if active else 0.0
	var s := lerpf(1.0, 0.35, h)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, 30.0 * s, Color(0.35, 0.32, 0.27, 0.3 + 0.15 * (1.0 - h)))
	draw_set_transform(Vector2.ZERO)
	if active and loop_t >= STOMP_AT and loop_t < CRACK_UNTIL:
		for a in [0.3, 1.4, 2.5, 3.6, 4.9]:
			var d := Vector2.from_angle(a)
			draw_polyline([d * 10.0, d * 26.0 + d.orthogonal() * 6.0, d * 44.0], INK, 2.5)
	if not is_airborne():
		super()
