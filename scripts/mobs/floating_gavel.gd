extends Mob
class_name FloatingGavel
## Law: a flying gavel. Hovers over the fighter, winds up and slams down: shockwave ring that hurts
## and pushes away everything close. "ORDER!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 7
const PLACEHOLDER_SPEED := 120.0
const PLACEHOLDER_SLAM_RADIUS := 72.0      # px around the impact point
const PLACEHOLDER_SLAM_DAMAGE := Damage.SMALL
const PLACEHOLDER_SLAM_PUSH := 380.0

var slams := 0

func _init() -> void:
	super()
	mob_id = "floating_gavel"
	max_health = PLACEHOLDER_HEALTH
	speed = PLACEHOLDER_SPEED
	keep_distance = 6.0
	walk_until = 1.12                       # sketch: hovers over 0-28 %, then winds up
	idle_range = Vector2(0.0, 1.1)
	art_scale = 0.55
	faces_target = false                    # the gavel faces the viewer
	bubble_text = "ORDER!"
	bubble_at = 1.76                        # sketch: bubble pops at 44 %
	events = {"slam": 1.70}                 # sketch: impact at 42.5 %
	windups = {1.5: PLACEHOLDER_WINDUP}       # gavel raised

func _on_event(e: String) -> void:
	if e != "slam":
		return
	slams += 1
	Follower.hurt_near(get_tree(), global_position, PLACEHOLDER_SLAM_RADIUS, PLACEHOLDER_SLAM_DAMAGE)
	if target and not target.dead:
		var to := target.global_position - global_position
		if to.length() <= PLACEHOLDER_SLAM_RADIUS:
			target.take_ground_hit(PLACEHOLDER_SLAM_DAMAGE)
			target.knockback((to.normalized() if to != Vector2.ZERO else Vector2.DOWN) * PLACEHOLDER_SLAM_PUSH)
