extends Node2D
class_name Dungeon
## Level 1 dungeon: shows one floor at a time, moves the fighter between floors by the stairs,
## keeps the camera on the fighter. Debug args: `-- --floor=N` start on floor N, `--zoom=Z` camera zoom,
## `--at=X,Y` start on that tile.

signal floor_changed(index: int, floor_name: String)
signal room_locked(room_id: String)
signal room_cleared(room_id: String)
signal fighter_respawned
signal loot_smashed(room_id: String, rewards: int)
signal slid                                 # the fighter went down a slide

const PLACEHOLDER_CAMERA_ZOOM := 0.78   # 0.9 zoomed out 13%
const PLACEHOLDER_STAIRS_COOLDOWN := 0.5   # seconds after arriving before stairs work again
const PLACEHOLDER_RESPAWN_DELAY := 1.2     # s lying on the floor before coming back
const PLACEHOLDER_MOBS_RETURN_DELAY := 2.0 # s after a loot pile bursts before the room's dead mobs come back
const PLACEHOLDER_SAND_SLOW := 0.6         # walking speed on sand (dash and roll are not slowed)
const PLACEHOLDER_SLIDE_TIME := 0.45       # s to whoosh down a slide
@export var fighter_path: NodePath = ^"../Fighter"
@export var act := 1                        # 1 = the university (LevelData), 2 = the kindergarten (Level2Data)

var floors: Array = LevelData.FLOORS        # this act's floors
var fighter: Fighter
var camera: Camera2D
var floor_index := -1
var view: FloorView
var cleared := {}                           # room id -> true, kept across floors and deaths
var looted := {}                            # room id -> true once its loot pile burst, kept the same way
var _mobs_return := {}                      # room id -> s left before its dead mobs come back (this floor only)
var _stairs_cooldown := 0.0
var _respawn_left := 0.0
var _slide_from := Vector2.INF              # set while she rides a slide (world positions)
var _slide_to := Vector2.INF
var _slide_t := 0.0

func _ready() -> void:
	if act == 2:
		floors = Level2Data.FLOORS
	elif act == 3:
		floors = Level3Data.FLOORS
	fighter = get_node(fighter_path)
	fighter.died.connect(func(): _respawn_left = PLACEHOLDER_RESPAWN_DELAY)
	camera = fighter.get_node_or_null("Camera")
	var start_floor := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--floor="):
			start_floor = clampi(int(arg.trim_prefix("--floor=")), 0, floors.size() - 1)
		elif arg.begins_with("--zoom=") and camera:
			camera.zoom = Vector2.ONE * float(arg.trim_prefix("--zoom="))
	if camera and camera.zoom == Vector2.ONE:
		camera.zoom = Vector2.ONE * PLACEHOLDER_CAMERA_ZOOM
	var start_tile: Vector2i = floors[0].start if start_floor == 0 else _arrival_on(start_floor)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--at="):               # debug / screenshots: start on this tile, `--at=X,Y`
			var xy := arg.trim_prefix("--at=").split(",")
			start_tile = Vector2i(int(xy[0]), int(xy[1]))
	go_to_floor(start_floor, start_tile)

## First tile a fighter arrives on when coming to this floor by its first stairs (debug start).
func _arrival_on(index: int) -> Vector2i:
	var stair: Dictionary = floors[index].stairs[0]
	var back: Dictionary = floors[stair.to]
	for s in back.stairs:
		if s.to == index:
			return s.arrive
	return stair.arrive

## Where the fighter comes back on this floor (after a death or an online rejoin).
func arrival_tile(index: int) -> Vector2i:
	return floors[0].start if index == 0 else _arrival_on(index)

func go_to_floor(index: int, arrive_tile: Vector2i) -> void:
	if view:
		view.queue_free()
		remove_child(view)
	floor_index = index
	view = FloorView.new()
	view.name = "Floor%d" % index
	_end_slide()
	view.build(floors[index], _done_rooms(), looted)
	view.stairs_entered.connect(_on_stairs)
	view.mob_adopted.connect(func(mob: Mob): mob.defeated.connect(_on_mob_defeated))
	add_child(view)
	_mobs_return.clear()
	for room_id in view.mobs_by_room:
		for mob in view.mobs_by_room[room_id]:
			mob.defeated.connect(_on_mob_defeated)
	for npc in view.npcs:
		npc.fighter = fighter
	for door in view.doors:
		door.fighter = fighter
	for room_id in view.piles:
		view.piles[room_id].fighter = fighter
		view.piles[room_id].smashed.connect(_on_pile_smashed.bind(room_id))
	for r in floors[index].rooms:
		if _gate_shut(r):
			view.lock_room(r.id)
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
		label.text = floors[index].name
	floor_changed.emit(index, floors[index].name)

func _physics_process(delta: float) -> void:
	_stairs_cooldown = maxf(_stairs_cooldown - delta, 0.0)
	if _respawn_left > 0.0:
		_respawn_left -= delta
		if _respawn_left <= 0.0:
			respawn()
		return
	for room_id in _mobs_return.keys():
		_mobs_return[room_id] -= delta
		if _mobs_return[room_id] <= 0.0:
			_mobs_return.erase(room_id)
			for mob in view.respawn_dead_mobs(room_id):
				mob.defeated.connect(_on_mob_defeated)
				mob.activate(fighter)
	_ground_effects(delta)
	_guard_rooms()

## Walking into a room with mobs (fully past its doorway) locks it and wakes the mobs.
func _guard_rooms() -> void:
	if view == null or fighter.dead:
		return
	var room_id := view.room_at(fighter.global_position)
	if room_id == "" or view.is_locked(room_id) or view.no_lock.has(room_id) or view.living_mobs(room_id).is_empty():
		return
	for t in view.doorway_tiles(room_id):
		var r := FloorView.px(Rect2i(t, Vector2i.ONE)).grow(Fighter.RADIUS + 2.0)
		if r.has_point(fighter.global_position):
			return
	view.lock_room(room_id)
	Mob.alert_all(view.living_mobs(room_id), fighter)    # the nearest notices her first, far / hidden ones later
	room_locked.emit(room_id)

func _on_mob_defeated(mob: Mob) -> void:
	var left := view.living_mobs(mob.room_id).filter(func(m): return m != mob)
	if not left.is_empty() or cleared.has(mob.room_id):
		return
	cleared[mob.room_id] = true
	view.unlock_room(mob.room_id)
	view.open_doors(cleared)                 # the front door, once the Book Golem is beaten
	for r in floors[floor_index].rooms:      # a room on this floor that was waiting for this one (Sala Giochi)
		if r.has("unlock_when_rooms") and not cleared.has(r.id) and not _gate_shut(r) and room_at(fighter.global_position) != r.id:
			view.unlock_room(r.id)
	room_cleared.emit(mob.room_id)

func _on_pile_smashed(rewards: int, room_id: String) -> void:
	looted[room_id] = true
	_mobs_return[room_id] = PLACEHOLDER_MOBS_RETURN_DELAY
	loot_smashed.emit(room_id, rewards)

## A room is done when its mobs are beaten, or when it has none to beat.
func room_done(room_id: String) -> bool:
	if cleared.has(room_id):
		return true
	for fl in floors:
		for r in fl.rooms:
			if r.id == room_id:
				return not r.has("mobs")
	return false

## Done rooms as a dictionary (what FloorView needs to open doors and skip beaten mobs).
func _done_rooms() -> Dictionary:
	var out := cleared.duplicate()
	for fl in floors:
		for r in fl.rooms:
			if not r.has("mobs"):
				out[r.id] = true
	return out

## True while a room's doorways must stay locked from outside (other floors or rooms not done yet).
func _gate_shut(r: Dictionary) -> bool:
	if r.has("unlock_when_cleared") and not r.unlock_when_cleared.all(is_floor_cleared):
		return true
	return r.has("unlock_when_rooms") and not r.unlock_when_rooms.all(room_done)

## Sand slows her walk, puddles make her slip, glue holds her, the slide's ladder tile sends her down the slide.
func _ground_effects(delta: float) -> void:
	if view == null or fighter.dead:
		return
	if _slide_to != Vector2.INF:
		_slide_t += delta / PLACEHOLDER_SLIDE_TIME
		fighter.global_position = _slide_from.lerp(_slide_to, minf(_slide_t, 1.0))
		if _slide_t >= 1.0:
			_end_slide()
		return
	var t := FloorView.tile_at(fighter.global_position)
	fighter.ground_factor = PLACEHOLDER_SAND_SLOW if view.sand_tiles.has(t) else 1.0
	fighter.slippery = view.puddle_tiles.has(t) or SlimeBlob.at(get_tree(), fighter.global_position)
	fighter.glue_factor = GluePuddle.factor_at(get_tree(), fighter.global_position)
	if fighter.floating:                         # Palloncino: nothing on the floor touches her
		fighter.ground_factor = 1.0
		fighter.slippery = false
		fighter.glue_factor = 1.0
	if view.slides.has(t) and not fighter.rooted:
		_slide_from = fighter.global_position
		_slide_to = FloorView.tile_center(view.slides[t])
		_slide_t = 0.0
		fighter.rooted = true
		fighter.collision_mask = 0               # she rides over the slide's solid body
		slid.emit()

func _end_slide() -> void:
	if _slide_to != Vector2.INF and fighter:
		fighter.rooted = false
		fighter.collision_mask = Fighter.LAYER_WALLS | Fighter.LAYER_LOW
		fighter.velocity = Vector2.ZERO
	_slide_to = Vector2.INF

## True when every mob room of that floor has been cleared.
func is_floor_cleared(index: int) -> bool:
	for r in floors[index].rooms:
		if r.has("mobs") and not cleared.has(r.id):
			return false
	return true

## After dying: back on this floor's arrival point with full health; the room you died in resets
## (its mobs come back at full health, doors open). Cleared rooms stay cleared.
func respawn() -> void:
	_respawn_left = 0.0
	fighter.revive()
	go_to_floor(floor_index, arrival_tile(floor_index))
	fighter_respawned.emit()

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
