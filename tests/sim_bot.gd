extends SceneTree
## Balance sim (not part of the test suite): one full run of an act by a so-so bot pair, one result line per room.
##   $G --headless --path . --fixed-fps 60 -s res://tests/sim_bot.gd -- --act=1 --seed=7
## Each seed varies the bot's habits (attack rhythm, mana kept in reserve for the fighter, card pace).
## Capped: ROOM_CAP s per room, MAX_DEATHS per room.

const ROOM_CAP := 60 * 150
const MAX_DEATHS := 6

var act := 1
var seed_n := 1
var d: Dungeon
var f: Fighter
var _main: Node
var _frames_total := 0
var _astar: AStarGrid2D
var _astar_floor := -1
# habits of this run
var atk_every := 6
var reserve := 3
var card_every := 90
var dash_hp := 0.5
var human := false

func _initialize() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		_frames_total += 1

func _release_all() -> void:
	for a in ["fighter_left", "fighter_right", "fighter_up", "fighter_down", "fighter_attack_1", "fighter_dash"]:
		Input.action_release(a)

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--act="): act = int(arg.trim_prefix("--act="))
		elif arg.begins_with("--seed="): seed_n = int(arg.trim_prefix("--seed="))
		elif arg == "--human": human = true
	seed(seed_n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	atk_every = rng.randi_range(5, 10)
	reserve = rng.randi_range(0, 8)
	card_every = rng.randi_range(60, 150)
	dash_hp = rng.randf_range(0.3, 0.7)
	_main = load("res://scenes/level_%d.tscn" % act).instantiate()
	root.add_child(_main)
	await _frames(3)
	d = _main.get_node("Dungeon")
	f = d.fighter
	var total_deaths := 0
	var order: Array = []
	if act == 1:
		order = [1, 2, 0]        # Law, History, then the auditorium (needs both cleared)
	else:
		order = [0, 1]
	for fi in order:
		d.go_to_floor(fi, d.arrival_tile(fi))
		await _frames(3)
		for r in d.floors[fi].rooms:
			if not r.has("mobs"):
				continue
			total_deaths += await _play_room(r, fi)
	print("RUN|act=%d|seed=%d|time=%.0f|deaths=%d|habits=atk%d,res%d,card%d" % [act, seed_n, _frames_total / 60.0, total_deaths, atk_every, reserve, card_every])
	quit()

func _nav() -> AStarGrid2D:
	if _astar_floor != d.floor_index:
		_astar = AStarGrid2D.new()
		_astar.region = Rect2i(Vector2i(-1, -1), d.view.size + Vector2i(2, 2))
		_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_astar.update()
		for y in range(-1, d.view.size.y + 1):
			for x in range(-1, d.view.size.x + 1):
				_astar.set_point_solid(Vector2i(x, y), not d.view.walkable.has(Vector2i(x, y)))
		_astar_floor = d.floor_index
	return _astar

func _move(dir: Vector2) -> void:
	for a in ["fighter_left", "fighter_right", "fighter_up", "fighter_down"]:
		Input.action_release(a)
	if dir.x < -0.2: Input.action_press("fighter_left", -dir.x)
	if dir.x > 0.2: Input.action_press("fighter_right", dir.x)
	if dir.y < -0.2: Input.action_press("fighter_up", -dir.y)
	if dir.y > 0.2: Input.action_press("fighter_down", dir.y)

func _step_toward(goal: Vector2) -> void:
	var from := FloorView.tile_at(f.global_position)
	var to := FloorView.tile_at(goal)
	var path := _nav().get_id_path(from, to) if _nav().is_in_boundsv(from) and _nav().is_in_boundsv(to) else []
	var wp := goal
	if path.size() > 2:
		wp = FloorView.tile_center(path[1])
	_move((wp - f.global_position).normalized())

func _play_room(r: Dictionary, fi: int) -> int:
	var st := {"hits": 0, "dmg": 0, "played": 0, "refused": 0, "mana0": 0, "deaths": 0, "fight": 0, "swings": 0, "left": 0}
	var killers: Array = []
	var start := _frames_total
	var dmg_cb := func(amount): st.hits += 1; st.dmg += amount
	f.damaged.connect(dmg_cb)
	var snip_cb := func(_s, _h): st.swings += 1
	f.snipped.connect(snip_cb)
	var target_tile := Vector2i(-1, -1)
	var best := 1e9
	for t in d.view.walkable:
		if d.view.room_of.get(t, "") == r.id:
			var dist: float = Vector2(t).distance_to(Vector2(r.rect.get_center()))
			if dist < best:
				best = dist
				target_tile = t
	var mobs_total: int = r.mobs.size()
	var hp_start := 0
	for m in d.view.living_mobs(r.id):
		hp_start += m.health
	var was_dead := false
	var card_t := 0
	var game = root.get_node("Game")
	var in_fight := false
	while _frames_total - start < ROOM_CAP:
		if d.cleared.has(r.id):
			break
		if f.dead:
			if not was_dead:
				st.deaths += 1
				was_dead = true
				var near_name := "?"
				var nd := 1e9
				for m in d.view.living_mobs(r.id):
					var dd: float = m.global_position.distance_to(f.global_position)
					if dd < nd:
						nd = dd
						near_name = m.mob_id
				killers.append(near_name)
			_release_all()
			await _frames(1)
			if st.deaths > MAX_DEATHS:
				break
			continue
		if was_dead:                       # just respawned: the dungeon moved her, work out the room again
			was_dead = false
			card_t = 0
		var mobs: Array = d.view.living_mobs(r.id)
		var in_room: bool = d.room_at(f.global_position) == r.id
		if d.floor_index != fi:
			d.go_to_floor(fi, d.arrival_tile(fi))
		if not in_room or mobs.is_empty():
			_step_toward(FloorView.tile_center(target_tile))
			Input.action_release("fighter_attack_1")
			Input.action_release("fighter_dash")
		else:
			in_fight = true
			st.fight += 1
			if game.mana == 0:
				st.mana0 += 1
			var near: Node2D = mobs[0]
			for m in mobs:
				if m.global_position.distance_to(f.global_position) < near.global_position.distance_to(f.global_position):
					near = m
			var dist: float = near.global_position.distance_to(f.global_position)
			var dirv := (near.global_position - f.global_position).normalized()
			if human:
				var ph := _frames_total % 360
				if ph < 90 or dist < 52.0 and ph < 120:          # strike burst: close in and swing
					if dist > 52.0:
						_step_toward(near.global_position)
					else:
						_move(Vector2.ZERO)
					if dist < 70.0:
						f.facing = dirv
						if game.mana >= 1 and _frames_total % atk_every == 0:
							Input.action_press("fighter_attack_1")
						else:
							Input.action_release("fighter_attack_1")
					Input.action_release("fighter_dash")
				else:                                           # move around: keep away from every mob, circle sideways
					Input.action_release("fighter_attack_1")
					var away := Vector2.ZERO
					for m in mobs:
						var off: Vector2 = f.global_position - m.global_position
						var l := maxf(off.length(), 1.0)
						if l < 260.0:
							away += off / l * (260.0 - l) / 260.0
					var side := Vector2(-dirv.y, dirv.x) * (1.0 if (_frames_total / 120) % 2 == 0 else -1.0)
					_move((away.normalized() * 0.8 + side * 0.6).normalized() if away != Vector2.ZERO else side)
					if dist < 80.0 and game.mana >= 3 and _frames_total % 40 == 0:
						Input.action_press("fighter_dash")
					else:
						Input.action_release("fighter_dash")
			else:
				if dist > 52.0:
					_step_toward(near.global_position)
				else:
					_move(Vector2.ZERO)
				if dist < 70.0:
					f.facing = dirv
					if game.mana >= 1 and _frames_total % atk_every == 0:
						Input.action_press("fighter_attack_1")
					else:
						Input.action_release("fighter_attack_1")
				# dodge: when hurt and something is close, dash away
				if f.health <= f.max_health * dash_hp and dist < 90.0 and game.mana >= 1 and _frames_total % 30 == 0:
					_move(-dirv)
					Input.action_press("fighter_dash")
				else:
					Input.action_release("fighter_dash")
			card_t += 1
			if card_t >= card_every:
				card_t = 0
				if _card_turn(near, game):
					st.played += 1
				else:
					st.refused += 1
		await _frames(1)
	_release_all()
	f.damaged.disconnect(dmg_cb)
	f.snipped.disconnect(snip_cb)
	st.left = 0
	for m in d.view.living_mobs(r.id):
		st.left += m.health
	var secs := (_frames_total - start) / 60.0
	var status := "CLEARED" if d.cleared.has(r.id) else "FAILED"
	print("ROOM|h=%d|act=%d|seed=%d|%s|%s|%.0f|%d|%d|%d|%.0f|%d|%d|%s|%d|swings=%d|hpleft=%d|hp0=%d" % [act, seed_n, r.id, status, secs, st.deaths, st.dmg, st.hits,
		st.mana0 / 60.0, st.played, st.refused, ",".join(killers), mobs_total, st.swings, st.left, hp_start])
	if not d.cleared.has(r.id):
		for m in d.view.living_mobs(r.id):        # move on like a player who gave up
			m.take_damage(9999)
		await _frames(5)
	return st.deaths

func _cl() -> Script:
	return load("res://scripts/cards/card_library.gd")

## B's turn: buy a card when the hand is small, else play the first card that works while keeping `reserve` mana.
func _card_turn(near: Node2D, game) -> bool:
	var ui = _main.get_node("Cards/CardHand")
	var deck = _main.deck
	if deck.hand.size() < 3 and game.mana >= deck.draw_cost() + reserve + 3:
		ui.buy_draw()
		return false
	for i in deck.hand.size():
		var id: String = deck.hand[i]
		if _cl().play_cost(id, {"fighter": f, "deck": deck}) + reserve > game.mana:
			continue
		var kind: String = _cl().target_kind(id)
		var ctx := {}
		if kind == "enemy":
			ctx["target"] = near.global_position
		elif kind == "map" or kind == "played":
			continue
		if ui.try_play(i, ctx) == 0:
			return true
	return false
