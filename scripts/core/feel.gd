extends Node
## Hit feel. Autoload name: Feel. Hooks objects as they appear (like Sfx) and adds:
## hit stop (the game nearly freezes for a moment when a hit lands) and camera shake. When the fighter is hurt she
## also flashes red and squashes, red ink and paper scraps fly off her, and red strokes close in on the screen edges.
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
const PLACEHOLDER_HURT_FLASH := 0.22     # s she stays red after a hit
const PLACEHOLDER_HURT_SQUASH := 0.25    # how much wider / flatter she pops, springs back over the flash
const PLACEHOLDER_HURT_WINDOW := 1.0     # s: the red counts all damage taken in this time
const PLACEHOLDER_HURT_FULL := 4.0       # damage in that time for the full red; less = proportionally lighter
const HURT_TINT := Color(1, 0.3, 0.3)    # same red as a hit mob
const PLACEHOLDER_SHAKE_DECAY := 40.0    # px per s the shake dies out

var enabled := true                      # tests switch it off so frame counts stay exact
var stop_left := 0.0                     # s of hit stop left (real time)
var shake := 0.0                         # px, current shake strength
var hurt_left := 0.0                     # s of red flash left on the fighter (real time)
var hurt_strength := 0.0                 # 0..1, how red the cue is
var _recent_hurt: Array = []             # [s until it no longer counts, amount] of each recent hit
var hurt_edge := HurtEdge.new()          # red strokes at the screen edges
var _frame_scale := 1.0                  # game speed the current frame started with
var _fighter: Node2D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hurt_edge)
	get_tree().node_added.connect(_hook)
	for node in get_tree().root.find_children("*", "Node2D", true, false):   # a level launched directly is already there
		_hook(node)

func _hook(node: Node) -> void:
	var script := node.get_script() as Script
	if script == null:
		return
	match script.get_global_name():
		"Fighter":
			_fighter = node
			node.snipped.connect(_on_snipped)
			node.damaged.connect(_on_hurt.bind(node))
		"Hammer":
			node.slammed.connect(func(h): hit(PLACEHOLDER_STOP_SLAM if h > 0 else 0.0, PLACEHOLDER_SHAKE_SLAM))

func _on_snipped(step: int, hits: int) -> void:
	if hits <= 0:
		return
	var spin: bool = step == Fighter.COMBO_LENGTH
	hit(PLACEHOLDER_STOP_SPIN if spin else PLACEHOLDER_STOP_SNIP, PLACEHOLDER_SHAKE_SPIN if spin else PLACEHOLDER_SHAKE_SNIP)

func _on_hurt(amount: int, f: Node2D) -> void:
	if not enabled:
		return
	hit(PLACEHOLDER_STOP_HURT, PLACEHOLDER_SHAKE_HURT)
	hurt_left = PLACEHOLDER_HURT_FLASH
	_recent_hurt.append([PLACEHOLDER_HURT_WINDOW, amount])
	var total := 0.0
	for h in _recent_hurt:
		total += h[1]
	hurt_strength = minf(total / PLACEHOLDER_HURT_FULL, 1.0)
	hurt_edge.show_hit(hurt_strength)
	HitScraps.spawn(f.get_parent(), f.body.global_position, Vector2.ZERO, Color(HurtEdge.RED, hurt_strength))
	_show_hurt()

## Red tint and squash on the hero sprite (feet stay put), back to normal when the time is up.
func _show_hurt() -> void:
	if not is_instance_valid(_fighter):
		return
	var k := hurt_left / PLACEHOLDER_HURT_FLASH
	_fighter.sprite.modulate = Color.WHITE.lerp(HURT_TINT, hurt_strength) if hurt_left > 0.0 else Color.WHITE
	_fighter.sprite.scale = Vector2(1.0 + PLACEHOLDER_HURT_SQUASH * k, 1.0 - PLACEHOLDER_HURT_SQUASH * 0.8 * k)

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
	# The hurt cue counts with the speed this frame started with: a hit slows the game mid-frame, and dividing that
	# frame's full delta by the slowed speed (`real`) would count it 20 times and end the cue before it is drawn.
	var cue := delta / maxf(_frame_scale, 0.0001)
	for h in _recent_hurt:
		h[0] -= cue
	_recent_hurt = _recent_hurt.filter(func(h): return h[0] > 0.0)
	if hurt_left > 0.0:
		hurt_left = maxf(hurt_left - cue, 0.0)
		_show_hurt()
	hurt_edge.tick(cue)
	(func(): _frame_scale = Engine.time_scale).call_deferred()
	var cam := _camera()
	if cam:
		cam.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake if shake > 0.0 else Vector2.ZERO

func _camera() -> Camera2D:
	if not is_instance_valid(_fighter):
		return null
	return _fighter.get_node_or_null("Camera") as Camera2D

## Ends hit stop, shake and the hurt cue at once (restart, tests).
func reset() -> void:
	stop_left = 0.0
	shake = 0.0
	hurt_left = 0.0
	_recent_hurt.clear()
	_show_hurt()
	hurt_edge.tick(HurtEdge.PLACEHOLDER_TIME)
	Engine.time_scale = 1.0
