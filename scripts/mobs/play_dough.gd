extends Mob
class_name PlayDough
## Kindergarten K07, Plastilina: flattens into a pancake, slides under the fighter and pops up (bump: damage +
## push). The combo's last hit splits it into 2 halves, each with half its health (only once: halves and a
## blob that merged back never split again). Halves crawl toward each other; touching for a while, they merge
## back into one. "UNO, ANZI DUE!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 12
const PLACEHOLDER_SPEED := 60.0
const PLACEHOLDER_KEEP_DISTANCE := 110.0
const PLACEHOLDER_SLIDE_SPEED := 300.0     # px/s as a pancake
const PLACEHOLDER_BUMP_RADIUS := 44.0
const PLACEHOLDER_BUMP_DAMAGE := Damage.SMALL
const PLACEHOLDER_BUMP_PUSH := 380.0
const PLACEHOLDER_HALF_SCALE := 0.65       # a half's size
const PLACEHOLDER_SPLIT_APART := 60.0      # px each half jumps sideways
const PLACEHOLDER_MERGE_DISTANCE := 34.0   # px: halves this close are touching
const PLACEHOLDER_MERGE_TIME := 1.0        # s touching before they merge
## Loop times (sketch "squash" / "slide"): idles, flat from 0.96 s, slides 1.04-1.84 s, pops up at 2.0 s.
const SLIDE_FROM := 1.04
const SLIDE_LOCK := 1.7                    # s: it stops following, so the bump can be dodged
const POP_AT := 2.0
const CRAWL_FROM := 2.6                    # s: halves crawl to each other again

var is_half := false
var can_split := true
var partner: PlayDough                     # the other half
var bumps := 0
var merges := 0
var _touch := 0.0

func _init() -> void:
	super()
	mob_id = "play_dough"
	max_health = act2_health(PLACEHOLDER_HEALTH)
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 0.72
	idle_range = Vector2(0.0, 0.7)
	art_scale = 0.8
	bubble_text = "UNO, ANZI DUE!"
	bubble_at = 1.76                        # sketch: bubble pops at 44 %
	events = {"pop": POP_AT}
	windups = {1.0: PLACEHOLDER_WINDUP}       # flat, before the slide

func _has_partner() -> bool:
	return partner != null and is_instance_valid(partner) and partner.health > 0 and not partner.is_queued_for_deletion()

func _on_event(e: String) -> void:
	if e != "pop":
		return
	bumps += 1
	Follower.hurt_near(get_tree(), global_position, PLACEHOLDER_BUMP_RADIUS, act2_damage(PLACEHOLDER_BUMP_DAMAGE))
	if target and not target.dead:
		var to := target.global_position - global_position
		if to.length() <= PLACEHOLDER_BUMP_RADIUS:
			target.take_damage(act2_damage(PLACEHOLDER_BUMP_DAMAGE))
			target.knockback((to.normalized() if to != Vector2.ZERO else Vector2.DOWN) * PLACEHOLDER_BUMP_PUSH)

func _velocity() -> Vector2:
	if loop_t >= SLIDE_FROM and loop_t < SLIDE_LOCK:
		var to := target.global_position - global_position
		return to.normalized() * minf(PLACEHOLDER_SLIDE_SPEED, to.length() * 60.0) if to.length() > 1.0 else Vector2.ZERO
	if _has_partner() and (loop_t < walk_until or loop_t >= CRAWL_FROM):
		var to := partner.global_position - global_position
		return to.normalized() * speed if to.length() > 4.0 else Vector2.ZERO
	return super()

func _physics_process(delta: float) -> void:
	super(delta)
	if not _has_partner() or get_instance_id() > partner.get_instance_id():    # one of the two keeps the time
		return
	if global_position.distance_to(partner.global_position) <= PLACEHOLDER_MERGE_DISTANCE:
		_touch += delta
		if _touch >= PLACEHOLDER_MERGE_TIME:
			_merge()
	else:
		_touch = 0.0

func take_damage(amount: int) -> void:
	var finisher := target != null and is_instance_valid(target) and target.is_attacking() and target.combo_step == Fighter.COMBO_LENGTH
	super(amount)
	if finisher and can_split and health >= 2 and not is_queued_for_deletion():
		_split()

func _split() -> void:
	can_split = false
	var total := health
	var other := PlayDough.new()
	other.can_split = false
	var side := Vector2.UP
	if target and target.global_position != global_position:
		side = (target.global_position - global_position).normalized().orthogonal()
	other.position = position
	var view := _floor() as FloorView
	if view and room_id != "":
		view.adopt_mob(other, room_id)       # it counts for clearing the room
	else:
		_floor().add_child(other)
	_become_half(ceili(total / 2.0))
	other._become_half(total / 2)
	if active:
		other.activate(target)
		other.loop_t = fposmod(loop_t + LOOP * 0.5, LOOP)     # the halves attack in turns
	move_and_collide(side * PLACEHOLDER_SPLIT_APART)
	other.move_and_collide(-side * PLACEHOLDER_SPLIT_APART)
	partner = other
	other.partner = self

func _become_half(hp: int) -> void:
	is_half = true
	max_health = ceili(act2_health(PLACEHOLDER_HEALTH) / 2.0)
	health = mini(hp, max_health)
	body.scale = Vector2(signf(body.scale.x), 1.0) * art_scale * PLACEHOLDER_HALF_SCALE
	queue_redraw()

func _merge() -> void:
	max_health = act2_health(PLACEHOLDER_HEALTH)
	health = mini(health + partner.health, max_health)
	is_half = false
	body.scale = Vector2(signf(body.scale.x), 1.0) * art_scale
	partner.partner = null
	partner.queue_free()                     # gone without counting as a kill
	partner = null
	_touch = 0.0
	merges += 1
	queue_redraw()
