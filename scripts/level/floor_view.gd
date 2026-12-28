extends Node2D
class_name FloorView
## One floor of the dungeon, built from a LevelData floor: walkable grid, wall and obstacle
## collisions, stair triggers, and the ballpoint-pen drawing (blue ink on paper, mostly empty).

signal stairs_entered(stair: Dictionary)
signal mob_adopted(mob: Mob)                # a mob joined a room mid-fight (adopt_mob)

const T := LevelData.TILE
const PAPER := Color(0.97, 0.95, 0.89)
const LINE := Color(0.62, 0.74, 0.9, 0.35)
const INK := Color(0.13, 0.23, 0.55)
const INK_SOFT := Color(0.13, 0.23, 0.55, 0.35)
const MARGIN := 6                 # extra paper tiles around the floor (camera limit)
const PAPER_OVERHANG := 20        # paper tiles drawn beyond that, so no bare background ever shows
const HATCH_DEPTH := 1            # void tiles next to a wall that get hatching; the rest stays blank paper
const SMUDGE := Color(0.6, 0.59, 0.63, 0.45)
const LOW := ["table", "desk", "bench"]   # low furniture: the Rotolata roll passes under
## Short things: they block walking, but shots fly over them and mobs see over them. Everything else
## (walls, columns, shelves, cabinets, pedestals, lamps...) is tall: it stops shots and sight, drawn darker.
const SHOTS_PASS := ["table", "desk", "bench", "tomb", "pit"]
const TALL_SHADOW := Color(0.16, 0.18, 0.34, 0.22)
const TALL_INK := Color(0.08, 0.12, 0.3)

static func is_tall(kind: String) -> bool:
	return not (kind in SHOTS_PASS or kind in KinderProps.SHOTS_PASS)
const ERASABLE :=["column", "pedestal", "tomb", "table", "desk", "bench", "shelf", "cabinet"]   # not pits

var data: Dictionary
var size: Vector2i
var walkable := {}                # Vector2i -> true (floor tiles, obstacles excluded)
var floor_tiles := {}             # Vector2i -> true (floor tiles, obstacles included)
var room_of := {}                 # Vector2i -> room id
var mobs_by_room := {}            # room id -> Array of its living Mobs
var barriers := {}                # room id -> DoorBarrier while its doorways are locked
var obstacle_bodies := {}         # obstacle Rect2i -> its StaticBody2D
var erased := {}                  # obstacle Rect2i -> true once the Revisionist rubbed it off
var npcs: Array = []              # HeadsetChick etc. ("npcs" in level_data)
var piles := {}                   # room id -> its DocumentPile ("loot" in level_data)
var no_lock := {}                 # room id -> true: mobs came back after its pile burst, doors stay open
var doors: Array = []             # FrontDoor ("doors" in level_data)
var road_tiles := {}              # Vector2i -> true (room "roads": the Macchinina drives only there)
var puddle_tiles := {}            # Vector2i -> true (room "puddles": slippery)
var sand_tiles := {}              # Vector2i -> true (room "sand": slow)
var slides := {}                  # ladder tile -> landing tile (room "slide")
var pen: PenMesh                  # only while drawing: gathers the whole floor into a few draw calls
var _font: Font = ThemeDB.fallback_font

static func make_mob(mob_id: String) -> Mob:
	match mob_id:
		"goblin_judges": return GoblinJudges.new()
		"floating_gavel": return FloatingGavel.new()
		"paper_hole": return PaperHole.new()
		"appeal_ghost": return AppealGhost.new()
		"pencil_knight": return PencilKnight.new()
		"foot_monster": return FootMonster.new()
		"spinning_globe": return SpinningGlobe.new()
		"tombstone": return Tombstone.new()
		"revisionist": return Revisionist.new()
		"emperor_bust": return EmperorBust.new()
		"book_golem": return BookGolem.new()
		"ember_imp": return EmberImp.new()
		"frost_imp": return FrostImp.new()
		"wind_up_car": return WindUpCar.new()
		"block_tower": return BlockTower.new()
		"torn_teddy": return TornTeddy.new()
		"rubber_duck": return RubberDuck.new()
		"bubble_bottle": return BubbleBottle.new()
		"glue_bottle": return GlueBottle.new()
		"play_dough": return PlayDough.new()
		"worms": return Worms.new()
		"big_worm": return BigWorm.new()
		"snail": return Snail.new()
		"dandelion": return Dandelion.new()
		"sand_bucket": return SandBucket.new()
		"toy_chest": return ToyChest.new()
	push_error("Unknown mob id: %s" % mob_id)
	return null

## `cleared`: room id -> true for rooms already beaten (their mobs are not spawned again).
## `looted`: room id -> true for rooms whose loot pile is already smashed.
func build(floor_data: Dictionary, cleared := {}, looted := {}) -> void:
	data = floor_data
	size = floor_data.size
	for c in floor_data.corridors:
		_fill(c, "")
	for r in floor_data.rooms:
		_fill(r.rect, r.id)
		for cut in r.cuts:
			for t in _tiles(cut):
				floor_tiles.erase(t)
				room_of.erase(t)
	for c in floor_data.corridors:      # doorways cut into a room's edge stay open
		for t in _tiles(c):
			floor_tiles[t] = true
	walkable = floor_tiles.duplicate()
	for r in floor_data.rooms:
		for key in ["roads", "puddles", "sand"]:
			var into: Dictionary = {"roads": road_tiles, "puddles": puddle_tiles, "sand": sand_tiles}[key]
			for rect in r.get(key, []):
				for t in _tiles(rect):
					into[t] = true
		if r.has("slide"):
			slides[r.slide.from] = r.slide.to
		if r.get("dim", false):
			_add_dim(r.rect)
		for o in r.obstacles:
			for t in _tiles(o[1]):
				walkable.erase(t)
			_add_obstacle_body(o[0], o[1])
	_add_wall_bodies()
	for s in floor_data.stairs:
		_add_stairs(s)
	for d in floor_data.get("doors", []):
		var door := FrontDoor.new()
		door.setup(d, not d.has("needs") or cleared.has(d.needs))
		add_child(door)
		doors.append(door)
	for t in floor_data.get("dummies", []):
		var dummy := TrainingDummy.new()
		dummy.position = tile_center(t)
		add_child(dummy)
	for n in floor_data.get("npcs", []):
		var npc: Node2D
		if n[0] == "bidello":           # ["bidello", start tile, patrol from tile x, to tile x]
			var b := Bidello.new()
			b.min_x = tile_center(Vector2i(n[2], n[1].y)).x
			b.max_x = tile_center(Vector2i(n[3], n[1].y)).x
			npc = b
		elif n[0] == "proud_mom":
			npc = ProudMom.new()
		else:
			npc = HeadsetChick.new()
		npc.position = tile_center(n[1])
		add_child(npc)
		npcs.append(npc)
	for r in floor_data.rooms:
		if r.has("loot") and not looted.has(r.id):
			var pile := DocumentPile.new()
			pile.room_id = r.id
			pile.toys = floor_data.get("loot", "") == "toys"
			pile.position = tile_center(r.loot)
			piles[r.id] = pile
			add_child(pile)
	for r in floor_data.rooms:
		if r.has("mobs") and not cleared.has(r.id):
			mobs_by_room[r.id] = []
			for i in r.mobs.size():
				_spawn_mob(r, i)
	queue_redraw()

func _spawn_mob(r: Dictionary, i: int) -> Mob:
	var mob := make_mob(r.mobs[i][0])
	mob.room_id = r.id
	mob.spawn_index = i
	mob.position = tile_center(r.mobs[i][1])
	mob.tree_exiting.connect(func(): mobs_by_room[r.id].erase(mob))
	mobs_by_room[r.id].append(mob)
	add_child(mob)
	return mob

## Online repair: the mob the host still has and this game lost. null if it is not one of the room's own.
func restore_mob(room_id: String, i: int) -> Mob:
	for r in data.rooms:
		if r.id == room_id and i >= 0 and i < r.get("mobs", []).size():
			if not mobs_by_room.has(room_id):
				mobs_by_room[room_id] = []
			return _spawn_mob(r, i)
	return null

## A mob born in the middle of a fight (the Plastilina's second half) joins the room's mobs: the room is
## cleared only when it is beaten too. Not from the room's "mobs" list (spawn_index -1).
func adopt_mob(mob: Mob, room_id: String) -> void:
	mob.room_id = room_id
	if not mobs_by_room.has(room_id):
		mobs_by_room[room_id] = []
	mob.tree_exiting.connect(func(): mobs_by_room[room_id].erase(mob))
	mobs_by_room[room_id].append(mob)
	add_child(mob)
	mob_adopted.emit(mob)

## After a loot pile bursts: the room's dead mobs come back (living ones stay). Returns the new mobs.
## The doors don't lock for them (fight or flee).
func respawn_dead_mobs(room_id: String) -> Array:
	var r := {}
	for room in data.rooms:
		if room.id == room_id:
			r = room
	if not r.has("mobs"):
		return []
	if not mobs_by_room.has(room_id):
		mobs_by_room[room_id] = []
	var alive := living_mobs(room_id).map(func(m): return m.spawn_index)
	var out := []
	for i in r.mobs.size():
		if not i in alive:
			out.append(_spawn_mob(r, i))
	no_lock[room_id] = true
	return out

func living_mobs(room_id: String) -> Array:
	return mobs_by_room.get(room_id, []).filter(func(m): return is_instance_valid(m) and m.health > 0)

## Corridor tiles touching the room's floor: where you walk in and out.
func doorway_tiles(room_id: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for t in floor_tiles:
		if room_of.has(t):
			continue
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if room_of.get(t + d, "") == room_id:
				out.append(t)
				break
	return out

func is_locked(room_id: String) -> bool:
	return barriers.has(room_id)

func lock_room(room_id: String) -> void:
	if is_locked(room_id):
		return
	var b := DoorBarrier.new()
	b.setup(doorway_tiles(room_id))
	barriers[room_id] = b
	add_child(b)

func unlock_room(room_id: String) -> void:
	if is_locked(room_id):
		barriers[room_id].queue_free()
		barriers.erase(room_id)

## Opens every door whose room (`needs`) is now cleared.
func open_doors(cleared: Dictionary) -> void:
	for door in doors:
		if cleared.has(door.needs):
			door.open()

func _fill(rect: Rect2i, room_id: String) -> void:
	for t in _tiles(rect):
		floor_tiles[t] = true
		if room_id != "":
			room_of[t] = room_id

func _tiles(rect: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			out.append(Vector2i(x, y))
	return out

static func px(rect: Rect2i) -> Rect2:
	return Rect2(Vector2(rect.position) * T, Vector2(rect.size) * T)

static func tile_center(t: Vector2i) -> Vector2:
	return (Vector2(t) + Vector2(0.5, 0.5)) * T

static func tile_at(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / T), floori(p.y / T))

func room_at(p: Vector2) -> String:
	return room_of.get(tile_at(p), "")

func bounds_px() -> Rect2:
	return Rect2(Vector2(-MARGIN, -MARGIN) * T, Vector2(size + Vector2i(MARGIN, MARGIN) * 2) * T)

# ---------- collision ----------

func _add_body(rect: Rect2, circle := false) -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	if circle:
		var c := CircleShape2D.new()
		c.radius = rect.size.x * 0.45
		shape.shape = c
	else:
		var b := RectangleShape2D.new()
		b.size = rect.size
		shape.shape = b
	shape.position = rect.get_center()
	body.add_child(shape)
	add_child(body)
	return body

func is_road(tile: Vector2i) -> bool:
	return road_tiles.has(tile)

## What the floor is made of on that tile: "sand", or its room's "ground" ("grass", "asphalt", "paving"), or "".
func ground_at(tile: Vector2i) -> String:
	if sand_tiles.has(tile):
		return "sand"
	var room_id: String = room_of.get(tile, "")
	for r in data.rooms:
		if r.id == room_id:
			return r.get("ground", "")
	return ""

## Grey wash over a dim room (the nap room): above the floor and everything standing on it.
func _add_dim(rect: Rect2i) -> void:
	var shade := ColorRect.new()
	shade.color = KinderProps.DIM
	shade.position = px(rect).position
	shade.size = px(rect).size
	shade.z_index = 6
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

func _add_obstacle_body(kind: String, rect: Rect2i) -> void:
	var body := _add_body(px(rect), kind == "column" or kind == "pedestal" or kind == "lamp" or kind in KinderProps.ROUND)
	if kind in LOW or kind in KinderProps.LOW:
		body.collision_layer = Fighter.LAYER_LOW      # a roll goes under it; everything else bumps into it
	elif is_tall(kind):
		body.collision_layer = Fighter.LAYER_WALLS | Fighter.LAYER_TALL
	obstacle_bodies[rect] = body

## Obstacles of a room the Revisionist can erase, not erased yet: [{"kind", "rect"}].
func erasable_obstacles(room_id: String) -> Array:
	var out := []
	for r in data.rooms:
		if r.id == room_id:
			for o in r.obstacles:
				if o[0] in ERASABLE and not erased.has(o[1]):
					out.append({"kind": o[0], "rect": o[1]})
	return out

## Rubs an obstacle off the page: no collision, walkable, drawn as a grey smudge.
## Comes back when the floor is rebuilt (room reset after the fighter dies, floor change).
func erase_obstacle(rect: Rect2i) -> void:
	if erased.has(rect) or not obstacle_bodies.has(rect):
		return
	erased[rect] = true
	obstacle_bodies[rect].queue_free()
	obstacle_bodies.erase(rect)
	for t in _tiles(rect):
		walkable[t] = true
	queue_redraw()

## Every non-floor tile touching a floor tile is wall; merged into horizontal runs.
func _add_wall_bodies() -> void:
	for y in range(-1, size.y + 1):
		var run_start := -999
		for x in range(-1, size.x + 2):
			var t := Vector2i(x, y)
			var is_wall := x <= size.x and not floor_tiles.has(t) and _touches_floor(t)
			if is_wall and run_start == -999:
				run_start = x
			elif not is_wall and run_start != -999:
				_add_body(px(Rect2i(run_start, y, x - run_start, 1))).collision_layer = Fighter.LAYER_WALLS | Fighter.LAYER_TALL
				run_start = -999

func _touches_floor(t: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if floor_tiles.has(t + Vector2i(dx, dy)):
				return true
	return false

func _add_stairs(s: Dictionary) -> void:
	var area := Area2D.new()
	var shape := CollisionShape2D.new()
	var b := RectangleShape2D.new()
	var r := px(s.rect)
	b.size = r.size - Vector2(T, T) * 0.5      # trigger a little inside the steps
	shape.shape = b
	shape.position = r.get_center()
	area.add_child(shape)
	area.body_entered.connect(func(body): if body is Fighter: stairs_entered.emit(s))
	add_child(area)

# ---------- drawing (ballpoint style) ----------

## Deterministic wobble so lines look hand drawn but do not flicker.
func _wob(p: Vector2, amount := 1.6) -> Vector2:
	var h := sin(p.x * 12.9898 + p.y * 78.233) * 43758.5453
	var h2 := sin(p.x * 39.346 + p.y * 11.135) * 24634.6345
	return p + Vector2(h - floorf(h) - 0.5, h2 - floorf(h2) - 0.5) * 2.0 * amount

func _ink_line(a: Vector2, b: Vector2, col := INK, w := 2.0) -> void:
	var n := maxi(int(a.distance_to(b) / 14.0), 1)
	var pts := PackedVector2Array()
	for i in n + 1:
		pts.append(_wob(a.lerp(b, float(i) / n)))
	pen.draw_polyline(pts, col, w, true)

func _ink_rect(r: Rect2, col := INK, w := 2.0) -> void:
	_ink_line(r.position, Vector2(r.end.x, r.position.y), col, w)
	_ink_line(Vector2(r.end.x, r.position.y), r.end, col, w)
	_ink_line(r.end, Vector2(r.position.x, r.end.y), col, w)
	_ink_line(Vector2(r.position.x, r.end.y), r.position, col, w)

func _ink_circle(c: Vector2, rad: float, col := INK, w := 2.0) -> void:
	var pts := PackedVector2Array()
	for i in 21:
		var a := TAU * i / 20.0
		pts.append(_wob(c + Vector2(cos(a), sin(a)) * rad, 1.0))
	pen.draw_polyline(pts, col, w, true)

func _hatch(r: Rect2, step := 9.0, col := INK_SOFT) -> void:
	var d := -r.size.y
	while d < r.size.x:
		var a := Vector2(r.position.x + d, r.end.y)
		var b := Vector2(r.position.x + d + r.size.y, r.position.y)
		var seg := _clip_diag(a, b, r)
		if seg.size() == 2:
			pen.draw_line(seg[0], seg[1], col, 1.0, true)
		d += step

func _clip_diag(a: Vector2, b: Vector2, r: Rect2) -> PackedVector2Array:
	# a->b goes up-right at 45 degrees; clip to r.
	var t0 := maxf(0.0, (r.position.x - a.x) / (b.x - a.x))
	var t1 := minf(1.0, (r.end.x - a.x) / (b.x - a.x))
	if t0 >= t1:
		return PackedVector2Array()
	return PackedVector2Array([a.lerp(b, t0), a.lerp(b, t1)])

func _draw() -> void:
	pen = PenMesh.new(self)
	var b := bounds_px().grow(PAPER_OVERHANG * T)   # paper goes on past the camera limits (e.g. under the card hand)
	pen.draw_rect(b, PAPER)
	var y := b.position.y + 20.0
	while y < b.end.y:
		pen.draw_line(Vector2(b.position.x, y), Vector2(b.end.x, y), LINE, 1.0)
		y += 32.0
	_draw_void_hatching()
	for r in data.rooms:
		KinderProps.draw_ground(self, r)
	if data.has("street"):
		_draw_street(px(data.street))
	for s in data.get("steps", []):
		_draw_steps(px(s))
	_draw_walls()
	for w in data.get("windows", []):
		_draw_window(w)
	for g in data.get("gates", []):
		_draw_gate(g)
	if data.has("sign"):
		var at := Vector2(data.sign[1]) * T
		pen.draw_string(_font, at + Vector2(-200, -10), data.sign[0], HORIZONTAL_ALIGNMENT_CENTER, 400, 30, INK)
		_ink_line(at + Vector2(-110, -2), at + Vector2(110, -2), INK, 2.0)
	for s in data.stairs:
		if s.dir == "up" or s.dir == "down":   # "out" / "in" = the front door's threshold: nothing to draw
			_draw_stairs(s)
	for r in data.rooms:
		for o in r.obstacles:
			if erased.has(o[1]):
				_draw_smudge(px(o[1]))
			else:
				if is_tall(o[0]):
					_tall_shadow(o[0], px(o[1]))
				if o[0] in KinderProps.KINDS:
					KinderProps.draw(self, o[0], px(o[1]))
				else:
					_draw_obstacle(o[0], px(o[1]))
				if is_tall(o[0]):
					_tall_outline(o[0], px(o[1]))
		var label_tile: Vector2i = r.rect.position + Vector2i(1, 1)
		for cut in r.cuts:
			if cut.has_point(label_tile):
				label_tile = Vector2i(r.rect.position.x + 1, cut.end.y + 1) if cut.size.x >= cut.size.y else Vector2i(cut.end.x + 1, r.rect.position.y + 1)
		pen.draw_string(_font, Vector2(label_tile) * T + Vector2(-6, 6), r.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK_SOFT)
	for d in data.get("decor", []):
		KinderProps.draw_decor(self, d[0], d[1])
	pen.flush()
	pen = null

func _draw_void_hatching() -> void:
	for y in range(-HATCH_DEPTH, size.y + HATCH_DEPTH):
		for x in range(-HATCH_DEPTH, size.x + HATCH_DEPTH):
			var t := Vector2i(x, y)
			if floor_tiles.has(t) or not _touches_floor(t):
				continue
			if data.get("outdoor", false):
				KinderProps.draw_hedge(self, Rect2(Vector2(t) * T, Vector2(T, T)))
			else:
				_hatch(Rect2(Vector2(t) * T, Vector2(T, T)), 10.0)

func _draw_walls() -> void:
	# Ink edge wherever a floor tile meets a non-floor tile; a second faint line for a pen-sketch feel.
	var ink: Color = KinderProps.HEDGE_INK if data.get("outdoor", false) else INK
	for t in floor_tiles:
		var p := Vector2(t) * T
		var edges := [
			[Vector2i(0, -1), p, p + Vector2(T, 0)],
			[Vector2i(0, 1), p + Vector2(0, T), p + Vector2(T, T)],
			[Vector2i(-1, 0), p, p + Vector2(0, T)],
			[Vector2i(1, 0), p + Vector2(T, 0), p + Vector2(T, T)],
		]
		for e in edges:
			if not floor_tiles.has(t + e[0]):
				var out: Vector2 = Vector2(e[0]) * 4.0
				_ink_line(e[1], e[2], ink, 3.0)
				_ink_line(e[1] + out, e[2] + out, Color(ink, 0.35), 1.5)

## A window set in a wall line: pale glass with a cross frame and a sill on the room side.
func _draw_window(w: Rect2i) -> void:
	var vertical := w.size.x == 0
	var a := Vector2(w.position) * T
	var b := Vector2(w.end) * T
	var r := Rect2(a - Vector2(7, 0), Vector2(14, b.y - a.y)) if vertical else Rect2(a - Vector2(0, 7), Vector2(b.x - a.x, 14))
	pen.draw_rect(r, Color(0.86, 0.93, 0.98))
	_ink_rect(r, INK, 2.5)
	var mid := r.get_center()
	if vertical:
		_ink_line(Vector2(mid.x, r.position.y), Vector2(mid.x, r.end.y), INK, 1.5)
		for k in range(1, w.size.y):
			_ink_line(Vector2(r.position.x, a.y + k * T), Vector2(r.end.x, a.y + k * T), INK, 1.5)
		var room_left := floor_tiles.has(w.position - Vector2i(1, 0))
		var sill_x := r.position.x - 4.0 if room_left else r.end.x + 4.0
		_ink_line(Vector2(sill_x, r.position.y - 4), Vector2(sill_x, r.end.y + 4), INK, 2.0)
	else:
		_ink_line(Vector2(r.position.x, mid.y), Vector2(r.end.x, mid.y), INK, 1.5)
		for k in range(1, w.size.x):
			_ink_line(Vector2(a.x + k * T, r.position.y), Vector2(a.x + k * T, r.end.y), INK, 1.5)
		_ink_line(Vector2(r.position.x - 4, r.end.y + 4), Vector2(r.end.x + 4, r.end.y + 4), INK, 2.0)
	# light streaks on the glass
	_ink_line(r.position + Vector2(3, 10), r.position + Vector2(10, 3), Color(1, 1, 1, 0.9), 2.0)

## Wide stone steps going down the page: one tread line every third of a tile, a rail on each side.
func _draw_steps(r: Rect2) -> void:
	pen.draw_rect(r, STONE)
	var yy := r.position.y
	while yy <= r.end.y + 0.5:
		_ink_line(Vector2(r.position.x, yy), Vector2(r.end.x, yy), INK if yy == r.position.y else INK_SOFT, 1.5)
		yy += T / 3.0
	for x in [r.position.x + 6.0, r.end.x - 6.0]:
		_ink_line(Vector2(x, r.position.y), Vector2(x, r.end.y), INK, 2.0)

## An iron gate set in a vertical wall line: two posts, two rails, bars between them.
func _draw_gate(g: Rect2i) -> void:
	var a := Vector2(g.position) * T
	var b := Vector2(g.end) * T
	pen.draw_rect(Rect2(a - Vector2(8, 0), Vector2(16, b.y - a.y)), PAPER)
	for x in [a.x - 5.0, a.x + 5.0]:
		_ink_line(Vector2(x, a.y), Vector2(x, b.y), INK, 2.0)
	var yy := a.y + 8.0
	while yy < b.y - 4.0:
		pen.draw_line(Vector2(a.x - 9, yy), Vector2(a.x + 9, yy), INK, 1.6, true)
		pen.draw_circle(Vector2(a.x + 9, yy), 1.8, INK)                       # spear tips, toward the street
		yy += 10.0
	for p in [a, b]:
		pen.draw_rect(Rect2(p - Vector2(8, 8), Vector2(16, 16)), STONE)
		_ink_rect(Rect2(p - Vector2(8, 8), Vector2(16, 16)), INK, 2.2)

## The road outside: two kerb lines and a dashed middle line, running down the page.
func _draw_street(r: Rect2) -> void:
	pen.draw_rect(r, Color(0.55, 0.55, 0.6, 0.12))
	_ink_line(r.position, Vector2(r.position.x, r.end.y), INK, 2.0)
	_ink_line(Vector2(r.end.x, r.position.y), r.end, INK, 2.0)
	var yy := r.position.y + 10.0
	var mid := r.get_center().x
	while yy < r.end.y - 30.0:
		pen.draw_line(Vector2(mid, yy), Vector2(mid, yy + 30.0), INK_SOFT, 3.0)
		yy += 60.0

func _draw_stairs(s: Dictionary) -> void:
	var r := px(s.rect)
	_ink_rect(r)
	var vertical: bool = r.size.y > r.size.x
	var steps := 6
	for i in range(1, steps):
		if vertical:
			var x := r.position.x + r.size.x * i / steps
			_ink_line(Vector2(x, r.position.y), Vector2(x, r.end.y), INK, 1.5)
		else:
			var yy := r.position.y + r.size.y * i / steps
			_ink_line(Vector2(r.position.x, yy), Vector2(r.end.x, yy), INK, 1.5)
	var label := "UP" if s.dir == "up" else "DOWN"
	pen.draw_string(_font, r.get_center() + Vector2(-22, 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)

## Grey eraser smudge where the Revisionist rubbed an obstacle away.
func _draw_smudge(r: Rect2) -> void:
	var y := r.position.y + 8.0
	var i := 0
	while y < r.end.y - 4.0:
		var dx := 4.0 if i % 2 == 0 else -4.0
		pen.draw_line(Vector2(r.position.x + 6 + dx, y), Vector2(r.end.x - 6 + dx, y + 3), SMUDGE, 7.0)
		y += 11.0
		i += 1

## Colored-pencil washes under the ink (props only; the paper stays mostly blank).
const WOOD := Color(0.80, 0.60, 0.38, 0.42)
const WOOD_DARK := Color(0.52, 0.34, 0.19, 0.55)
const METAL := Color(0.55, 0.62, 0.72, 0.38)
const STONE := Color(0.62, 0.62, 0.66, 0.28)
const SHADOW := Color(0.13, 0.23, 0.55, 0.10)
const BOOKS := [Color(0.72, 0.25, 0.22, 0.75), Color(0.25, 0.48, 0.36, 0.75), Color(0.85, 0.66, 0.25, 0.75),
	Color(0.24, 0.36, 0.62, 0.75), Color(0.48, 0.30, 0.50, 0.75), Color(0.56, 0.40, 0.26, 0.75)]

## 0..1, the same every frame for the same prop and index (so books don't flicker).
func _rand(r: Rect2, i: int) -> float:
	var h := sin(r.position.x * 3.17 + r.position.y * 7.31 + i * 12.77) * 43758.5453
	return h - floorf(h)

## Soft shadow down-right, so props sit on the page.
## Tall things cast a long dark shadow (down-right) and get a thick dark outline: they stop shots.
func _tall_shadow(kind: String, r: Rect2) -> void:
	var inner := r.grow(-4)
	if _is_round(kind):
		for k in 3:
			pen.draw_circle(inner.get_center() + Vector2(6 + k * 4, 8 + k * 5), inner.size.x * 0.45, TALL_SHADOW)
	else:
		for k in 3:
			pen.draw_rect(Rect2(inner.position + Vector2(6 + k * 4, 8 + k * 5), inner.size), TALL_SHADOW)

func _tall_outline(kind: String, r: Rect2) -> void:
	var inner := r.grow(-4)
	if _is_round(kind):
		pen.draw_arc(inner.get_center(), inner.size.x * 0.45, 0, TAU, 32, TALL_INK, 4.0)
	else:
		pen.draw_rect(inner, TALL_INK, false, 4.0)

func _is_round(kind: String) -> bool:
	return kind == "column" or kind == "pedestal" or kind == "lamp" or kind in KinderProps.ROUND

func _prop_shadow(r: Rect2) -> void:
	pen.draw_rect(Rect2(r.position + Vector2(5, 6), r.size), SHADOW)

func _draw_chair(c: Vector2, back_dir: Vector2) -> void:
	# top-down chair: seat square, back rail on the far side, 2 visible leg ticks
	var seat := Rect2(c - Vector2(9, 9), Vector2(18, 18))
	pen.draw_rect(seat, WOOD)
	_ink_rect(seat, INK, 1.6)
	var side := back_dir.orthogonal()
	var b := c + back_dir * 12.0
	pen.draw_line(b - side * 10.0, b + side * 10.0, WOOD_DARK, 5.0)
	_ink_line(b - side * 10.0, b + side * 10.0, INK, 2.0)

func _draw_obstacle(kind: String, r: Rect2) -> void:
	var inner := r.grow(-4)
	match kind:
		"desk":
			# wooden desk seen from above: top, darker front edge, papers and an ink pot, a chair behind it
			_prop_shadow(inner)
			pen.draw_rect(inner, WOOD)
			pen.draw_rect(Rect2(inner.position.x, inner.end.y - 7, inner.size.x, 7), WOOD_DARK)
			_ink_rect(inner)
			_ink_line(Vector2(inner.position.x, inner.end.y - 7), Vector2(inner.end.x, inner.end.y - 7), INK, 1.2)
			var paper := Rect2(inner.position + Vector2(inner.size.x * 0.18, 6), Vector2(18, 14))
			pen.draw_set_transform(paper.get_center(), -0.15)
			pen.draw_rect(Rect2(-paper.size * 0.5, paper.size), Color(1, 1, 1, 0.95))
			pen.draw_rect(Rect2(-paper.size * 0.5, paper.size), INK, false, 1.0)
			for k in 3:
				pen.draw_line(Vector2(-6, -3 + k * 3), Vector2(6, -3 + k * 3), INK_SOFT, 1.0)
			pen.draw_set_transform(Vector2.ZERO)
			var pot := Vector2(inner.end.x - 12, inner.position.y + 12)
			pen.draw_circle(pot, 4.5, INK)
			_ink_line(pot + Vector2(2, -2), pot + Vector2(10, -12), INK, 1.5)    # quill
			_draw_chair(Vector2(inner.get_center().x, inner.position.y - 12), Vector2.UP)
		"table":
			# big wooden table (judge's bench, map table): panelled front, papers spread, chairs behind
			_prop_shadow(inner)
			pen.draw_rect(inner, WOOD)
			var front := Rect2(inner.position.x, inner.end.y - 12, inner.size.x, 12)
			pen.draw_rect(front, WOOD_DARK)
			_ink_rect(inner, INK, 2.5)
			_ink_line(front.position, Vector2(front.end.x, front.position.y), INK, 1.5)
			var x := front.position.x + 22.0
			while x < front.end.x - 10:
				_ink_rect(Rect2(x - 12, front.position.y + 3, 18, 6), INK_SOFT, 1.0)
				x += 30.0
			var n := int(inner.size.x / 60.0)
			for k in n:
				var pc := Vector2(inner.position.x + (k + 0.5) * inner.size.x / n, inner.position.y + 14 + _rand(r, k) * 6)
				pen.draw_set_transform(pc, (_rand(r, k + 9) - 0.5) * 0.6)
				pen.draw_rect(Rect2(-8, -6, 16, 12), Color(1, 1, 1, 0.9))
				pen.draw_rect(Rect2(-8, -6, 16, 12), INK_SOFT, false, 1.0)
				pen.draw_set_transform(Vector2.ZERO)
			var chairs := maxi(1, int(inner.size.x / 96.0))
			for k in chairs:
				_draw_chair(Vector2(inner.position.x + (k + 0.5) * inner.size.x / chairs, inner.position.y - 12), Vector2.UP)
		"bench":
			# a pew: seat plank with a backrest along the top, scrolled ends, seat lines between places
			var seat := inner.grow_individual(0, -12, 0, -4)
			_prop_shadow(seat)
			pen.draw_rect(seat, WOOD)
			var back := Rect2(inner.position.x, inner.position.y + 4, inner.size.x, 8)
			pen.draw_rect(back, WOOD_DARK)
			_ink_rect(seat)
			_ink_rect(back, INK, 2.0)
			for end_x in [inner.position.x, inner.end.x]:
				_ink_circle(Vector2(end_x, back.get_center().y), 5.0, INK, 1.8)
			var place := inner.position.x + 48.0
			while place < inner.end.x - 20:
				_ink_line(Vector2(place, seat.position.y + 4), Vector2(place, seat.end.y - 4), INK_SOFT, 1.0)
				place += 48.0
		"shelf":
			# bookcase: wooden frame, shelf boards, rows of coloured book spines (some leaning, some gaps)
			_prop_shadow(inner)
			pen.draw_rect(inner, WOOD_DARK)
			var shelf_h := 22.0
			var row := 0
			var yy := inner.position.y + 4
			while yy + shelf_h <= inner.end.y - 2:
				var bx := inner.position.x + 4
				var k := 0
				while bx < inner.end.x - 5:
					var w := 4.0 + floorf(_rand(r, row * 31 + k) * 4.0)
					if bx + w > inner.end.x - 4:
						break
					if _rand(r, row * 17 + k + 5) < 0.12:
						bx += w + 2           # a gap on the shelf
					else:
						var bh := shelf_h - 4 - floorf(_rand(r, row * 7 + k) * 6.0)
						var col: Color = BOOKS[int(_rand(r, row * 13 + k * 3) * BOOKS.size()) % BOOKS.size()]
						var book := Rect2(bx, yy + shelf_h - bh - 1, w, bh)
						pen.draw_rect(book, Color(0.99, 0.97, 0.92))
						pen.draw_rect(book, col)
						pen.draw_line(Vector2(bx, book.position.y + 3), Vector2(bx + w, book.position.y + 3), Color(1, 1, 1, 0.5), 1.0)
						bx += w + 0.6
					k += 1
				_ink_line(Vector2(inner.position.x, yy + shelf_h), Vector2(inner.end.x, yy + shelf_h), INK, 1.5)
				yy += shelf_h + 2
				row += 1
			_ink_rect(inner, INK, 2.5)
		"cabinet":
			# filing cabinet: grey metal, a drawer per tile with a handle and a label slot
			_prop_shadow(inner)
			pen.draw_rect(inner, METAL)
			_ink_rect(inner, INK, 2.2)
			var drawers := maxi(1, int(round(inner.size.y / 24.0)))
			var dh := inner.size.y / drawers
			for k in drawers:
				var dr := Rect2(inner.position.x + 4, inner.position.y + k * dh + 3, inner.size.x - 8, dh - 6)
				_ink_rect(dr, INK_SOFT, 1.2)
				var c := dr.get_center()
				pen.draw_rect(Rect2(c + Vector2(-6, -dh * 0.22), Vector2(12, 5)), Color(1, 1, 1, 0.85))
				_ink_line(c + Vector2(-7, 3), c + Vector2(7, 3), INK, 2.5)
		"column":
			pen.draw_circle(r.get_center() + Vector2(4, 5), T * 0.42, SHADOW)
			pen.draw_circle(r.get_center(), T * 0.42, STONE)
			_ink_circle(r.get_center(), T * 0.42, INK, 2.5)
			_ink_circle(r.get_center(), T * 0.28, INK_SOFT, 1.5)
			for k in 8:                                   # fluting
				var a := TAU * k / 8.0
				pen.draw_line(r.get_center() + Vector2(cos(a), sin(a)) * T * 0.3, r.get_center() + Vector2(cos(a), sin(a)) * T * 0.4, INK_SOFT, 1.0)
		"lamp":
			# street lamp from above: a soft pool of light, the post's base, the lantern's cross
			var lc := r.get_center()
			pen.draw_circle(lc, T * 0.95, Color(0.98, 0.86, 0.35, 0.16))
			pen.draw_circle(lc, T * 0.6, Color(0.98, 0.86, 0.35, 0.2))
			pen.draw_circle(lc + Vector2(4, 5), T * 0.3, SHADOW)
			pen.draw_circle(lc, T * 0.3, METAL)
			_ink_circle(lc, T * 0.3, INK, 2.5)
			_ink_circle(lc, T * 0.12, INK, 1.5)
			for k in 4:
				var la := TAU * k / 4.0 + PI * 0.25
				pen.draw_line(lc + Vector2(cos(la), sin(la)) * T * 0.14, lc + Vector2(cos(la), sin(la)) * T * 0.28, INK, 1.5, true)
		"pedestal":
			_prop_shadow(r.grow(-6))
			pen.draw_rect(r.grow(-6), STONE)
			_ink_rect(r.grow(-6))
			_ink_rect(r.grow(-11), INK_SOFT, 1.2)
			_ink_circle(r.get_center(), T * 0.22, INK, 2.0)
		"tomb":
			var top := Rect2(inner.position, Vector2(inner.size.x, inner.size.x))
			pen.draw_arc(top.get_center() + Vector2(0, 2), inner.size.x * 0.5, PI, TAU, 10, INK, 2.0, true)
			_ink_line(Vector2(inner.position.x, top.get_center().y + 2), Vector2(inner.position.x, inner.end.y), INK)
			_ink_line(Vector2(inner.end.x, top.get_center().y + 2), inner.end, INK)
			_ink_line(Vector2(inner.position.x, inner.end.y), inner.end, INK)
			_ink_line(inner.get_center() + Vector2(-6, -4), inner.get_center() + Vector2(6, -4), INK_SOFT, 1.5)
		"pit":
			# Scribbled hole: a few overlapping loops, darker toward the middle.
			var c := r.get_center()
			for i in 4:
				var k := 1.0 - i * 0.2
				var pts := PackedVector2Array()
				for j in 25:
					var a := TAU * j / 24.0
					pts.append(_wob(c + Vector2(cos(a) * r.size.x * 0.48 * k, sin(a) * r.size.y * 0.46 * k), 2.5))
				pen.draw_polyline(pts, INK, 1.5 + i * 0.5, true)
			_hatch(Rect2(c - r.size * 0.2, r.size * 0.4), 4.0, INK)
		_:
			_ink_rect(inner)
