extends Mob
class_name BlockTower
## Kindergarten K02, Torre di Mattoncini: sways, leans back, then topples flat in a straight line toward where
## the fighter stood (a red dashed line warns first) and hops back up. Every hit knocks one block off: a
## shorter tower with a shorter line. "A, B, C... CADE!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 12
const PLACEHOLDER_SPEED := 45.0
const PLACEHOLDER_KEEP_DISTANCE := 70.0
const PLACEHOLDER_BLOCKS := 4
const PLACEHOLDER_LINE_LENGTH := 96.0      # px it reaches when it falls with all its blocks
const PLACEHOLDER_SHRINK_PER_BLOCK := 0.15 # of its size, lost with each block
const PLACEHOLDER_LINE_WIDTH := 30.0       # px from the line that still gets hit
const PLACEHOLDER_TOPPLE_DAMAGE := Damage.MEDIUM
const PLACEHOLDER_TOPPLE_PUSH := 300.0
## Loop times (sketch "topple"): sways 0-1.28 s, warning line from 0.88 s, leans back, flat at 1.76 s, lies
## until 2.88 s, back up at 3.44 s.
const AIM_AT := 0.88
const LEAN_AT := 1.28
const TOPPLE_AT := 1.76
const UP_FROM := 2.88
const UP_AT := 3.44

var blocks := PLACEHOLDER_BLOCKS
var topples := 0
var _dir := Vector2.RIGHT

func _init() -> void:
	super()
	mob_id = "block_tower"
	max_health = act2_health(PLACEHOLDER_HEALTH)
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 0.8
	idle_range = Vector2(0.0, 0.9)
	art_scale = 1.0
	bubble_text = "A, B, C... CADE!"
	bubble_at = 1.76                        # sketch: bubble pops at 44 %
	events = {"aim": AIM_AT, "topple": TOPPLE_AT}
	windups = {1.28: PLACEHOLDER_WINDUP}       # warning line down, before it falls

## Size of the tower now: 1 with all its blocks, smaller with each block lost.
func size_now() -> float:
	return 1.0 - PLACEHOLDER_SHRINK_PER_BLOCK * (PLACEHOLDER_BLOCKS - blocks)

func line_length() -> float:
	return PLACEHOLDER_LINE_LENGTH * size_now()

func _on_event(e: String) -> void:
	if target == null or target.dead:
		return
	if e == "aim":
		var to := target.global_position - global_position
		_dir = to.normalized() if to != Vector2.ZERO else Vector2.RIGHT
		if absf(_dir.x) > 0.05:
			body.scale.x = absf(body.scale.x) * signf(_dir.x)
	elif e == "topple":
		topples += 1
		var tip := global_position + _dir * line_length()
		for fo in Follower.all(get_tree()):
			if Geometry2D.get_closest_point_to_segment(fo.global_position, global_position, tip).distance_to(fo.global_position) <= PLACEHOLDER_LINE_WIDTH:
				fo.take_damage(act2_damage(PLACEHOLDER_TOPPLE_DAMAGE))
		var near := Geometry2D.get_closest_point_to_segment(target.global_position, global_position, tip)
		if near.distance_to(target.global_position) <= PLACEHOLDER_LINE_WIDTH:
			target.take_damage(act2_damage(PLACEHOLDER_TOPPLE_DAMAGE))
			target.knockback(_dir * PLACEHOLDER_TOPPLE_PUSH)

func _physics_process(delta: float) -> void:
	faces_target = not active or loop_t < AIM_AT or loop_t >= UP_AT     # it keeps its aim while it falls
	super(delta)

func take_damage(amount: float) -> void:
	var before := health
	super(amount)
	if health < before and health > 0 and blocks > 1:
		blocks -= 1
		body.scale = Vector2(signf(body.scale.x), 1.0) * art_scale * size_now()

## How far the art has fallen: 0 standing, 1 flat on the floor.
func _fall() -> float:
	if not active or loop_t < LEAN_AT or loop_t >= UP_AT:
		return 0.0
	if loop_t < TOPPLE_AT:
		return (loop_t - LEAN_AT) / (TOPPLE_AT - LEAN_AT)
	if loop_t < UP_FROM:
		return 1.0
	return 1.0 - (loop_t - UP_FROM) / (UP_AT - UP_FROM)

func _show_frame() -> void:
	super()
	if body:
		# The sketch falls sideways; turned so that, flat, it lies along the aimed line.
		body.rotation = (_dir * signf(body.scale.x)).angle() * _fall()

func _draw() -> void:
	if active and loop_t >= AIM_AT + 0.12 and loop_t < TOPPLE_AT:
		draw_dashed_line(Vector2.ZERO, _dir * line_length(), Color(0.85, 0.2, 0.18), 3.0, 10.0)
	super()
