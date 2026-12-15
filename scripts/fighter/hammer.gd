extends Node2D
class_name Hammer
## Martellone (weapon card). Lives on the fighter, in one of her attack slots.
## Its attack button: a slow wind-up, then one heavy slam in front. A dash or roll cancels the wind-up.
## Lancio del martello (ability card): throws it straight ahead (ThrownHammer). Without Richiamo it lies
## where it stopped until the fighter walks over it; with Richiamo it flies back. While away, the slot does nothing.
## Terremoto (card): every slam and every thrown landing makes a QuakeRing, even on a miss.

signal slammed(hits: int)
signal thrown
signal caught

const PLACEHOLDER_WINDUP := 0.35          # s before the slam
const PLACEHOLDER_RECOVER := 0.2          # s after the slam before the next swing
const PLACEHOLDER_WINDUP_MOVE := 0.3      # speed while winding up
const PLACEHOLDER_DAMAGE := 3             # x fighter attack_damage
const PLACEHOLDER_RANGE := 96.0           # px, more than a snip
const PLACEHOLDER_ARC_DEG := 120.0
const PLACEHOLDER_THROW_DISTANCE := 380.0
const PLACEHOLDER_THROW_SPEED := 950.0
const PLACEHOLDER_THROW_DAMAGE := 3       # x fighter attack_damage, to each enemy on the path
const INK := Color(0.17, 0.29, 0.54)
const STEEL := Color(0.54, 0.58, 0.65)
const WOOD := Color(0.85, 0.64, 0.37)

enum State { READY, WINDUP, RECOVER, AWAY }

var state := State.READY
var quake := false                        # Terremoto
var flying: ThrownHammer                  # while AWAY
var _left := 0.0

func _fighter() -> Fighter:
	return get_parent() as Fighter

func _physics_process(delta: float) -> void:
	var f := _fighter()
	if f == null:
		return
	match state:
		State.WINDUP:
			if f.dead or f.is_dashing() or f.is_rolling():
				_set_state(State.READY)
			else:
				_left -= delta
				if _left <= 0.0:
					_slam()
		State.RECOVER:
			_left -= delta
			if _left <= 0.0:
				_set_state(State.READY)
		State.AWAY:
			if not is_instance_valid(flying):    # floor rebuilt under it: back in her hand
				catch()
	if is_queued_for_deletion():              # broke on this slam
		return
	if not f.dead:
		var swing_action := f.weapon_action("martellone")
		if swing_action != "" and Input.is_action_just_pressed(swing_action):
			swing()
		var throw_action := f.ability_action("lancio_martello")
		if throw_action != "" and Input.is_action_just_pressed(throw_action):
			throw()
	queue_redraw()

func _set_state(s: State) -> void:
	state = s
	var f := _fighter()
	if f:
		f.move_factor = PLACEHOLDER_WINDUP_MOVE if s == State.WINDUP else 1.0

## Starts the wind-up. False if the hammer is away, busy, or the fighter is busy.
func swing() -> bool:
	var f := _fighter()
	if state != State.READY or f.dead or f.is_dashing() or f.is_rolling() or f.is_attacking():
		return false
	_left = PLACEHOLDER_WINDUP
	_set_state(State.WINDUP)
	return true

func _slam() -> void:
	var f := _fighter()
	f.aim()
	var hits := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and e.has_method("take_damage") and _in_reach(e.global_position - f.global_position):
			e.take_damage(f.level_damage("martellone", f.attack_damage * PLACEHOLDER_DAMAGE * f.next_hit_multiplier))
			hits += 1
	if hits > 0 and f.next_hit_multiplier != 1:
		f.next_hit_multiplier = 1
	if quake:
		QuakeRing.spawn(f.get_parent(), f.global_position + f.facing * PLACEHOLDER_RANGE * 0.6, f)
	_left = PLACEHOLDER_RECOVER
	_set_state(State.RECOVER)
	slammed.emit(hits)
	if f.use_weapon("martellone"):
		_break()

## Durability ran out: the hammer is gone (Terremoto with it); Martellone must be played again.
func _break() -> void:
	var f := _fighter()
	if f:
		f.move_factor = 1.0
		f.card_levels.erase("terremoto")
	name = "BrokenHammer"     # free the name now, so a new Martellone can be played this same frame
	queue_free()

func _in_reach(to: Vector2) -> bool:
	var f := _fighter()
	return to.length() <= PLACEHOLDER_RANGE * f.reach_multiplier \
		and absf(f.facing.angle_to(to)) <= deg_to_rad(PLACEHOLDER_ARC_DEG) * 0.5

## Lancio del martello. False if the hammer is not in her hand.
func throw() -> bool:
	var f := _fighter()
	if state != State.READY or f.dead:
		return false
	f.aim()
	flying = ThrownHammer.new()
	flying.hammer = self
	flying.fighter = f
	flying.direction = f.facing
	# On the dungeon it lands on the current floor, so it goes away with it (and comes back to her hand).
	var dungeon := f.get_parent().get_node_or_null("Dungeon")
	var floor_view = dungeon.get("view") if dungeon else null
	(floor_view if floor_view is Node else f.get_parent()).add_child(flying)
	flying.global_position = f.global_position + f.facing * (Fighter.RADIUS + 8)
	_set_state(State.AWAY)
	thrown.emit()
	return true

## The hammer is back in her hand (picked up, flown back, or lost with the floor).
func catch() -> void:
	if is_instance_valid(flying):
		flying.queue_free()
	flying = null
	var was_away := state == State.AWAY
	_set_state(State.READY)
	if was_away:
		caught.emit()

func is_in_hand() -> bool:
	return state != State.AWAY

func _draw() -> void:
	if state == State.AWAY:
		return
	var f := _fighter()
	# Held beside her: raised behind during the wind-up, down in front after the slam.
	var side := 1.0 if f.facing.x >= 0.0 else -1.0
	var angle := -0.6 * side
	if state == State.WINDUP:
		angle = lerpf(-0.6, -2.4, 1.0 - _left / PLACEHOLDER_WINDUP) * side
	elif state == State.RECOVER:
		angle = f.facing.angle() + PI / 2
	draw_hammer(self, Vector2(10 * side, -Fighter.HERO_PIVOT), angle, 1.0)
	if state == State.RECOVER:
		var p := f.facing * PLACEHOLDER_RANGE * 0.6
		for i in 5:
			var d := Vector2.from_angle(TAU * i / 5.0 + 0.3)
			draw_line(p + d * 10, p + d * 22, INK, 2.0)

## Ballpoint hammer: wooden handle, steel head. `angle` 0 = handle pointing up from `at`.
static func draw_hammer(c: CanvasItem, at: Vector2, angle: float, size: float) -> void:
	var up := Vector2.UP.rotated(angle)
	var across := up.orthogonal()
	var tip := at + up * 34 * size
	c.draw_line(at, tip, WOOD, 5 * size)
	c.draw_line(at, tip, INK, 1.2)
	var head := PackedVector2Array([tip - across * 14 * size, tip + across * 14 * size,
		tip + across * 14 * size + up * 12 * size, tip - across * 14 * size + up * 12 * size])
	c.draw_colored_polygon(head, STEEL)
	head.append(head[0])
	c.draw_polyline(head, INK, 2.0)
