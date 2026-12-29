class_name FighterNav
extends RefCounted
## Where the Fighter bot goes when there is nothing to fight (solo play stage 3): the nearest room still to
## beat (stairs and doors included), the loot pile of a beaten room while she is healthy enough, Proud Mom at the
## end of Act I, the party and the cake at the end of Act II. Panels and narration are left to the person: any
## button of theirs moves them on. No card classes here (the tests name FighterBot before the autoloads exist).

const PLACEHOLDER_SMASH_HEALTH := 0.5     # smashes a pile only with at least this share of health (mobs come back)
const PLACEHOLDER_SMASH_EVERY := 8        # ticks between presses on a pile: a person's mashing, not a turbo
const PLACEHOLDER_READ_TIME := 3.5        # s between presses while Mom talks
const PLACEHOLDER_PARTY_LOOK := 3.0       # s at the party before she goes to the cake
const PLACEHOLDER_STEP_OFF := 0.7        # s walking away from stairs that didn't take her

var bot: Node                              # the FighterBot: presses and walking go through it
var goal := ""                             # what it is after, for tests / debugging
var _wait := 0.0                           # s before the next interact press
var _party_time := 0.0
var _step_off := 0.0

func _init(owner_bot: Node) -> void:
	bot = owner_bot

## One tick with no enemies around. False = nothing to do: the person keeps the controls.
func step(f: Fighter, delta: float) -> bool:
	_wait = maxf(_wait - delta, 0.0)
	var d := bot.main.get_node_or_null("Dungeon") as Dungeon
	if d == null or d.view == null:
		return false
	var here := d.view.room_at(f.global_position)

	# mobs of this room she can't see yet (not alerted, or far across a big room)
	if here != "" and d.view.is_locked(here):
		var mob := _nearest_mob(d, here, f.global_position)
		if mob != null:
			goal = "mob " + here
			bot._walk_to(f, mob.global_position, delta)
			return true
	# a burst pile: its mobs are about to come back, meet them here
	if d._mobs_return.has(here):
		goal = "wait " + here
		return true

	if _smash(f, d, delta):
		return true
	var room := _next_room(f, d)
	if not room.is_empty():
		goal = "room " + str(room.id)
		if room.floor != d.floor_index:
			return _go_to_floor(f, d, room.floor, delta)
		var mob := _nearest_mob(d, room.id, f.global_position)
		bot._walk_to(f, mob.global_position if mob != null else FloorView.px(room.rect).get_center(), delta)
		return true
	var act: int = bot._game().act
	if act == 1:
		return _tell_mom(f, d, delta)
	if act == 2 and bot._game().party_ready:
		return _party(f, d, delta)
	goal = ""
	return false

## The nearest pile of a beaten room on this floor, or the smash already going.
func _smash(f: Fighter, d: Dungeon, delta: float) -> bool:
	var best: Node2D = null
	var best_room := ""
	for room_id in d.view.piles:
		var pile = d.view.piles[room_id]
		if d.looted.has(room_id) or not d.cleared.has(room_id) or not is_instance_valid(pile):
			continue
		if best == null or f.global_position.distance_to(pile.global_position) < f.global_position.distance_to(best.global_position):
			best = pile
			best_room = room_id
	if best == null:
		return false
	var in_reach: bool = f.pile_in_reach() == best
	if f.health < f.max_health * PLACEHOLDER_SMASH_HEALTH and not f.rooted:
		return false
	goal = "pile " + best_room
	if in_reach or f.rooted:
		if bot._tick % PLACEHOLDER_SMASH_EVERY == 0:
			bot._press("fighter_attack_1")
	else:
		bot._walk_to(f, best.global_position, delta)
	return true

## The closest room on any floor that is open and still has to be beaten: {id, floor, rect} or {}.
func _next_room(f: Fighter, d: Dungeon) -> Dictionary:
	var best := {}
	var best_cost := INF
	for i in d.floors.size():
		for r in d.floors[i].rooms:
			if not r.has("mobs") or d.cleared.has(r.id) or d._gate_shut(r):
				continue
			var cost: float
			if i == d.floor_index:
				cost = f.global_position.distance_to(FloorView.px(r.rect).get_center())
			else:
				var hops := _hops(d, d.floor_index, i)
				if hops.is_empty():
					continue
				cost = 100000.0 * hops.size() + i
			if cost < best_cost:
				best_cost = cost
				best = {"id": r.id, "floor": i, "rect": r.rect}
	return best

## The stairs to take, one after the other, to get from one floor to another.
func _hops(d: Dungeon, from: int, to: int) -> Array:
	var seen := {from: []}
	var queue := [from]
	while not queue.is_empty():
		var i: int = queue.pop_front()
		for stair in d.floors[i].stairs:
			if seen.has(stair.to):
				continue
			seen[stair.to] = seen[i] + [stair]
			queue.append(stair.to)
	return seen.get(to, [])

func _go_to_floor(f: Fighter, d: Dungeon, floor_i: int, delta: float) -> bool:
	var hops := _hops(d, d.floor_index, floor_i)
	if hops.is_empty():
		return false
	var stair: Dictionary = hops[0]
	# Stairs only work on stepping onto them: reached too soon after arriving they ignore her, so step off and back.
	_step_off = maxf(_step_off - delta, 0.0)
	if d._stairs_cooldown <= 0.0 and FloorView.px(stair.rect).has_point(f.global_position):
		_step_off = PLACEHOLDER_STEP_OFF
	if _step_off > 0.0:
		for back in d.floors[stair.to].stairs:
			if back.to == d.floor_index:
				bot._walk_to(f, FloorView.tile_center(back.arrive), delta)
				return true
	bot._walk_to(f, FloorView.px(stair.rect).get_center(), delta)
	return true

func _nearest_mob(d: Dungeon, room_id: String, from: Vector2) -> Node2D:
	var best: Node2D = null
	for mob in d.view.living_mobs(room_id):
		if best == null or from.distance_to(mob.global_position) < from.distance_to(best.global_position):
			best = mob
	return best

## Act I's end: out of the front door and hear Mom to the last line (that starts the act break).
func _tell_mom(f: Fighter, d: Dungeon, delta: float) -> bool:
	for i in d.floors.size():
		for entry in d.floors[i].get("npcs", []):
			if entry[0] != "proud_mom":
				continue
			goal = "mom"
			if i != d.floor_index:
				return _go_to_floor(f, d, i, delta)
			for npc in d.view.npcs:
				if npc.has_signal("story_told"):
					if not npc.can_talk():
						bot._walk_to(f, npc.global_position, delta)
					elif _wait <= 0.0:
						bot._press("fighter_interact")
						_wait = PLACEHOLDER_READ_TIME
					return true
	return false

## Act II's end: into the Ingresso, then the cake. The person reads the panels and presses through them.
func _party(f: Fighter, d: Dungeon, delta: float) -> bool:
	goal = "party"
	if d.floor_index != 0:
		return _go_to_floor(f, d, 0, delta)
	var party = d.view.get_node_or_null("BirthdayParty")
	if party == null:
		return false
	if party.phase == party.Phase.WAITING:
		for r in d.floors[0].rooms:
			if r.id == party.ROOM:
				bot._walk_to(f, FloorView.px(r.rect).get_center(), delta)
	elif party.phase == party.Phase.WALK:
		_party_time += delta
		if _party_time < PLACEHOLDER_PARTY_LOOK:
			return true
		var cake: Vector2 = party.to_global(party.cake_pos)
		if f.global_position.distance_to(cake) > party.PLACEHOLDER_CAKE_RANGE - 8.0:
			bot._walk_to(f, cake, delta)
		elif _wait <= 0.0:
			bot._press("fighter_interact")
			_wait = 1.0
	return true
