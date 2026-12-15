extends CharacterBody2D
class_name Fighter
## Player A: movement, scissor snip combo (snip, snip, spin cut) and dash. Art = the author's hero
## sketch V1 Pigtails baked into frames (tools/bake_hero.sh).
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
signal element_hit(element: String)       # a fire / ice hit landed (Player B's hand burns / a card freezes)

const PLACEHOLDER_MAX_HEALTH := 10
const PLACEHOLDER_MOVE_SPEED := 338.0
const PLACEHOLDER_ATTACK_DAMAGE := 1
const PLACEHOLDER_SCISSOR_DAMAGE := 1        # x attack_damage, scissors only (snip and spin)
const PLACEHOLDER_SNIP_RANGE := 54.0          # px from the fighter's centre
const PLACEHOLDER_SNIP_ARC_DEG := 110.0       # cone in front of the fighter
const SNIP_TARGET_RADIUS := 14.0              # a mob's body (mob.gd): touching the cone counts as a hit
const PLACEHOLDER_SPIN_RADIUS := 84.0         # spin cut hits all around
const PLACEHOLDER_COMBO_SPEED := 1.2          # scissor combo speed (1.2 = 20% faster swings and cooldown)
const PLACEHOLDER_SNIP_TIME := 0.12 / PLACEHOLDER_COMBO_SPEED   # s, a snip's swing (a press during it is buffered)
const PLACEHOLDER_SPIN_TIME := 0.22 / PLACEHOLDER_COMBO_SPEED   # s, the spin cut's swing
const PLACEHOLDER_COMBO_WINDOW := 0.4         # s after a swing to press again and continue the combo
const PLACEHOLDER_COMBO_COOLDOWN := 0.6 / PLACEHOLDER_COMBO_SPEED   # s after a combo ends (spin cut done or window missed): Square ignored
const PLACEHOLDER_COMBO_MANA := 1             # a full combo (the spin cut) costs this much mana
const PLACEHOLDER_ATTACK_MOVE_FACTOR := 0.35  # speed while swinging
const PLACEHOLDER_SNIP_LUNGE := 14.0          # px forward on each snip (lunge, eases out)
const PLACEHOLDER_SPIN_LUNGE := 24.0          # px forward on the spin cut
const PLACEHOLDER_LUNGE_TIME := 0.08          # s the lunge lasts
const PLACEHOLDER_DASH_DISTANCE := 160.0      # px
const PLACEHOLDER_DASH_TIME := 0.14           # s
const PLACEHOLDER_DASH_COOLDOWN := 0.5        # s, counted from the dash start
const PLACEHOLDER_DASH_BUFFER := 0.2          # s a dash pressed too early (cooldown, mid-dash/roll) waits to come out
const PLACEHOLDER_ACCEL_TIME := 0.07          # s from standing to full walking speed
const PLACEHOLDER_STOP_TIME := 0.05           # s from full speed to standing
const PLACEHOLDER_KNOCKBACK_DECAY := 8.0      # how fast a knockback dies out (1/s)
const PLACEHOLDER_ROLL_DISTANCE := 230.0      # px (Rotolata card)
const PLACEHOLDER_ROLL_TIME := 0.32           # s
const PLACEHOLDER_ROLL_DAMAGE := 2            # to each enemy rolled over
const LAYER_WALLS := 1                        # walls, columns, tombs, pedestals...
const LAYER_LOW := 2                          # low furniture (tables, desks, benches): a roll passes under
const COMBO_LENGTH := 3
const RADIUS := 18.0
const INK := Color(0.17, 0.29, 0.54)
const HERO := "pigtails"                      # hero sketch shown (assets/hero/<HERO>/)
const PLACEHOLDER_HERO_SCALE := 0.66          # baked frames are half the sketch's size; mobs use ~0.6-0.66
const HERO_PIVOT := 30.0                      # px above the feet: she rolls / spins around this point

var max_health: int = PLACEHOLDER_MAX_HEALTH
var health: int = PLACEHOLDER_MAX_HEALTH
var move_speed: float = PLACEHOLDER_MOVE_SPEED
var attack_damage: int = PLACEHOLDER_ATTACK_DAMAGE
var damage_reduction: int = 0            # subtracted from every hit taken
var equipment: Dictionary = {}           # slot -> item_id, e.g. "weapon" -> "gummy_sword"
var abilities: Array[String] = []
## Basic attacks: 3 weapon slots on Square / Triangle / Circle. Slot 1 = scissors; weapon cards fill the next free one.
var weapons: Array[String] = ["scissors", "", ""]
## Ability buttons L2 / R2 / L1 / R1: ability cards fill the next free one ("" = free).
var ability_buttons: Array[String] = ["", "", "", ""]
var passive_slots := 1                   # passives: 1 slot by default, up to 3
var passives: Array[String] = []
var move_factor := 1.0                   # speed multiplier set by a weapon (hammer wind-up)
var facing := Vector2.RIGHT
var dead := false
var combo_step := 0          # last attack of the combo: 0 = none, 1-2 = snip, 3 = spin cut
var reach_multiplier := 1.0  # attack reach (Devastazione: hits pierce farther)
var block_hits := 0          # Obiezione: the next hits taken are cancelled
var next_hit_multiplier := 1 # Prova schiacciante: the next attack that lands deals this many times the damage
var free_combos := false     # Devastazione: the spin cut costs no mana
## Card levels: playing a card again while its weapon / ability / passive / timed effect is on raises its level.
## Each level above 1 adds PLACEHOLDER_LEVEL_DAMAGE to that card's damage (rounded up). card id -> level.
var card_levels: Dictionary = {}
const PLACEHOLDER_LEVEL_DAMAGE := 0.2
## Weapon durability (PAPER_SLAYER_BALANCE.md): each attack with a card weapon uses 1; at 0 it breaks, its slot empties
## and its level is lost (the card must be played again). Scissors never break. weapon id -> uses left.
const PLACEHOLDER_WEAPON_DURABILITY := 10
const UNBREAKABLE := ["scissors"]
const WEAPON_CARD := {"martellone": "martellone", "palline": "palline_carta"}   # weapon id -> its card (levels)
var weapon_uses: Dictionary = {}
signal weapon_broke(weapon_id: String)

var _swing_left := 0.0
var _combo_left := 0.0
var _combo_cooldown := 0.0
var _attack_buffered := false
var _lunge_left := 0.0           # s left of the attack lunge (cancelled by dash, roll, death)
var _lunge_dist := 0.0
var _dash_left := 0.0
var _dash_cooldown := 0.0
var _dash_dir := Vector2.RIGHT
var _dash_start := Vector2.INF   # INF = no dash trail pending
var _knockback := Vector2.ZERO
var _roll_left := 0.0
var _roll_dir := Vector2.RIGHT
var _roll_hit := {}              # enemies already hurt by this roll
var body: Node2D                 # mirrored / turned holder of the hero sprite
var sprite: Sprite2D
var hero_anim := "idle"          # frame set shown: idle, walk, attack
var _hero_frames := {}           # set id -> {frames, anchor, fps}
var _anim_t := 0.0
var _mouse_attack_held := false  # left click is holding attack slot 1
var _dash_buffer := 0.0          # s left of a buffered dash press
var _walk := Vector2.ZERO        # walking velocity (eases toward the stick: quick start / stop)
var _snap_walk := false          # just out of a dash / roll: no easing on the first walking frame
## Keyboard + mouse: swings, hammer slams / throws and paper ball shots face the cursor. On with any
## mouse input, off with any pad input.
var aim_with_mouse := false

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		aim_with_mouse = true
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		aim_with_mouse = false

## Turns her toward the mouse cursor (only with keyboard + mouse). Called as an attack starts.
func aim() -> void:
	if not aim_with_mouse or not is_inside_tree():
		return
	var to := get_global_mouse_position() - global_position
	if to.length() > 4.0:
		facing = to.normalized()

## Left click = attack slot 1. Read here (not in the input map) because the card hand
## sits later in the scene tree, gets clicks first and marks the ones it uses as handled.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not _mouse_attack_held:
			_mouse_attack_held = true
			Input.action_press("fighter_attack_1")
		elif not event.pressed and _mouse_attack_held:
			_mouse_attack_held = false
			Input.action_release("fighter_attack_1")

func _ready() -> void:
	collision_mask = LAYER_WALLS | LAYER_LOW
	body = Node2D.new()
	body.position = Vector2(0, -HERO_PIVOT)
	body.scale = Vector2.ONE * PLACEHOLDER_HERO_SCALE
	body.show_behind_parent = true       # card markers (_draw) stay visible on top of her
	add_child(body)
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.position = Vector2(0, HERO_PIVOT / PLACEHOLDER_HERO_SCALE)   # feet back on the fighter's position
	body.add_child(sprite)
	for set_id in ["idle", "walk", "attack"]:
		_hero_frames[set_id] = _load_hero_set(set_id)
	_show_hero(0.0)

## One baked frame set of the hero sketch (tools/bake_hero.sh): {frames, anchor, fps}.
func _load_hero_set(set_id: String) -> Dictionary:
	var dir := "res://assets/hero/%s/%s/" % [HERO, set_id]
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "meta.json"))
	var frames: Array[Texture2D] = []
	for i in int(meta.frames):
		frames.append(load(dir + "frame_%02d.png" % i))
	return {"frames": frames, "anchor": Vector2(meta.anchor[0], meta.anchor[1]), "fps": float(meta.fps)}

## Picks the hero frame for the current state: attack (over one swing), walk, or idle. The sketch
## faces right; she is mirrored when facing left. Rolling tumbles her, the spin cut turns her once.
func _show_hero(delta: float) -> void:
	_anim_t += delta
	var set_id := "idle"
	if is_attacking():
		set_id = "attack"
	elif velocity.length() > 10.0 and not is_dashing() and not is_rolling():
		set_id = "walk"
	var s: Dictionary = _hero_frames[set_id]
	var n: int = s.frames.size()
	var frame := int(_anim_t * s.fps) % n
	var spin := is_attacking() and combo_step == COMBO_LENGTH
	var swing_done := 0.0
	if is_attacking():
		swing_done = 1.0 - _swing_left / (PLACEHOLDER_SPIN_TIME if spin else PLACEHOLDER_SNIP_TIME)
		frame = clampi(int(swing_done * n), 0, n - 1)
	hero_anim = set_id
	sprite.texture = s.frames[frame]
	sprite.offset = -s.anchor
	if absf(facing.x) > 0.1:
		body.scale.x = absf(body.scale.x) * signf(facing.x)
	if is_rolling():
		body.rotation = _roll_left * 40.0
	elif spin:
		body.rotation = swing_done * TAU * signf(body.scale.x)
	else:
		body.rotation = 0.0

func _physics_process(delta: float) -> void:
	if dead:
		velocity = Vector2.ZERO
		return
	_tick(delta)
	var dir := Input.get_vector("fighter_left", "fighter_right", "fighter_up", "fighter_down")
	# With mouse aim she keeps facing the cursor through a swing (walking does not turn her mid-swing).
	if dir != Vector2.ZERO and not is_dashing() and not (aim_with_mouse and is_attacking()):
		facing = dir.normalized()
	if Input.is_action_just_pressed("fighter_dash") and not dash(dir):
		_dash_buffer = PLACEHOLDER_DASH_BUFFER
	elif _dash_buffer > 0.0 and dash(dir):
		pass                                 # buffered dash came out
	var scissors := weapon_action("scissors")
	if scissors != "" and Input.is_action_just_pressed(scissors):
		attack()
	if is_rolling():
		_roll_step(delta)
	elif is_dashing():
		# Last frame moves only the time left, so the dash covers exactly its distance.
		var step := minf(_dash_left, delta)
		velocity = _dash_dir * (PLACEHOLDER_DASH_DISTANCE / PLACEHOLDER_DASH_TIME) * (step / delta)
		_dash_left -= delta
	else:
		var target := dir * move_speed * move_factor * (PLACEHOLDER_ATTACK_MOVE_FACTOR if is_attacking() else 1.0)
		var rate := move_speed / (PLACEHOLDER_ACCEL_TIME if target != Vector2.ZERO else PLACEHOLDER_STOP_TIME)
		_walk = target if _snap_walk else _walk.move_toward(target, rate * delta)
		_snap_walk = false
		velocity = _walk
		if _lunge_left > 0.0:
			# Speed falls linearly to 0 over the lunge, so it covers _lunge_dist (fast start, eases out).
			var t := minf(_lunge_left, delta)
			var mid := _lunge_left - t * 0.5
			velocity += facing * (2.0 * _lunge_dist / PLACEHOLDER_LUNGE_TIME) * (mid / PLACEHOLDER_LUNGE_TIME) * (t / delta)
			_lunge_left -= delta
	velocity += _knockback
	_knockback *= exp(-PLACEHOLDER_KNOCKBACK_DECAY * delta)
	if _knockback.length() < 5.0:
		_knockback = Vector2.ZERO
	move_and_slide()
	if _dash_left <= 0.0 and _dash_start != Vector2.INF:
		_spawn_trail(CutTrail.Kind.DASH, _dash_start, global_position)
		_dash_start = Vector2.INF
	_show_hero(delta)
	queue_redraw()

func _tick(delta: float) -> void:
	_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
	_dash_buffer = maxf(_dash_buffer - delta, 0.0)
	_combo_cooldown = maxf(_combo_cooldown - delta, 0.0)
	if _swing_left > 0.0:
		_swing_left -= delta
		if _swing_left <= 0.0:
			_swing_left = 0.0
			if combo_step >= COMBO_LENGTH:
				_end_combo()
			else:
				_combo_left = PLACEHOLDER_COMBO_WINDOW
	elif _combo_left > 0.0:
		_combo_left -= delta
		if _combo_left <= 0.0:
			_end_combo()
	if _attack_buffered and not is_attacking() and not is_dashing() and not is_rolling():
		_attack_buffered = false
		attack()

func is_attacking() -> bool:
	return _swing_left > 0.0

## Seconds left before Square starts a new combo (0 = ready).
func combo_cooldown_left() -> float:
	return _combo_cooldown

func _end_combo() -> void:
	combo_step = 0
	_combo_left = 0.0
	_attack_buffered = false
	_combo_cooldown = PLACEHOLDER_COMBO_COOLDOWN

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
	_lunge_left = 0.0
	_swing_left = 0.0
	_combo_left = 0.0
	combo_step = 0
	_attack_buffered = false
	_roll_dir = direction.normalized() if direction != Vector2.ZERO else facing
	facing = _roll_dir
	_snap_walk = true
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
			e.take_damage(level_damage("rotolata", PLACEHOLDER_ROLL_DAMAGE))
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
## Ignored during the combo cooldown. The spin cut costs mana (free with `free_combos`); without it
## the combo just ends.
func attack() -> void:
	if dead or _combo_cooldown > 0.0:
		return
	if is_attacking() or is_dashing() or is_rolling():
		_attack_buffered = true
		return
	var step := combo_step + 1 if _combo_left > 0.0 else 1
	if step == COMBO_LENGTH and not free_combos and not get_node("/root/Game").spend_mana(PLACEHOLDER_COMBO_MANA):
		_end_combo()
		return
	combo_step = step
	_combo_left = 0.0
	aim()
	var spin := combo_step == COMBO_LENGTH
	_swing_left = PLACEHOLDER_SPIN_TIME if spin else PLACEHOLDER_SNIP_TIME
	var hits := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and e.has_method("take_damage") and _in_reach(e.global_position - global_position, spin):
			e.take_damage(level_damage("devastazione", attack_damage * PLACEHOLDER_SCISSOR_DAMAGE * next_hit_multiplier))
			hits += 1
	if hits > 0 and next_hit_multiplier != 1:
		next_hit_multiplier = 1
	_start_lunge(PLACEHOLDER_SPIN_LUNGE if spin else PLACEHOLDER_SNIP_LUNGE)
	_spawn_trail(CutTrail.Kind.SPIN if spin else CutTrail.Kind.SNIP, global_position, global_position + facing, combo_step)
	snipped.emit(combo_step, hits)

func _in_reach(to: Vector2, spin: bool) -> bool:
	if spin:
		return to.length() <= PLACEHOLDER_SPIN_RADIUS * reach_multiplier
	var d := to.length()
	if d > PLACEHOLDER_SNIP_RANGE * reach_multiplier:
		return false
	if d <= SNIP_TARGET_RADIUS:
		return true                      # on top of the fighter
	# The cone is thin near the fighter: widen it by the mob's body so anything the slash covers is hit.
	var half := deg_to_rad(PLACEHOLDER_SNIP_ARC_DEG) * 0.5 + asin(SNIP_TARGET_RADIUS / d)
	return absf(facing.angle_to(to)) <= half

## Small step forward with a swing (like Cult of the Lamb / Hades). Stops short of the nearest enemy
## in front, so she never walks into it; walls stop it through move_and_slide.
func _start_lunge(dist: float) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e is Node2D:
			continue
		var to: Vector2 = e.global_position - global_position
		var ahead := to.dot(facing)
		if ahead > 0.0 and absf(facing.cross(to)) < RADIUS + SNIP_TARGET_RADIUS:
			dist = minf(dist, maxf(ahead - RADIUS - SNIP_TARGET_RADIUS, 0.0))
	_lunge_dist = dist
	_lunge_left = PLACEHOLDER_LUNGE_TIME if dist > 0.0 else 0.0

## Quick burst in `direction` (facing if zero). Cancels any attack. Stops at walls. False if on cooldown.
func dash(direction := Vector2.ZERO) -> bool:
	if dead or is_dashing() or is_rolling() or _dash_cooldown > 0.0:
		return false
	_lunge_left = 0.0
	_swing_left = 0.0
	_combo_left = 0.0
	combo_step = 0
	_attack_buffered = false
	_dash_buffer = 0.0
	_dash_dir = direction.normalized() if direction != Vector2.ZERO else facing
	facing = _dash_dir
	_snap_walk = true                    # out of the dash: straight at walking speed if the stick is held, else stopped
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
	# Drawn over the hero sprite (its holder is set to show behind this node).
	var mid := Vector2(0, -HERO_PIVOT)
	# Speed lines behind a dash.
	if is_dashing():
		for i in 3:
			var side := _dash_dir.orthogonal() * (i - 1) * 9.0 + mid
			draw_line(side - _dash_dir * (RADIUS + 6), side - _dash_dir * (RADIUS + 30), INK, 2.0)
	if block_hits > 0:
		# Obiezione: a raised hand-shield ring around the fighter.
		draw_arc(mid, HERO_PIVOT + 10, 0, TAU, 32, Color(0.85, 0.28, 0.23), 2.5)
	if next_hit_multiplier > 1:
		# Prova schiacciante: an orange spark in front of her.
		draw_circle(mid + facing * (RADIUS + 12), 5, Color(0.91, 0.45, 0.12))
	# Weapon durability: one row of pen ticks under her feet per breakable weapon (slot order), one tick per use left.
	var row := 0
	for w in weapons:
		if not weapon_uses.has(w):
			continue
		var y := RADIUS + 8.0 + row * 6.0
		var n: int = weapon_uses[w]
		var shown := mini(n, 20)
		var x0 := -shown * 2.0
		for k in shown:
			draw_line(Vector2(x0 + k * 4.0, y), Vector2(x0 + k * 4.0, y + 4.0), INK, 1.5)
		row += 1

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

## A fire / ice hit: damage as usual, then `element_hit` if the hit wasn't blocked (armor doesn't stop it).
func take_element_hit(amount: int, element: String) -> void:
	if dead:
		return
	var blocked := block_hits > 0
	take_damage(amount)
	if not blocked and element != "":
		element_hit.emit(element)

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
	_walk = Vector2.ZERO
	_dash_buffer = 0.0
	_lunge_left = 0.0
	_swing_left = 0.0
	_combo_left = 0.0
	_combo_cooldown = 0.0
	combo_step = 0
	_attack_buffered = false
	heal_full()

## Gains `amount` health, up to max_health (nothing when dead).
func heal(amount: int) -> void:
	if dead or amount <= 0:
		return
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)

func heal_full() -> void:
	health = max_health
	health_changed.emit(health, max_health)

func equip(slot: String, item_id: String) -> void:
	equipment[slot] = item_id
	equipped.emit(slot, item_id)

## Also puts it on the next free ability button (if one is free).
func add_ability(ability_id: String) -> void:
	if ability_id not in abilities:
		abilities.append(ability_id)
		var free := ability_buttons.find("")
		if free >= 0:
			ability_buttons[free] = ability_id
		ability_added.emit(ability_id)

## Puts a weapon in the next free attack slot. False if it is already there or all 3 are full.
func equip_weapon(weapon_id: String) -> bool:
	var free := weapons.find("")
	if weapon_id in weapons or free < 0:
		return false
	weapons[free] = weapon_id
	if weapon_id not in UNBREAKABLE:
		weapon_uses[weapon_id] = PLACEHOLDER_WEAPON_DURABILITY
	equipped.emit("attack_%d" % (free + 1), weapon_id)
	queue_redraw()
	return true

## A duplicate weapon card: one more full durability on top of the uses left.
func add_weapon_uses(weapon_id: String, uses: int = PLACEHOLDER_WEAPON_DURABILITY) -> void:
	if weapon_uses.has(weapon_id):
		weapon_uses[weapon_id] += uses
		queue_redraw()

## Spends 1 use of a weapon (one attack). True if that was its last: it broke, its slot is empty again.
func use_weapon(weapon_id: String) -> bool:
	if not weapon_uses.has(weapon_id):
		return false
	weapon_uses[weapon_id] -= 1
	queue_redraw()
	if weapon_uses[weapon_id] > 0:
		return false
	weapon_uses.erase(weapon_id)
	var i := weapons.find(weapon_id)
	if i >= 0:
		weapons[i] = ""
	card_levels.erase(WEAPON_CARD.get(weapon_id, weapon_id))
	weapon_broke.emit(weapon_id)
	return true

## Input action of the attack slot holding this weapon, or "" if not equipped.
func weapon_action(weapon_id: String) -> String:
	var i := weapons.find(weapon_id)
	return "fighter_attack_%d" % (i + 1) if i >= 0 else ""

## Input action of the ability button holding this ability, or "" if it has none.
func ability_action(ability_id: String) -> String:
	var i := ability_buttons.find(ability_id)
	return "fighter_ability_%d" % (i + 1) if i >= 0 else ""

## Switches a passive on (B plays the card, the fighter uses it). False if already on or no free slot.
func add_passive(passive_id: String) -> bool:
	if passive_id in passives or passives.size() >= passive_slots:
		return false
	passives.append(passive_id)
	return true

## Raises a card's level by 1 (first play = level 1). Returns the new level.
func level_up(card_id: String) -> int:
	card_levels[card_id] = card_levels.get(card_id, 0) + 1
	return card_levels[card_id]

func card_level(card_id: String) -> int:
	return card_levels.get(card_id, 0)

## `base` damage with the card's level bonus: +20% per level above 1, rounded up (damage is whole numbers).
func level_damage(card_id: String, base: int) -> int:
	var extra := maxi(card_level(card_id) - 1, 0)
	if extra == 0:
		return base
	return ceili(base * (1.0 + PLACEHOLDER_LEVEL_DAMAGE * extra) - 0.0001)

func teleport_to(world_pos: Vector2) -> void:
	global_position = world_pos
	velocity = Vector2.ZERO
	_dash_left = 0.0
	_dash_start = Vector2.INF
	_roll_left = 0.0
	collision_mask = LAYER_WALLS | LAYER_LOW
