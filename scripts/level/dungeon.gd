extends Node2D
class_name Dungeon
## Level 1 dungeon: shows one floor at a time, moves the fighter between floors by the stairs,
## keeps the camera on the fighter. Debug args: `-- --floor=N` start on floor N, `--zoom=Z` camera zoom.

signal floor_changed(index: int, floor_name: String)

const PLACEHOLDER_CAMERA_ZOOM := 0.78   # 0.9 zoomed out 13%
const PLACEHOLDER_STAIRS_COOLDOWN := 0.5   # seconds after arriving before stairs work again
@export var fighter_path: NodePath = ^"../Fighter"

var fighter: Fighter
var camera: Camera2D
var floor_index := -1
var view: FloorView
var _stairs_cooldown := 0.0

func _ready() -> void:
	fighter = get_node(fighter_path)
	camera = fighter.get_node_or_null("Camera")
	var start_floor := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--floor="):
			start_floor = clampi(int(arg.trim_prefix("--floor=")), 0, LevelData.FLOORS.size() - 1)
		elif arg.begins_with("--zoom=") and camera:
			camera.zoom = Vector2.ONE * float(arg.trim_prefix("--zoom="))
	if camera and camera.zoom == Vector2.ONE:
		camera.zoom = Vector2.ONE * PLACEHOLDER_CAMERA_ZOOM
	go_to_floor(start_floor, LevelData.FLOORS[0].start if start_floor == 0 else _arrival_on(start_floor))

## First tile a fighter arrives on when coming to this floor by its first stairs (debug start).
func _arrival_on(index: int) -> Vector2i:
	var stair: Dictionary = LevelData.FLOORS[index].stairs[0]
	var back: Dictionary = LevelData.FLOORS[stair.to]
	for s in back.stairs:
		if s.to == index:
			return s.arrive
	return stair.arrive

func go_to_floor(index: int, arrive_tile: Vector2i) -> void:
	if view:
		view.queue_free()
		remove_child(view)
	floor_index = index
	view = FloorView.new()
	view.name = "Floor%d" % index
	view.build(LevelData.FLOORS[index])
	view.stairs_entered.connect(_on_stairs)
	add_child(view)
	fighter.teleport_to(FloorView.tile_center(arrive_tile))
	_stairs_cooldown = PLACEHOLDER_STAIRS_COOLDOWN
	if camera:
		# The card hand covers the bottom of the screen: centre the fighter in the space above it,
		# and let the map scroll far enough that its bottom edge can sit above the cards.
		var hidden := card_area_height() / camera.zoom.y
		camera.offset = Vector2(0, hidden * 0.5)
		var b := view.bounds_px()
		camera.limit_left = int(b.position.x)
		camera.limit_top = int(b.position.y)
		camera.limit_right = int(b.end.x)
		camera.limit_bottom = int(b.end.y + hidden)
		camera.reset_smoothing()
	var label := get_node_or_null("../HUD/Floor") as Label
	if label:
		label.text = LevelData.FLOORS[index].name
	floor_changed.emit(index, LevelData.FLOORS[index].name)

func _physics_process(delta: float) -> void:
	_stairs_cooldown = maxf(_stairs_cooldown - delta, 0.0)

func _on_stairs(stair: Dictionary) -> void:
	if _stairs_cooldown > 0.0:
		return
	go_to_floor.call_deferred(stair.to, stair.arrive)
	_stairs_cooldown = PLACEHOLDER_STAIRS_COOLDOWN

## Screen height taken by Player B's hand. Looked up at runtime (no card class reference: tests compile this
## script before the Game autoload exists).
func card_area_height() -> float:
	var hand := get_node_or_null("../Cards/CardHand")
	return get_viewport_rect().size.y - hand.hand_top() if hand else 0.0

func room_at(p: Vector2) -> String:
	return view.room_at(p) if view else ""
