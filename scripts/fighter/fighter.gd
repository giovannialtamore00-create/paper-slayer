extends CharacterBody2D
class_name Fighter
## Player A: movement, scissor snip combo (snip, snip, spin cut) and dash. Art is still a placeholder.
## The fighter branch owns movement feel, attacks and art; the card branch calls the
## public API below (stats, heal, equip, abilities, teleport). Keep these names stable.
## Attacks hit nodes in group "enemies" with take_damage(amount). A dash cancels an attack.

signal health_changed(health: int, max_health: int)
signal died
signal equipped(slot: String, item_id: String)
signal ability_added(ability_id: String)
signal snipped(step: int, hits: int)      # step 1-2 = snip, 3 = spin cut
signal dashed(direction: Vector2)
signal rolled(direction: Vector2)
signal damaged(amount: int)               # health actually lost by a hit (after armor)
signal hit_blocked                         # Obiezione cancelled a hit

const PLACEHOLDER_MAX_HEALTH := 10
const PLACEHOLDER_MOVE_SPEED := 338.0
const PLACEHOLDER_ATTACK_DAMAGE := 1
const PLACEHOLDER_SNIP_RANGE := 72.0          # px from the fighter's centre
const PLACEHOLDER_SNIP_ARC_DEG := 110.0       # cone in front of the fighter
const PLACEHOLDER_SPIN_RADIUS := 84.0         # spin cut hits all around
const PLACEHOLDER_SNIP_TIME := 0.12           # s, a snip's swing (a press during it is buffered)
const PLACEHOLDER_SPIN_TIME := 0.22           # s, the spin cut's swing
const PLACEHOLDER_COMBO_WINDOW := 0.4         # s after a swing to press again and continue the combo
const PLACEHOLDER_ATTACK_MOVE_FACTOR := 0.35  # speed while swinging
const PLACEHOLDER_DASH_DISTANCE := 160.0      # px
const PLACEHOLDER_DASH_TIME := 0.14           # s
const PLACEHOLDER_DASH_COOLDOWN := 0.5        # s, counted from the dash start
const PLACEHOLDER_KNOCKBACK_DECAY := 8.0      # how fast a knockback dies out (1/s)
const PLACEHOLDER_ROLL_DISTANCE := 230.0      # px (Rotolata card)
const PLACEHOLDER_ROLL_TIME := 0.32           # s
const PLACEHOLDER_ROLL_DAMAGE := 2            # to each enemy rolled over
const LAYER_WALLS := 1                        # walls, columns, tombs, pedestals...
const LAYER_LOW := 2                          # low furniture (tables, desks, benches): a roll passes under
const COMBO_LENGTH := 3
const RADIUS := 18.0
const INK := Color(0.17, 0.29, 0.54)

var max_health: int = PLACEHOLDER_MAX_HEALTH
var health: int = PLACEHOLDER_MAX_HEALTH
var move_speed: float = PLACEHOLDER_MOVE_SPEED
var attack_damage: int = PLACEHOLDER_ATTACK_DAMAGE
var damage_reduction: int = 0            # subtracted from every hit taken
var equipment: Dictionary = {}           # slot -> item_id, e.g. "weapon" -> "gummy_sword"
var abilities: Array[String] = []
var facing := Vector2.RIGHT
var dead := false
var combo_step := 0          # last attack of the combo: 0 = none, 1-2 = snip, 3 = spin cut
var reach_multiplier := 1.0  # attack reach (Devastazione: hits pierce farther)
var block_hits := 0          # Obiezione: the next hits taken are cancelled
var next_hit_multiplier := 1 # Prova schiacciante: the next attack that lands deals this many times the damage

var _swing_left := 0.0
var _combo_left := 0.0
var _attack_buffered := false
var _dash_left := 0.0
var _dash_cooldown := 0.0
var _dash_dir := Vector2.RIGHT
var _dash_start := Vector2.INF   # INF = no dash trail pending
var _knockback := Vector2.ZERO
var _roll_left := 0.0
var _roll_dir := Vector2.RIGHT
var _roll_hit := {}              # enemies already hurt by this roll

func _ready() -> void:
	collision_mask = LAYER_WALLS | LAYER_LOW

func _physics_process(delta: float) -> void:
	if dead:
		velocity = Vector2.ZERO
		return
	_tick(delta)
	var dir := Input.get_vector("fighter_left", "fighter_right", "fighter_up", "fighter_down")
	if dir != Vector2.ZERO and not is_dashing():
		facing = dir.normalized()
	if Input.is_action_just_pressed("fighter_dash"):
		dash(dir)
	if Input.is_action_just_pressed("fighter_attack"):
		attack()
	if is_rolling():
		_roll_step(delta)
	elif is_dashing():
		# Last frame moves only the time left, so the dash covers exactly its distance.
		var step := minf(_dash_left, delta)
		velocity = _dash_dir * (PLACEHOLDER_DASH_DISTANCE / PLACEHOLDER_DASH_TIME) * (step / delta)
		_dash_left -= delta
	else:
		velocity = dir * move_speed * (PLACEHOLDER_ATTACK_MOVE_FACTOR if is_attacking() else 1.0)
	velocity += _knockback
	_knockback *= exp(-PLACEHOLDER_KNOCKBACK_DECAY * delta)
	if _knockback.length() < 5.0:
		_knockback = Vector2.ZERO
	move_and_slide()
	if _dash_left <= 0.0 and _dash_start != Vector2.INF:
		_spawn_trail(CutTrail.Kind.DASH, _dash_start, global_position)
		_dash_start = Vector2.INF
	queue_redraw()

func _tick(delta: float) -> void:
	_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
	if _swing_left > 0.0:
		_swing_left -= delta
		if _swing_left <= 0.0:
			_swing_left = 0.0
			if combo_step >= COMBO_LENGTH:
				combo_step = 0
			else:
				_combo_left = PLACEHOLDER_COMBO_WINDOW
	elif _combo_left > 0.0:
		_combo_left -= delta
		if _combo_left <= 0.0:
			combo_step = 0
	if _attack_buffered and not is_attacking() and not is_dashing() and not is_rolling():
		_attack_buffered = false
		attack()

func is_attacking() -> bool:
	return _swing_left > 0.0

func is_dashing() -> bool:
	return _dash_left > 0.0

func is_rolling() -> bool:
	return _roll_left > 0.0

## Roll (Rotolata card): longer than a dash, goes under low furniture and enemies, hurts each enemy
## it passes once. Walls, columns and tombs still stop it. If it ends on top of a table it keeps
## rolling until clear. False while dashing, rolling or dead.
func roll(direction := Vector2.ZERO) -> bool:
	if dead or is_dashing() or is_rolling():
		return false
	_swing_left = 0.0
	_combo_left = 0.0
	combo_step = 0
	_attack_buffered = false
	_roll_dir = direction.normalized() if direction != Vector2.ZERO else facing
	facing = _roll_dir
	_roll_left = PLACEHOLDER_ROLL_TIME
	_roll_hit = {}
	collision_mask = LAYER_WALLS
	rolled.emit(_roll_dir)
	return true

func _roll_step(delta: float) -> void:
	velocity = _roll_dir * (PLACEHOLDER_ROLL_DISTANCE / PLACEHOLDER_ROLL_TIME)
	_roll_left -= delta
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and e.has_method("take_damage") and not _roll_hit.has(e) \
				and e.global_position.distance_to(global_position) <= RADIUS + 22.0:
			_roll_hit[e] = true
			e.take_damage(PLACEHOLDER_ROLL_DAMAGE)
	if _roll_left <= 0.0:
		if _over_low_furniture():
			_roll_left = 0.02           # still on a table: roll on a little
		else:
			_roll_left = 0.0
			collision_mask = LAYER_WALLS | LAYER_LOW

func _over_low_furniture() -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = RADIUS
	q.shape = c
	q.transform = global_transform
	q.collision_mask = LAYER_LOW
	return not get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()

## Next hit of the combo: snip, snip, spin cut. Pressed mid-swing or mid-dash, it waits for the end.
func attack() -> void:
	if dead:
		return
	if is_attacking() or is_dashing() or is_rolling():
		_attack_buffered = true
		return
	combo_step = combo_step + 1 if _combo_left > 0.0 else 1
	_combo_left = 0.0
	var spin := combo_step == COMBO_LENGTH
	_swing_left = PLACEHOLDER_SPIN_TIME if spin else PLACEHOLDER_SNIP_TIME
	var hits := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and e.has_method("take_damage") and _in_reach(e.global_position - global_position, spin):
			e.take_damage(attack_damage * next_hit_multiplier)
			hits += 1
	if hits > 0 and next_hit_multiplier != 1:
		next_hit_multiplier = 1
	_spawn_trail(CutTrail.Kind.SPIN if spin else CutTrail.Kind.SNIP, global_position, global_position + facing, combo_step)
	snipped.emit(combo_step, hits)

func _in_reach(to: Vector2, spin: bool) -> bool:
	if spin:
		return to.length() <= PLACEHOLDER_SPIN_RADIUS * reach_multiplier
	return to.length() <= PLACEHOLDER_SNIP_RANGE * reach_multiplier and absf(facing.angle_to(to)) <= deg_to_rad(PLACEHOLDER_SNIP_ARC_DEG) * 0.5

## Quick burst in `direction` (facing if zero). Cancels any attack. Stops at walls. False if on cooldown.
func dash(direction := Vector2.ZERO) -> bool:
	if dead or is_dashing() or is_rolling() or _dash_cooldown > 0.0:
		return false
	_swing_left = 0.0
	_combo_left = 0.0
	combo_step = 0
	_attack_buffered = false
	_dash_dir = direction.normalized() if direction != Vector2.ZERO else facing
	facing = _dash_dir
	_dash_left = PLACEHOLDER_DASH_TIME
	_dash_cooldown = PLACEHOLDER_DASH_COOLDOWN
	_dash_start = global_position
	dashed.emit(_dash_dir)
	return true

func _spawn_trail(kind: CutTrail.Kind, from: Vector2, to: Vector2, step := 0) -> void:
	var t := CutTrail.new()
	t.setup(kind, from, to, step)
	add_child(t)

func _draw() -> void:
	# Placeholder doodle: ink circle with a facing tick (open scissors while swinging).
	if is_dashing():
		for i in 3:
			var side := _dash_dir.orthogonal() * (i - 1) * 9.0
			draw_line(side - _dash_dir * (RADIUS + 6), side - _dash_dir * (RADIUS + 30), INK, 2.0)
	draw_circle(Vector2.ZERO, RADIUS, Color(1, 1, 1))
	draw_arc(Vector2.ZERO, RADIUS, 0, TAU, 32, INK, 3.0)
	if block_hits > 0:
		# Obiezione: a raised hand-shield ring around the fighter.
		draw_arc(Vector2.ZERO, RADIUS + 7, 0, TAU, 32, Color(0.85, 0.28, 0.23), 2.5)
	if next_hit_multiplier > 1:
		# Prova schiacciante: an orange spark on the facing tick.
		draw_circle(facing * (RADIUS + 12), 5, Color(0.91, 0.45, 0.12))
	if is_rolling():
		# Rolling: a tumbling spiral inside the body.
		var a := _roll_left * 40.0
		draw_arc(Vector2.ZERO, RADIUS * 0.6, a, a + PI * 1.4, 16, INK, 2.5)
		draw_arc(Vector2.ZERO, RADIUS * 0.25, a + PI, a + PI * 2.2, 10, INK, 2.0)
	if is_attacking():
		var open := facing.rotated(0.35) * (RADIUS + 14)
		draw_line(Vector2.ZERO, open, INK, 3.0)
		draw_line(Vector2.ZERO, facing.rotated(-0.35) * (RADIUS + 14), INK, 3.0)
	else:
		draw_line(Vector2.ZERO, facing * (RADIUS + 8), INK, 3.0)

func take_damage(amount: int) -> void:
	if dead:
		return
	if block_hits > 0:
		block_hits -= 1
		hit_blocked.emit()
		queue_redraw()
		return
	var final_amount := maxi(amount - damage_reduction, 0)
	health = maxi(health - final_amount, 0)
	health_changed.emit(health, max_health)
	if final_amount > 0:
		damaged.emit(final_amount)
	if health == 0:
		dead = true
		died.emit()

## Shoved away at `impulse` px/s, dying out quickly (mob hits). Walls stop it.
func knockback(impulse: Vector2) -> void:
	if not dead:
		_knockback += impulse

## Moved by `offset` right now, stopping at walls (pulls like the Paper Hole's suction).
func push(offset: Vector2) -> void:
	if not dead:
		move_and_collide(offset)

## Back on its feet with full health (after dying).
func revive() -> void:
	dead = false
	_knockback = Vector2.ZERO
	_swing_left = 0.0
	_combo_left = 0.0
	combo_step = 0
	_attack_buffered = false
	heal_full()

func heal_full() -> void:
	health = max_health
	health_changed.emit(health, max_health)

func equip(slot: String, item_id: String) -> void:
	equipment[slot] = item_id
	equipped.emit(slot, item_id)

func add_ability(ability_id: String) -> void:
	if ability_id not in abilities:
		abilities.append(ability_id)
		ability_added.emit(ability_id)

func teleport_to(world_pos: Vector2) -> void:
	global_position = world_pos
	velocity = Vector2.ZERO
	_dash_left = 0.0
	_dash_start = Vector2.INF
	_roll_left = 0.0
	collision_mask = LAYER_WALLS | LAYER_LOW
