extends SceneTree
## Online sync probe (not part of the test suite). Lockstep needs the game to give the same result for the
## same inputs on any computer, whatever its frame rate. Record a fight once, replay the exact same inputs
## at another frame rate, and compare the state every 10 ticks:
##   $G --headless --path . --fixed-fps 60 -s res://tests/sync_probe.gd -- --record=build/probe_rec.txt
##   $G --headless --path . --fixed-fps 23 -s res://tests/sync_probe.gd -- --replay=build/probe_rec.txt
## The replay prints the first tick where the two games differ (and what differs), or "same".
## Capped: ROOM_TICKS per room, every Law and History room once.

const ROOM_TICKS := 900
const ROOMS := [[1, "law_courtroom"], [1, "law_library"], [1, "law_archive"], [1, "law_moot"],
	[2, "hist_museum"], [2, "hist_maps"], [2, "hist_crypt"], [2, "hist_gallery"]]

var net: Node:
	get: return root.get_node("Net")
var _main: Node
var _d: Dungeon
var _f: Fighter
var _rec := ""
var _rep := ""
var _log: Array = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--record="):
			_rec = arg.trim_prefix("--record=")
		elif arg.begins_with("--replay="):
			_rep = arg.trim_prefix("--replay=")
	var feed = null
	var want: Array = []
	if _rep != "":
		var lines := FileAccess.get_file_as_string(_rep).split("\n", false)
		feed = str_to_var(lines[0])
		want = lines.slice(1)
	net.link_factory = func(): return load("res://tests/fake_link.gd").new()
	net.start_with_link(load("res://tests/fake_link.gd").new(), true, "fighter", 77)
	net.test_log = {}
	net.test_feed = feed
	_main = load("res://scenes/level_1.tscn").instantiate()
	root.add_child(_main)
	current_scene = _main
	await physics_frame
	await physics_frame
	_d = _main.get_node("Dungeon")
	_f = _main.fighter
	var rooms := _room_list()
	for k in rooms.size():
		var start: int = net.tick
		_enter(rooms[k])
		while net.tick < start + ROOM_TICKS:
			if feed == null:
				_bot()
			await physics_frame
			if net.tick % 10 == 0 and (_log.is_empty() or not _log[-1].begins_with("%d|" % net.tick)):
				_log.append(_line())
	Input.action_release("fighter_attack_1")
	_finish(want)

## Room centres, from the level data (same order every run).
func _room_list() -> Array:
	var out := []
	for pair in ROOMS:
		for r in _d.floors[pair[0]].rooms:
			if r.id == pair[1]:
				out.append([pair[0], Vector2(r.rect.get_center()) * LevelData.TILE])
	return out

## Teleport into a room: same tick on both runs (it's not an input, it happens at fixed ticks).
func _enter(room: Array) -> void:
	if _d.floor_index != room[0]:
		_d.go_to_floor(room[0], _d.arrival_tile(room[0]))
	_f.global_position = room[1]
	_f.velocity = Vector2.ZERO

## Simple fighter: smash this room's loot pile first, then walk to the nearest mob; snip when close.
## Only while recording.
func _bot() -> void:
	for a in ["fighter_left", "fighter_right", "fighter_up", "fighter_down"]:
		Input.action_release(a)
	var best: Node2D = null
	for p in get_nodes_in_group("loot_piles"):
		if p.state != DocumentPile.State.DONE and p.global_position.distance_to(_f.global_position) < 500.0:
			best = p
	for e in get_nodes_in_group("enemies") if best == null else []:
		if "health" in e and e.health > 0 and (best == null or
				e.global_position.distance_to(_f.global_position) < best.global_position.distance_to(_f.global_position)):
			best = e
	if best == null:
		return
	var to := best.global_position - _f.global_position
	if to.length() > 70.0:
		var dir := to.normalized()
		if dir.x < -0.2: Input.action_press("fighter_left", -dir.x)
		if dir.x > 0.2: Input.action_press("fighter_right", dir.x)
		if dir.y < -0.2: Input.action_press("fighter_up", -dir.y)
		if dir.y > 0.2: Input.action_press("fighter_down", dir.y)
	if net.tick % 12 == 0 and to.length() < 120.0:
		Input.action_press("fighter_attack_1")
	elif net.tick % 12 == 6:
		Input.action_release("fighter_attack_1")

## What both games must agree on, readable.
func _line() -> String:
	var mobs := []
	for e in get_nodes_in_group("enemies"):
		if "health" in e:
			mobs.append("%s(%.1f,%.1f)hp%d" % [e.name, e.global_position.x, e.global_position.y, e.health])
	for p in get_nodes_in_group("loot_piles"):
		mobs.append("pile%d:%d" % [p.state, p.hits])
	return "%d|fl%d|f(%.1f,%.1f)hp%d|mana%d|%s" % [net.tick, _d.floor_index, _f.global_position.x,
		_f.global_position.y, _f.health, root.get_node("Game").mana, " ".join(mobs)]

func _finish(want: Array) -> void:
	if _rec != "":
		var fa := FileAccess.open(_rec, FileAccess.WRITE)
		fa.store_line(var_to_str(net.test_log).replace("\n", ""))
		for l in _log:
			fa.store_line(l)
		fa.close()
		print("PROBE recorded %d ticks, %d checkpoints -> %s" % [net.tick, _log.size(), _rec])
	else:
		var n := mini(want.size(), _log.size())
		var same := true
		for i in n:
			if want[i] != _log[i]:
				print("PROBE DIFFERENT at checkpoint %d\n  recorded: %s\n  replayed: %s" % [i, want[i].left(600), _log[i].left(600)])
				same = false
				break
		if same:
			print("PROBE same: %d checkpoints match (%d recorded)" % [n, want.size()])
	quit()
