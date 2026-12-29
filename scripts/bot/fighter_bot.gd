class_name FighterBot extends Node
## Solo play: the computer fights while the player plays the cards.
## It never touches the Fighter directly: it fills a virtual pad in `Net` (read through `FighterInput`), so
## it obeys the same rules as a person (mana, cooldowns, mud, silence...). It drives only while there is a
## fight; between fights the pad is left to the person, who walks her to the next room (stage 3 will not
## need that).
## Each tick: get out of the way of attacks, else pick the best enemy (the one it can finish, then the
## dangerous one within reach, more so when the cards have weakened it) and hit it when it is really in reach.

const PLACEHOLDER_SIGHT := 700.0         # px: enemies farther than this are not part of the fight
const PLACEHOLDER_HORIZON := 0.6         # s: attacks arriving later than this don't worry it yet
const PLACEHOLDER_DASH_WHEN := 0.22      # s: this close to being hit it dashes instead of walking
const PLACEHOLDER_MARGIN := 14.0         # px kept beyond a danger's edge
const PLACEHOLDER_KEEP_MANA := 1.0       # always left for a dash
const PLACEHOLDER_RETARGET := 0.3        # s between choices of the target
const PLACEHOLDER_NO_PROGRESS := 6.0     # s fighting without hurting anything: change position
const PLACEHOLDER_REPOSITION := 0.8      # s that move lasts
const PLACEHOLDER_GIVE_UP := 2             # moves that led nowhere before it lets an enemy be
const PLACEHOLDER_IGNORE := 20.0          # s it lets it be (never one locking her in)
const PLACEHOLDER_CLOSE_TIME := 5.0       # s after a move that led nowhere it shoots from point blank

const DIRS := 16
const NONE := 1.0e9

var main: Node
var target: Node2D = null

var _clock := 0.0
var _retarget_at := 0.0
var _tick := 0
var _charging := false                   # holding the paper ball / water button
var _charge_from := 0.0
var _astar: AStarGrid2D = null
var _astar_floor := -99
var _last_pos := Vector2.INF
var _stuck := 0.0
var _detour := Vector2.ZERO
var _detour_left := 0.0
var _nav: FighterNav = null             # where to go with nothing to fight
var _pile_hit_at := -10.0
var _shift := Vector2.ZERO              # walking off a spot that leads nowhere
var _shift_left := 0.0
var _foes_health := INF
var _progress_at := 0.0
var _close_until := 0.0                  # shots from her hand can miss a mob squeezed in a corner: go right up
var _strikes := {}                       # enemy instance id -> moves that led nowhere
var _ignored := {}                       # enemy instance id -> clock time until which it is left alone

func setup(main_node: Node) -> void:
	main = main_node
	process_physics_priority = -10       # the pad is ready before the fighter and her weapons read it

func _exit_tree() -> void:
	_let_go()

func _physics_process(delta: float) -> void:
	step(delta)

func step(delta: float) -> void:
	_clock += delta
	_tick += 1
	var f: Fighter = main.fighter
	if f == null or f.dead:
		_let_go()
		return
	# a story screen is up: the person reads it and presses through it
	if ["ActBreak", "ForgetCards", "ScissorsPopup"].any(func(n): return main.has_node(n)):
		_let_go()
		return
	var foes := enemies()
	_net().bot_driving = true
	var held_before: Dictionary = _net().bot_held
	_net().bot_dir = Vector2.ZERO
	_net().bot_just = {}
	_net().bot_held = {}
	f.aim_with_mouse = false
	if foes.is_empty() and not _teddy_holding():
		target = null
		_charging = false
		if _nav == null:
			_nav = FighterNav.new(self)
		if not _nav.step(f, delta):
			_let_go()
		return
	if _teddy_holding():                 # squeezed: mash
		if _tick % 6 == 0:
			_press("fighter_attack_1")
		return

	if _clock >= _retarget_at or not _valid(target):
		_retarget_at = _clock + PLACEHOLDER_RETARGET
		target = choose_target(foes)

	if _send_back(f):
		return
	var danger := dangers()
	if _time_to_hit(f.global_position, danger) < PLACEHOLDER_HORIZON:
		_charging = false
		_evade(f, danger)
		return
	if _reposition(f, foes, delta):
		return
	if target == null:
		_keep_clear(f, foes, delta)
		return
	_fight(f, danger, delta, held_before)
	_spare_pile(f)

## Still nothing after moving: it walks on and comes back to it later. Never one that keeps her locked in.
func _count_strike(e: Node2D) -> void:
	var id := e.get_instance_id()
	_strikes[id] = _strikes.get(id, 0) + 1
	var view := _view()
	if _strikes[id] < PLACEHOLDER_GIVE_UP:
		return
	if view != null and view.room_at(main.fighter.global_position) != "" and view.is_locked(view.room_at(main.fighter.global_position)) \
			and e.get("room_id") == view.room_at(main.fighter.global_position):
		return
	_ignored[id] = _clock + PLACEHOLDER_IGNORE
	_strikes.erase(id)
	target = null

## Moving off a bad spot (a pile in the way, or nothing has lost health for a while). True = it is doing that.
func _reposition(f: Fighter, foes: Array, delta: float) -> bool:
	var health := 0.0
	for e in foes:
		if e.get("health") != null:
			health += float(e.health)
	if health < _foes_health - 0.01 or _clock - _progress_at > PLACEHOLDER_NO_PROGRESS * 2.0:
		_progress_at = _clock       # hurt something (or a new fight)
		_strikes.clear()
	_foes_health = health
	if _clock - _progress_at > PLACEHOLDER_NO_PROGRESS and target != null:
		_progress_at = _clock
		# sideways of the enemy, one side then the other
		_shift = f.global_position.direction_to(target.global_position).rotated(PI * 0.6 if _tick % 2 == 0 else -PI * 0.6)
		_shift_left = PLACEHOLDER_REPOSITION
		_close_until = _clock + PLACEHOLDER_REPOSITION + PLACEHOLDER_CLOSE_TIME
		_count_strike(target)
	if _shift_left <= 0.0:
		return false
	_shift_left -= delta
	_charging = false
	_walk(_shift)
	return true

## Three quick hits start a smash and root her: in a fight, swings next to a pile stay far apart.
func _spare_pile(f: Fighter) -> void:
	if not _net().bot_just.has("fighter_attack_1") or f.pile_in_reach() == null:
		return
	if _clock - _pile_hit_at < 0.6:
		_net().bot_just.erase("fighter_attack_1")
		_net().bot_held.erase("fighter_attack_1")
	else:
		_pile_hit_at = _clock

## Scissors, Pastellone or a slap: the swings the combo rules apply to.
func _blades(f: Fighter) -> bool:
	return f.weapon == "" or f.is_basic(f.weapon)

## Coming at her right now and answered with a swing.
func _urgent(e) -> bool:
	return e is MiniBust or (e is Snail and e.is_spinning())

## She can cut down something small right now.
func _can_swat(f: Fighter) -> bool:
	return _blades(f) and f.combo_cooldown_left() <= 0.0 and _game().mana >= Fighter.PLACEHOLDER_HIT_MANA

## A fireball within reach of the blades: cut it, and it flies back at him.
func _send_back(f: Fighter) -> bool:
	if not _blades(f) or f.combo_cooldown_left() > 0.0 or _game().mana < Fighter.PLACEHOLDER_HIT_MANA:
		return false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is GolemFireball and not e.reflected:
			var to: Vector2 = e.global_position - f.global_position
			if to.length() < 62.0 * f.reach_multiplier + GolemFireball.HIT_RADIUS:
				_walk(to.normalized() * 0.05)
				if _tick % 4 == 0:
					_press("fighter_attack_1")
				return true
	return false

func _net() -> Node:
	return get_tree().root.get_node("Net")

func _game() -> Node:
	return get_tree().root.get_node("Game")

## Hands the controls back to the person.
func _let_go() -> void:
	if not is_inside_tree():
		return
	var net := get_tree().root.get_node_or_null("Net")
	if net:
		net.bot_driving = false
		net.bot_dir = Vector2.ZERO
		net.bot_just = {}
		net.bot_held = {}
	target = null
	_charging = false

func _press(action: String) -> void:
	_net().bot_just[action] = true
	_net().bot_held[action] = true

func _hold(action: String) -> void:
	_net().bot_held[action] = true

func _walk(dir: Vector2) -> void:
	_net().bot_dir = dir.limit_length(1.0)

# --- what is around ---------------------------------------------------------------------------------

func enemies() -> Array:
	var f: Fighter = main.fighter
	var out: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Node2D) or e.is_queued_for_deletion():
			continue
		if not (e is Mob or e is MiniBust):
			continue
		if e.get("health") != null and e.health <= 0:
			continue
		if _ignored.get(e.get_instance_id(), 0.0) > _clock:
			continue
		if e is Mob and not (e.active or e.is_alerted()):
			continue
		if f.global_position.distance_to(e.global_position) <= PLACEHOLDER_SIGHT:
			out.append(e)
	return out

func _valid(e) -> bool:
	return e != null and is_instance_valid(e) and not e.is_queued_for_deletion() \
		and (not (e is Mob) or (e.health > 0 and e.can_be_hit()))

func _teddy_holding() -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node and e.get("holding") == true:
			return true
	return false

## Best enemy to go for, or null if none can be hurt right now.
func choose_target(foes: Array) -> Node2D:
	var best: Node2D = null
	var best_score := -NONE
	for e in foes:
		var s := score(e)
		if s > best_score:
			best_score = s
			best = e
	if best != null:
		return best
	for e in get_tree().get_nodes_in_group("enemies"):   # a sent-back fireball hurts him even while he hides
		if e is GolemFireball and not e.reflected and main.fighter.global_position.distance_to(e.global_position) < 160.0:
			return e
	return null

## -NONE = leave it alone.
func score(e: Node2D) -> float:
	var f: Fighter = main.fighter
	if e is Mob and not e.can_be_hit():
		return -NONE
	var d := f.global_position.distance_to(e.global_position)
	var s := 100.0 - d * 0.14
	if e is MiniBust:
		return s + 45.0 - d * 0.1 + (90.0 if d < 120.0 else 0.0)    # one hit, and it is running at her
	var hit := maxf(float(f.attack_damage) * f.next_hit_multiplier, 1.0)
	if e.health <= hit:
		s += 70.0                        # finish it
	elif e.health <= hit * 3.0:
		s += 35.0
	s += (1.0 - float(e.health) / maxf(float(e.max_health), 1.0)) * 20.0
	# what the cards did to it: it can't answer, so hit it now
	if e.frozen_left > 0.0:
		s += 40.0
	if e.strike_left > 0.0:
		s += 35.0
	if e.fallen_left > 0.0:
		s += 45.0
	if e.blind_left > 0.0:
		s += 20.0
	if e.scare_left > 0.0:
		s -= 10.0                        # it runs away
	if e.jelly_left > 0.0 or e.wet_left > 0.0 or e.oil_left > 0.0 or e.burn_left > 0.0:
		s += 10.0
	if e.has_method("is_dazed") and e.is_dazed():
		s += 45.0
	if e.has_method("is_mini") and e.is_mini():
		s -= 25.0                        # flees and does nothing
	if _urgent(e) and d < 150.0:
		s += 90.0                        # a shell coming at her: bat it away
	if e is GolemClone:
		s += 25.0                        # one hit, and it stops its fireballs
	elif e.is_boss:
		s += 5.0
	else:
		var soon := time_to_attack(e)   # about to attack: stop it first
		if soon < 4.0:
			s += 16.0 - soon * 4.0
	if e == target:
		s += 12.0                        # don't flip between two
	return s

# --- danger -----------------------------------------------------------------------------------------

## Every attack on its way: circles {c, r, t} and lines {a, b, r, t}, t = seconds before it hurts there.
func dangers() -> Array:
	var f: Fighter = main.fighter
	var out: Array = []
	var fp := f.global_position
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is GolemFireball:
			continue                     # found below, with the other shots
		if e is Mob and (e.health <= 0 or e.frozen_left > 0.0 or e.strike_left > 0.0 or e.is_scared()):
			continue
		if e is Mob:
			_mob_danger(e, out)
		elif e is MiniBust:
			if not _can_swat(f):        # one swing kills it: only run when she can't swing
				_circle(out, e.global_position, MiniBust.TOUCH_RADIUS + 55.0, 0.3)
		elif e is SoapBubble:
			_moving(out, e.global_position, e.velocity, 40.0, fp)
	var view := _view()
	var holders: Array = [main]          # where shots, runes, rings and hands are born
	if view != null:
		holders.append(view)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get_parent() not in holders:
			holders.append(e.get_parent())
	for holder in holders:
		for n in holder.get_children():
			_node_danger(n, out, fp)
	for p in get_tree().get_nodes_in_group("glue_puddles"):
		_circle(out, p.global_position, GluePuddle.PLACEHOLDER_RADIUS - 10.0, 0.5)
	return out

func _node_danger(n: Node, out: Array, fp: Vector2) -> void:
	if n is DandelionSeed:
		if not n.landed:                 # in flight it is in no group
			_moving(out, n.global_position, n.velocity, DandelionSeed.HIT_RADIUS + 10.0, fp)
	elif n is MobShot:
		if n is GolemFireball and n.reflected:
			return
		_moving(out, n.global_position, n.velocity, MobShot.HIT_RADIUS, fp)
	elif n is DirtClod:
		_circle(out, n.global_position, n.radius, n.time - n._t)
	elif n is LightningRune:
		if not n.struck:
			_circle(out, n.global_position, LightningRune.PLACEHOLDER_RADIUS, LightningRune.PLACEHOLDER_WARN_TIME - n.t)
	elif n is Tombstone.SkeletonHand:
		if not n.hit and n.t < 0.92:
			_circle(out, n.global_position, n.radius, maxf(0.12 - n.t, 0.0))
	elif n is PageStorm:
		if not n.hit:
			var d: float = n.global_position.distance_to(fp)
			var gap: float = (n.radius - d) if n.returning else (d - n.radius)
			if gap > -PageStorm.PLACEHOLDER_BAND - 14.0:
				var t: float = maxf(gap - PageStorm.PLACEHOLDER_BAND - 14.0, 0.0) / PageStorm.PLACEHOLDER_SPEED
				out.append({"ring": true, "t": t})

func _mob_danger(e: Mob, out: Array) -> void:
	var f_: Fighter = main.fighter
	var p := e.global_position
	var lt := e.loop_t
	if e is FloatingGavel:
		if lt > 0.9 and lt < 1.78:
			_circle(out, p, FloatingGavel.PLACEHOLDER_SLAM_RADIUS, 1.70 - lt)
	elif e is FootMonster:
		if lt > 1.90 and lt < 2.28:
			_circle(out, p, FootMonster.PLACEHOLDER_STOMP_RADIUS, 2.2 - lt)
	elif e is PencilKnight:
		var dir: Vector2 = e._charge_dir
		if e.is_charging():
			_line(out, p, p + dir * 260.0, PencilKnight.PLACEHOLDER_HIT_RADIUS, 0.1)
		elif lt > 0.7 and lt < 1.4:
			var aim := dir if dir != Vector2.ZERO else p.direction_to(main.fighter.global_position)
			_line(out, p, p + aim * 420.0, PencilKnight.PLACEHOLDER_HIT_RADIUS, maxf(1.35 - lt, 0.05))
	elif e is WindUpCar:
		if e.is_zooming():
			_line(out, p, p + e._dir * 300.0, WindUpCar.PLACEHOLDER_HIT_RADIUS, 0.1)
		elif lt > 1.0 and lt < 1.62 and e.target != null:
			_line(out, p, p + e._road_dir() * 500.0, WindUpCar.PLACEHOLDER_HIT_RADIUS, maxf(1.6 - lt, 0.05))
	elif e is Snail:
		if lt >= 1.44 and lt < 2.64 and e._dir != Vector2.ZERO and not e.is_puck():
			_line(out, p, p + e._dir * 260.0, Snail.PLACEHOLDER_SHELL_RADIUS, 0.12)
			if not _can_swat(f_):          # it bounces off walls: clear of it, unless she can bat it away
				_circle(out, p, Snail.PLACEHOLDER_SHELL_RADIUS + 30.0, 0.2)
		elif lt > 1.1 and lt < 1.44 and not e.is_puck():
			_line(out, p, p + p.direction_to(main.fighter.global_position) * 260.0, Snail.PLACEHOLDER_SHELL_RADIUS, 1.46 - lt)
	elif e is RubberDuck:
		if lt > 1.3 and lt < RubberDuck.JET_END and e._dir != Vector2.ZERO:
			_line(out, p, p + e._dir * RubberDuck.PLACEHOLDER_JET_LENGTH, RubberDuck.PLACEHOLDER_JET_WIDTH, maxf(1.76 - lt, 0.1))
	elif e is Tombstone:
		if lt > 1.2 and lt < 1.6:
			_line(out, p, p + p.direction_to(main.fighter.global_position) * 250.0, Tombstone.PLACEHOLDER_HAND_RADIUS, 1.72 - lt)
	elif e is BlockTower:
		if lt >= 0.88 and lt < 1.85:
			_line(out, p, p + e._dir * BlockTower.PLACEHOLDER_LINE_LENGTH, BlockTower.PLACEHOLDER_LINE_WIDTH, maxf(1.76 - lt, 0.0))
	elif e is PlayDough:
		if lt > 1.4 and lt < PlayDough.POP_AT + 0.05:
			_circle(out, p, PlayDough.PLACEHOLDER_BUMP_RADIUS + 4.0, PlayDough.POP_AT - lt)
	elif e is SandBucket:
		if e._spot != Vector2.INF and lt >= 1.12 and lt < 1.96:
			_circle(out, e._spot, SandBucket.PLACEHOLDER_SLAM_RADIUS, 1.88 - lt)
	elif e is BigWorm:
		if e.is_mini():
			return
		var line: Array = e.body_line()
		if e._touch_wait <= 0.3:
			_line(out, line[0], line[1], BigWorm.PLACEHOLDER_TOUCH_WIDTH + 12.0, 0.3)
		if lt >= 1.04 and lt < 1.76:
			_line(out, line[0], p + e._dir * (e.half_length() + 200.0), BigWorm.PLACEHOLDER_LUNGE_WIDTH + 10.0, maxf(1.52 - lt, 0.05))
	elif e is TornTeddy:
		if lt > 1.3 and lt < 2.0:
			var dir: Vector2 = e._dir if e._dir != Vector2.ZERO else p.direction_to(main.fighter.global_position)
			_line(out, p, p + dir * 180.0, TornTeddy.PLACEHOLDER_CATCH_RADIUS, maxf(1.72 - lt, 0.1))
	elif e is ToyChest:
		if e.bizze:
			_circle(out, p, ToyChest.PLACEHOLDER_BIZZE_RADIUS + 10.0, 0.1)
		elif lt >= 1.04 and lt < 1.75:
			_line(out, p, p + e._dir * ToyChest.PLACEHOLDER_GRAB_REACH, ToyChest.PLACEHOLDER_GRAB_WIDTH, maxf(1.6 - lt, 0.05))
	elif e is PaperHole:
		if e.is_sucking():
			_circle(out, p, PaperHole.PLACEHOLDER_CORE_RADIUS + 45.0, 0.15)

func _circle(out: Array, c: Vector2, r: float, t: float) -> void:
	out.append({"a": c, "b": c, "r": r, "t": maxf(t, 0.0)})

func _line(out: Array, a: Vector2, b: Vector2, r: float, t: float) -> void:
	out.append({"a": a, "b": b, "r": r, "t": maxf(t, 0.0)})

## A thing flying straight: dangerous where it passes, from when it gets near her.
func _moving(out: Array, pos: Vector2, vel: Vector2, r: float, fp: Vector2) -> void:
	var speed := vel.length()
	if speed < 1.0:
		_circle(out, pos, r, 0.2)
		return
	var dir := vel / speed
	var along := (fp - pos).dot(dir)
	if along < -r:
		return                           # already past
	_line(out, pos, pos + dir * minf(speed * PLACEHOLDER_HORIZON + r, 420.0), r, maxf(along - r - Fighter.RADIUS, 0.0) / speed)

## Seconds before something hurts her if she stays at `at` (NONE = nothing).
func _time_to_hit(at: Vector2, danger: Array) -> float:
	var soonest := NONE
	for d in danger:
		if d.has("ring"):
			if d.t < 0.12:
				soonest = minf(soonest, d.t)
			continue
		var near := Geometry2D.get_closest_point_to_segment(at, d.a, d.b) if d.a != d.b else d.a as Vector2
		if at.distance_to(near) < d.r + Fighter.RADIUS * 0.6:
			soonest = minf(soonest, d.t)
	return soonest

## Leaves the danger: walking if there is time, with a dash if it is about to land.
func _evade(f: Fighter, danger: Array) -> void:
	var now := _time_to_hit(f.global_position, danger)
	var ring := false
	for d in danger:
		if d.has("ring") and d.t < 0.12:
			ring = true
	var best := Vector2.ZERO
	var best_score := -NONE
	var reach := Fighter.PLACEHOLDER_DASH_DISTANCE if now <= PLACEHOLDER_DASH_WHEN else 90.0
	for i in DIRS:
		var dir := Vector2.from_angle(TAU * i / DIRS)
		var near := f.global_position + dir * 30.0
		if not _free(near):
			continue
		var s := 0.0
		for step_d: float in [45.0, 90.0, reach]:
			var at := f.global_position + dir * step_d
			if not _free(at):
				s -= 30.0
				continue
			if _time_to_hit(at, danger) >= NONE:
				s += 100.0 - step_d * 0.2
		if target != null and is_instance_valid(target):
			s -= near.distance_to(target.global_position) * 0.05
		if s > best_score:
			best_score = s
			best = dir
	_walk(best)
	if ring or now <= PLACEHOLDER_DASH_WHEN:
		if f.glue_factor >= 1.0 and not f.rooted and not f.is_dashing() and not f.is_rolling():
			_press("fighter_dash")

## Nothing to hit: stay away from the enemies until one can be hurt.
func _keep_clear(f: Fighter, foes: Array, delta: float) -> void:
	var away := Vector2.ZERO
	for e in foes:
		var d: float = f.global_position.distance_to(e.global_position)
		if d < 170.0:
			away += e.global_position.direction_to(f.global_position) * (170.0 - d)
	if away != Vector2.ZERO:
		_walk_to(f, f.global_position + away.normalized() * 100.0, delta)

# --- attacking --------------------------------------------------------------------------------------

func _boosted(f: Fighter) -> bool:
	return f.shield > 0 or f.block_hits > 0 or f.rage_bonus > 0 or f.next_hit_multiplier > 1.0 \
		or f.reach_multiplier > 1.0 or f.free_combos

## How far from the enemy's feet the weapon in hand works well.
func _range(f: Fighter, e: Node2D) -> float:
	var pad := Mob.pad_of(e)
	match f.weapon:
		"martellone":
			return 70.0 + pad
		"palline":
			return 260.0
		"pistola_acqua":
			return 190.0 + pad
		"spada_gomma":
			return 80.0 + pad
		"paletta":
			return 105.0 + pad
	return 44.0 * f.reach_multiplier + pad

func _fight(f: Fighter, danger: Array, delta: float, held_before: Dictionary) -> void:
	var to := target.global_position - f.global_position
	var dist := to.length()
	var reach := _range(f, target)
	if target is BigWorm:               # long body: go for the closest bit of it, not its middle
		var line: Array = target.body_line()
		to = Geometry2D.get_closest_point_to_segment(f.global_position, line[0], line[1]) - f.global_position
		dist = to.length()
		if _blades(f):
			reach = 48.0 * f.reach_multiplier
	var fireball := target is GolemFireball
	var ranged := f.weapon == "palline" or f.weapon == "pistola_acqua"
	var clear := not ranged or _line_of_sight(f.global_position, target.global_position)
	var close_in := ranged and _clock < _close_until
	if close_in:
		reach = minf(reach, 60.0 + Mob.pad_of(target))

	if dist > reach * (1.0 if fireball else 0.95) or not clear:
		_walk_to(f, f.global_position + to, delta)
	elif ranged and not close_in and dist < reach * 0.45 and not _boosted(f):
		_walk(-to.normalized())
	else:
		_walk(to.normalized() * 0.05)    # just turn toward it
	if _time_to_hit(f.global_position + _net().bot_dir * 30.0, danger) < PLACEHOLDER_HORIZON:
		_net().bot_dir = to.normalized() * 0.05          # don't walk into it

	_use_abilities(f, to)
	var mana: float = _game().mana
	var spare := mana - PLACEHOLDER_KEEP_MANA
	if _boosted(f) or _urgent(target) or (target is Mob and (target.frozen_left > 0.0 or target.fallen_left > 0.0)):
		spare = mana                     # the cards cover her or hold the enemy: spend everything
	var cost := Fighter.PLACEHOLDER_HIT_MANA
	if f.weapon in ["martellone", "spada_gomma", "paletta"]:
		cost = Fighter.PLACEHOLDER_HEAVY_MANA
	elif f.weapon == "pistola_acqua":
		cost = Fighter.PLACEHOLDER_STREAM_MANA
	if _blades(f) and f.combo_step == Fighter.COMBO_LENGTH - 1 and not f.free_combos:
		cost = Fighter.PLACEHOLDER_SPIN_MANA
	var in_reach := dist <= reach * 1.08 + (10.0 if _blades(f) else 0.0) and clear
	var pile := f.pile_in_reach()
	if pile != null and in_reach:       # next to a pile Square hits the paper, not the enemy: get round it
		var off: Vector2 = (f.global_position - pile.global_position).normalized()
		_shift = (off + off.orthogonal()).normalized()
		_shift_left = PLACEHOLDER_REPOSITION * 0.5
		_walk(_shift)
		_charging = false
		return

	match f.weapon:
		"palline":
			var was: bool = held_before.get("fighter_attack_1", false)
			if in_reach and spare >= cost and (not was or not _charging):
				_charging = true
				_charge_from = _clock
			if _charging:
				var need := 0.15 if dist < 220.0 else clampf((dist - 180.0) / 330.0, 0.15, 1.0)
				if _clock - _charge_from < need or not in_reach:
					_hold("fighter_attack_1")
					_walk(to.normalized() * 0.05 if in_reach else _net().bot_dir)
				else:
					_charging = false    # let go: it flies
		"pistola_acqua":
			if in_reach and (spare >= cost or held_before.get("fighter_attack_1", false)):
				if held_before.get("fighter_attack_1", false):
					_hold("fighter_attack_1")
				else:
					_press("fighter_attack_1")
		_:
			if in_reach and spare >= cost and f.combo_cooldown_left() <= 0.0 and (_tick % 6 == 0 or (_urgent(target) and _tick % 2 == 0)):
				_press("fighter_attack_1")


func _use_abilities(f: Fighter, to: Vector2) -> void:
	if _tick % 12 != 0:
		return
	var dist := to.length()
	var close := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if (e is Mob or e is MiniBust) and f.global_position.distance_to(e.global_position) < 140.0:
			close += 1
	for id in ["palla_ombra", "rotolata", "lancio_martello", "palloncino"]:
		var action := f.ability_action(id)
		if action == "":
			continue
		var use := false
		match id:
			"palla_ombra":
				use = dist < 420.0
			"rotolata":
				use = dist < 200.0 and (close >= 2 or dist > 90.0)
			"lancio_martello":
				use = dist > 90.0 and dist < 300.0
			"palloncino":
				use = close >= 3 and f.health < f.max_health * 0.4
		if use and (_game().mana >= 1.0 + PLACEHOLDER_KEEP_MANA or id == "palla_ombra"):
			_walk(to.normalized())
			_press(action)
			return

# --- moving -----------------------------------------------------------------------------------------

func _view() -> FloorView:
	var dungeon := main.get_node_or_null("Dungeon") as Dungeon
	return dungeon.view if dungeon != null else null

func _free(at: Vector2) -> bool:
	var view := _view()
	return view == null or view.walkable.has(FloorView.tile_at(at))

func _line_of_sight(a: Vector2, b: Vector2) -> bool:
	var space := (main.fighter as Node2D).get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(a, b, Fighter.LAYER_TALL)
	return space.intersect_ray(q).is_empty()

## Walks toward `goal`, around the furniture.
func _walk_to(f: Fighter, goal: Vector2, delta: float) -> void:
	var from := f.global_position
	var wp := goal
	var view := _view()
	if view != null:
		var dungeon := main.get_node("Dungeon") as Dungeon
		if _astar == null or _astar_floor != dungeon.floor_index:
			_astar_floor = dungeon.floor_index
			_astar = AStarGrid2D.new()
			_astar.region = Rect2i(Vector2i(-1, -1), view.size + Vector2i(2, 2))
			_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
			_astar.update()
			for x in range(-1, view.size.x + 1):
				for y in range(-1, view.size.y + 1):
					_astar.set_point_solid(Vector2i(x, y), not view.walkable.has(Vector2i(x, y)))
		var a := FloorView.tile_at(from)
		var b := FloorView.tile_at(goal)
		if _astar.is_in_boundsv(a) and _astar.is_in_boundsv(b):
			var path := _astar.get_id_path(a, b, true)
			if path.size() > 2:
				wp = FloorView.tile_center(path[1])
	var dir := from.direction_to(wp)
	# blocked by something the map doesn't know about (another mob, a sand castle): step aside
	if _detour_left > 0.0:
		_detour_left -= delta
		dir = _detour
	elif _last_pos.distance_to(from) < 1.0:
		_stuck += delta
		if _stuck > 0.3:
			_stuck = 0.0
			_detour = dir.rotated(PI / 2.0 if _tick % 2 == 0 else -PI / 2.0)
			_detour_left = 0.35
	else:
		_stuck = 0.0
	_last_pos = from
	_walk(dir)

## Seconds before a mob's next attack (INF = it can't attack now). Same rule as the Card bot's: kept here
## because this script must not depend on the card classes (the tests name it before the autoloads exist).
static func time_to_attack(e) -> float:
	if not (e is Mob) or e.frozen_left > 0.0 or e.strike_left > 0.0 or e.is_scared():
		return INF
	var best := INF
	for t in e.events.values():
		best = minf(best, fposmod(float(t) - e.loop_t, Mob.LOOP))
	return best
