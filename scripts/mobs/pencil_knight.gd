extends Mob
class_name PencilKnight
## History: a little knight with a pencil lance. Walks closer, leans back, then charges in a straight
## line at where the fighter was (stops at walls). The lance tip draws a graphite line on the page
## (harmless, fades). Being run over hurts and pushes. "CHAAARGE!"

const PLACEHOLDER_WINDUP := 0.7          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 7
const PLACEHOLDER_SPEED := 75.0
const PLACEHOLDER_KEEP_DISTANCE := 150.0
const PLACEHOLDER_CHARGE_SPEED := 520.0
const PLACEHOLDER_CHARGE_DAMAGE := Damage.SMALL
const PLACEHOLDER_CHARGE_PUSH := 460.0
const PLACEHOLDER_HIT_RADIUS := 30.0       # px between knight and fighter
const PLACEHOLDER_LINE_STAYS := 2.0        # s the graphite line stays after the charge
## Loop times (sketch "run"/"lean"): walks 0-0.88 s, leans back to 1.2 s, charges 1.2-2.08 s, walks again from 2.8 s.
const CHARGE_FROM := 1.2
const CHARGE_UNTIL := 2.08
const WALK_AGAIN := 2.8
const TIP := Vector2(58, -24)              # lance tip, baked sketch px from the feet

var charges := 0
var _charge_dir := Vector2.ZERO
var _hit_this_charge := false
var _followers_hit := {}                 # followers this charge already hurt
var _line: GraphiteLine

func _init() -> void:
	super()
	mob_id = "pencil_knight"
	max_health = PLACEHOLDER_HEALTH
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 0.88
	idle_range = Vector2(0.0, 0.8)
	art_scale = 0.62
	bubble_text = "CHAAARGE!"
	bubble_at = 1.12                        # sketch: bubble pops at 28 %
	events = {"charge": CHARGE_FROM, "stop": CHARGE_UNTIL}
	windups = {1.16: PLACEHOLDER_WINDUP}       # leaned back

func is_charging() -> bool:
	return _charge_dir != Vector2.ZERO

func _on_event(e: String) -> void:
	if e == "charge" and target and not target.dead:
		_charge_dir = (target.global_position - global_position).normalized()
		_hit_this_charge = false
		_followers_hit.clear()
		charges += 1
		_line = GraphiteLine.new()
		_floor().add_child(_line)
	elif e == "stop":
		_end_charge()

func _end_charge() -> void:
	_charge_dir = Vector2.ZERO
	if _line:
		_line.fade_after(PLACEHOLDER_LINE_STAYS)
		_line = null

func _velocity() -> Vector2:
	if is_charging():
		return _charge_dir * PLACEHOLDER_CHARGE_SPEED
	if loop_t >= WALK_AGAIN:
		var to := target.global_position - global_position
		return to.normalized() * speed if to.length() > keep_distance else Vector2.ZERO
	return super()

func _physics_process(delta: float) -> void:
	super(delta)
	if not is_charging() or frozen_left > 0.0:
		return
	if absf(_charge_dir.x) > 0.05:
		body.scale.x = absf(body.scale.x) * signf(_charge_dir.x)
	if _line:
		_line.add(art_point(TIP))
	if get_slide_collision_count() > 0:      # hit a wall or furniture
		_end_charge()
		return
	if not is_on_strike():
		Follower.hurt_near(get_tree(), global_position, PLACEHOLDER_HIT_RADIUS, PLACEHOLDER_CHARGE_DAMAGE, _followers_hit)
	if not _hit_this_charge and not is_on_strike() and target and not target.dead \
			and global_position.distance_to(target.global_position) <= PLACEHOLDER_HIT_RADIUS:
		_hit_this_charge = true
		target.take_damage(PLACEHOLDER_CHARGE_DAMAGE)
		target.knockback(_charge_dir * PLACEHOLDER_CHARGE_PUSH)

func _exit_tree() -> void:
	if _line and is_instance_valid(_line):
		_line.fade_after(0.0)

## The graphite line left on the page by the lance tip. Decoration only.
class GraphiteLine extends Node2D:
	const GRAPHITE := Color(0.29, 0.29, 0.32, 0.9)
	var points := PackedVector2Array()
	var _left := -1.0

	func add(p: Vector2) -> void:
		points.append(p)
		queue_redraw()

	func fade_after(seconds: float) -> void:
		_left = seconds + 0.5

	func _process(delta: float) -> void:
		if _left < 0.0:
			return
		_left -= delta
		modulate.a = clampf(_left / 0.5, 0.0, 1.0)
		if _left <= 0.0:
			queue_free()

	func _draw() -> void:
		if points.size() >= 2:
			draw_polyline(points, GRAPHITE, 3.0, true)
