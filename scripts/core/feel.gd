extends Node
## Hit feel. Autoload name: Feel. Hooks objects as they appear (like Sfx) and adds:
## hit stop (the game nearly freezes for a moment when a hit lands) and camera shake.
## Mob hit reactions (flash, squash, knockback) live in mob.gd.

const PLACEHOLDER_STOP_SNIP := 0.05      # s of hit stop when a snip lands
const PLACEHOLDER_STOP_SPIN := 0.09      # s, spin cut lands
const PLACEHOLDER_STOP_SLAM := 0.11      # s, hammer slam lands
const PLACEHOLDER_STOP_HURT := 0.07      # s, the fighter gets hit
const PLACEHOLDER_STOP_SPEED := 0.05     # game speed during hit stop
const PLACEHOLDER_SHAKE_SNIP := 3.0      # px of camera shake
const PLACEHOLDER_SHAKE_SPIN := 6.0
const PLACEHOLDER_SHAKE_SLAM := 10.0
const PLACEHOLDER_SHAKE_HURT := 7.0
const PLACEHOLDER_SHAKE_DECAY := 40.0    # px per s the shake dies out

var enabled := true                      # tests switch it off so frame counts stay exact
var stop_left := 0.0                     # s of hit stop left (real time)
var shake := 0.0                         # px, current shake strength
var _fighter: Node2D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_hook)

func _hook(node: Node) -> void:
	var script := node.get_script() as Script
	if script == null:
		return
	match script.get_global_name():
		"Fighter":
			_fighter = node
			node.snipped.connect(_on_snipped)
			node.damaged.connect(func(_a): hit(PLACEHOLDER_STOP_HURT, PLACEHOLDER_SHAKE_HURT))
		"Hammer":
			node.slammed.connect(func(h): hit(PLACEHOLDER_STOP_SLAM if h > 0 else 0.0, PLACEHOLDER_SHAKE_SLAM))

func _on_snipped(step: int, hits: int) -> void:
	if hits <= 0:
		return
	var spin: bool = step == Fighter.COMBO_LENGTH
	hit(PLACEHOLDER_STOP_SPIN if spin else PLACEHOLDER_STOP_SNIP, PLACEHOLDER_SHAKE_SPIN if spin else PLACEHOLDER_SHAKE_SNIP)

## Hit stop for `stop` s (longest one wins) and a camera shake of `strength` px.
func hit(stop: float, strength: float) -> void:
	if not enabled:
		return
	if stop > 0.0 and Net.running:
		Net.freeze(roundi(stop * Engine.physics_ticks_per_second))   # online: whole ticks, the same on both games
	elif stop > stop_left:
		stop_left = stop
		Engine.time_scale = PLACEHOLDER_STOP_SPEED
	shake = maxf(shake, strength)

func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.0001)   # delta is slowed by hit stop; count real time
	if stop_left > 0.0:
		stop_left = maxf(stop_left - real, 0.0)
		if stop_left == 0.0:
			Engine.time_scale = 1.0
	shake = maxf(shake - PLACEHOLDER_SHAKE_DECAY * real, 0.0)
	var cam := _camera()
	if cam:
		cam.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake if shake > 0.0 else Vector2.ZERO

func _camera() -> Camera2D:
	if not is_instance_valid(_fighter):
		return null
	return _fighter.get_node_or_null("Camera") as Camera2D

## Ends hit stop and shake at once (restart, tests).
func reset() -> void:
	stop_left = 0.0
	shake = 0.0
	Engine.time_scale = 1.0
