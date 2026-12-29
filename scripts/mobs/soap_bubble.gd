extends Node2D
class_name SoapBubble
## The Flacone's soap bubble: big and slow, drifts in a straight line. Touching the fighter traps her inside:
## she floats, can't walk, dash, roll or use any weapon or ability, until it pops by itself. Anything that hits
## enemies pops it (it is in group "enemies" with take_damage), a dash or roll through it pops it too, and it
## pops on walls and when its Flacone is beaten. A fighter already held (teddy, another bubble) is not trapped again.

const PLACEHOLDER_SPEED := 70.0            # px/s
const PLACEHOLDER_LIFE := 6.0              # s before it pops by itself
const PLACEHOLDER_TRAP_TIME := 1.5         # s the fighter floats inside
const PLACEHOLDER_RADIUS := 24.0           # px
const TRAP_RADIUS := 40.0                  # px, drawn around the fighter while she is inside
const ART_SIZE := 30.0                     # px, the baked sprite

var velocity := Vector2.ZERO
var target: Fighter
var life := PLACEHOLDER_LIFE
var trapping := false
var trap_left := 0.0
var sprite: Sprite2D
var blower: Node                           # the Flacone that blew it: when it is gone, its bubbles pop
var _has_blower := false
var _t := 0.0

func setup(fighter: Fighter, direction: Vector2, from_mob: Node = null) -> void:
	target = fighter
	velocity = direction * PLACEHOLDER_SPEED
	blower = from_mob
	_has_blower = from_mob != null

func _ready() -> void:
	add_to_group("enemies")
	z_index = 5
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/mobs/soap_bubble/frame_00.png")
	sprite.scale = Vector2.ONE * (PLACEHOLDER_RADIUS * 2.0 / ART_SIZE)
	add_child(sprite)

func take_damage(_amount: float) -> void:
	pop()

func pop() -> void:
	if not is_queued_for_deletion():
		queue_free()

func _physics_process(delta: float) -> void:
	_t += delta
	sprite.position.y = sin(_t * 3.0) * 3.0          # wobbles as it floats
	var ok := target != null and is_instance_valid(target) and not target.dead
	if _has_blower and (not is_instance_valid(blower) or blower.is_queued_for_deletion()):
		pop()
		return
	if trapping:
		trap_left -= delta
		if not ok or trap_left <= 0.0:
			pop()
		else:
			global_position = target.global_position + Vector2(0, -Fighter.HERO_PIVOT)
		return
	position += velocity * delta
	life -= delta
	var view := get_parent() as FloorView
	if life <= 0.0 or (view and not view.floor_tiles.has(FloorView.tile_at(position))):
		pop()
		return
	if not ok or global_position.distance_to(target.global_position) > PLACEHOLDER_RADIUS + Fighter.RADIUS:
		return
	if target.is_dashing() or target.is_rolling():
		pop()
	elif not target.rooted:
		trapping = true
		trap_left = PLACEHOLDER_TRAP_TIME
		target.rooted = true
		target.silenced = true
		sprite.scale = Vector2.ONE * (TRAP_RADIUS * 2.0 / ART_SIZE)

func _exit_tree() -> void:
	if trapping and target and is_instance_valid(target):
		target.rooted = false
		target.silenced = false
