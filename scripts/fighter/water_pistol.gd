extends Node2D
class_name WaterPistol
## Pistola ad Acqua (Act II weapon card). Lives on the fighter; works while it is the weapon in her hand.
## Hold its button: a steady stream straight ahead, small damage and a shove on every tick.
## The tank empties while she sprays and refills when she doesn't. Each burst (press to release)
## costs mana on every tick.

signal sprayed(hits: int)

const PLACEHOLDER_RANGE := 240.0          # px, how far the stream reaches
const PLACEHOLDER_WIDTH := 16.0           # px, half the stream's width
const PLACEHOLDER_TICK := 0.3             # s between hits of the stream
const PLACEHOLDER_DAMAGE := 1.1            # per tick
const PLACEHOLDER_PUSH := 22.0            # px each mob is shoved per tick
const PLACEHOLDER_TANK := 4.0             # s of spray in a full tank
const PLACEHOLDER_REFILL := 2.0           # s of spray refilled per second when not firing
const PLACEHOLDER_MIN_TANK := 0.5         # s of spray needed to start a burst
const WATER := Color(0.36, 0.66, 0.92)

var tank := PLACEHOLDER_TANK
var firing := false
var _tick := 0.0
var _t := 0.0

func _physics_process(delta: float) -> void:
	_t += delta
	var f := get_parent() as Fighter
	var action := f.weapon_action("pistola_acqua") if f else ""
	var held := f != null and not f.dead and action != "" and not f.is_dashing() and not f.is_rolling() \
			and FighterInput.held(action)
	if held and not firing:
		start()
	elif not held and firing:
		stop()
	step(delta)
	queue_redraw()

## Starts a burst. False if already firing, the tank is too low or there is no mana for it.
func start() -> bool:
	var f := get_parent() as Fighter
	if f == null or firing or tank < PLACEHOLDER_MIN_TANK or not _can_pay():
		return false
	firing = true
	_tick = 0.0
	return true

## True if there is mana for one tick.
func _can_pay() -> bool:
	var game := get_node_or_null("/root/Game")
	return game == null or game.mana >= Fighter.PLACEHOLDER_STREAM_MANA

## Ends the burst.
func stop() -> void:
	firing = false

## Runs the tank and the stream for `delta` seconds.
func step(delta: float) -> void:
	if not firing:
		tank = minf(tank + PLACEHOLDER_REFILL * delta, PLACEHOLDER_TANK)
		return
	tank -= delta
	_tick -= delta
	if _tick <= 0.0:
		if not (get_parent() as Fighter).pay_mana(Fighter.PLACEHOLDER_STREAM_MANA):
			stop()
			return
		_tick += PLACEHOLDER_TICK / (get_parent() as Fighter).level_speed("pistola_acqua")
		spray()
	if tank <= 0.0:
		tank = 0.0
		stop()

## One tick of the stream: hurts and shoves every enemy it touches. Returns how many.
func spray() -> int:
	var f := get_parent() as Fighter
	var dir := f.facing
	var hits := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Node2D and e.has_method("take_damage")) or e.is_queued_for_deletion():
			continue
		var to: Vector2 = e.global_position - f.global_position
		var along := to.dot(dir)
		if along < 0.0 or along - Mob.pad_of(e) > PLACEHOLDER_RANGE \
				or absf(to.cross(dir)) > PLACEHOLDER_WIDTH + Mob.radius_of(e):
			continue
		e.take_damage(f.weapon_damage("pistola_acqua", PLACEHOLDER_DAMAGE))
		hits += 1
		if is_instance_valid(e) and e.has_method("wet"):
			e.wet()
		if e is CharacterBody2D and is_instance_valid(e) and not e.is_queued_for_deletion():
			e.move_and_collide(dir * PLACEHOLDER_PUSH)
	f.fought()
	sprayed.emit(hits)
	return hits

func _draw() -> void:
	var f := get_parent() as Fighter
	if f == null or f.weapon != "pistola_acqua":
		return
	# Tank gauge beside her: a small tube that empties.
	var g := Rect2(Vector2(-Fighter.RADIUS - 14, -Fighter.HERO_PIVOT - 14), Vector2(6, 28))
	var fill := tank / PLACEHOLDER_TANK
	draw_rect(g, Color(1, 1, 1, 0.8))
	draw_rect(Rect2(g.position + Vector2(0, g.size.y * (1.0 - fill)), Vector2(g.size.x, g.size.y * fill)), WATER)
	draw_rect(g, Fighter.INK, false, 1.5)
	if not firing:
		return
	# The stream: a wobbly blue line with drops.
	var from := f.facing * (Fighter.RADIUS + 6) + Vector2(0, -Fighter.HERO_PIVOT * 0.6)
	var side := f.facing.orthogonal()
	var pts := PackedVector2Array()
	for i in 13:
		var d := PLACEHOLDER_RANGE * i / 12.0
		pts.append(from + f.facing * d + side * sin(_t * 30.0 + i * 0.9) * 3.0)
	draw_polyline(pts, WATER, 5.0)
	draw_polyline(pts, Color(1, 1, 1, 0.6), 1.5)
	draw_circle(pts[12], 7.0, Color(WATER, 0.7))
