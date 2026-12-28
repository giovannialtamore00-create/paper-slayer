extends Mob
class_name Tombstone
## History: a tombstone with carved dates. Waddles closer, slams down, then skeleton hands erupt one
## after another in a line toward the fighter; standing on a hand while it is up hurts. Tanky.
## "REST IN PIECES!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 13
const PLACEHOLDER_SPEED := 60.0
const PLACEHOLDER_KEEP_DISTANCE := 110.0
const PLACEHOLDER_HANDS := 4
const PLACEHOLDER_HAND_GAP := 56.0         # px between hands
const PLACEHOLDER_HAND_DELAY := 0.25       # s between hands (sketch: .25 s)
const PLACEHOLDER_HAND_DAMAGE := Damage.SCRATCH
const PLACEHOLDER_HAND_RADIUS := 24.0

var slams := 0

func _init() -> void:
	super()
	mob_id = "tombstone"
	knock_weight = PLACEHOLDER_HEAVY_KNOCK
	max_health = PLACEHOLDER_HEALTH
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 1.2                        # sketch: waddles 0-30 %
	idle_range = Vector2(0.0, 1.2)
	art_scale = 0.6
	faces_target = false                    # the stone faces the viewer
	bubble_text = "REST IN PIECES!"
	bubble_at = 1.52                        # sketch: bubble pops at 38 %
	events = {"slam": 1.6}                  # sketch: lands at 40 %
	windups = {1.4: PLACEHOLDER_WINDUP}       # up in the air

func _on_event(e: String) -> void:
	if e != "slam" or target == null or target.dead:
		return
	slams += 1
	var dir := (target.global_position - global_position).normalized()
	var view := _floor() as FloorView
	for i in PLACEHOLDER_HANDS:
		var p := global_position + dir * PLACEHOLDER_HAND_GAP * (i + 1)
		if view and not view.walkable.has(FloorView.tile_at(p)):
			break                                # the line stops at walls and furniture
		var hand := SkeletonHand.new()
		hand.setup(target, PLACEHOLDER_HAND_DELAY * i, PLACEHOLDER_HAND_DAMAGE, PLACEHOLDER_HAND_RADIUS)
		hand.position = p
		_floor().add_child(hand)

## One skeleton hand: waits, rises from a dirt mound, hurts once if the fighter stands on it, sinks.
class SkeletonHand extends Node2D:
	const RISE := 0.12                       # s
	const UP := 0.8                          # s it stays up (sketch: 41-64 %)
	const SINK := 0.25
	var target: Fighter
	var damage := 1
	var radius := 24.0
	var hit := false
	var _followers_hit := {}                 # followers this hand already hurt
	var t := 0.0
	var sprite: Sprite2D

	func setup(fighter: Fighter, delay: float, dmg: int, r: float) -> void:
		target = fighter
		damage = dmg
		radius = r
		t = -delay
		z_index = 1
		scale = Vector2.ONE * 0.8
		sprite = Sprite2D.new()
		sprite.texture = load("res://assets/mobs/skeleton_hand/frame_00.png")
		sprite.centered = false
		sprite.offset = -Vector2(16, 36)     # anchor = base of the mound (meta.json)
		sprite.scale = Vector2(1.0, 0.0)
		add_child(sprite)

	func is_up() -> bool:
		return t >= RISE and t < RISE + UP

	func _physics_process(delta: float) -> void:
		t += delta
		if t < 0.0:
			return
		sprite.scale.y = clampf(t / RISE, 0.0, 1.0) if t < RISE + UP else clampf(1.0 - (t - RISE - UP) / SINK, 0.0, 1.0)
		if is_up() and not hit and target and not target.dead and global_position.distance_to(target.global_position) <= radius:
			hit = true
			target.take_ground_hit(damage)
		if is_up():
			Follower.hurt_near(get_tree(), global_position, radius, damage, _followers_hit)
		if t >= RISE + UP + SINK:
			queue_free()
