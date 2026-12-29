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
signal shield_broken                       # the Shield pool ran out
signal rage_ended
signal used_up(ability_id: String)         # an ability / passive with a use count is gone
signal killed(enemy: Node)                 # an enemy she hit died (not card kills: Pioggia graffette, Sentenza)

const PLACEHOLDER_MAX_HEALTH := 10
const PLACEHOLDER_MOVE_SPEED := 338.0
const PLACEHOLDER_ATTACK_DAMAGE := 1
const PLACEHOLDER_SCISSOR_DAMAGE := 1.0       # x attack_damage, scissors only (snip and spin)
const PLACEHOLDER_SNIP_RANGE := 54.0          # px from the fighter's centre
const PLACEHOLDER_SNIP_ARC_DEG := 110.0       # cone in front of the fighter
const SNIP_TARGET_RADIUS := 14.0              # a mob's body (mob.gd): touching the cone counts as a hit
const PLACEHOLDER_SPIN_RADIUS := 84.0         # spin cut hits all around
const PLACEHOLDER_COMBO_SPEED := 1.2          # scissor combo speed (1.2 = 20% faster swings and cooldown)
const PLACEHOLDER_SNIP_TIME := 0.12 / PLACEHOLDER_COMBO_SPEED   # s, a snip's swing (a press during it is buffered)
const PLACEHOLDER_SPIN_TIME := 0.22 / PLACEHOLDER_COMBO_SPEED   # s, the spin cut's swing
const PLACEHOLDER_COMBO_WINDOW := 0.4         # s after a swing to press again and continue the combo
const PLACEHOLDER_COMBO_COOLDOWN := 0.6 / PLACEHOLDER_COMBO_SPEED   # s after a combo ends (spin cut done or window missed): Square ignored
const PLACEHOLDER_ACTION_MANA := 1.0          # every dodge (dash, roll, balloon) costs this (BALANCE §3)
const PLACEHOLDER_HIT_MANA := 0.5             # every attack swing / shot costs this (B5: 50% less than B1)
const PLACEHOLDER_HEAVY_MANA := 1.5           # hammer (slam, throw), rubber sword and shovel swings (author 2026-12-28)
const PLACEHOLDER_STREAM_MANA := 0.75         # every tick of the water pistol (author 2026-12-28)
const PLACEHOLDER_SHIELD_POOL := 10           # hits the Shield card softens (BALANCE §2)
const PLACEHOLDER_SHIELD_BLOCK := 1           # damage taken off each of those hits
const PLACEHOLDER_RAGE_IDLE_END := 5.0        # s without fighting: Rage ends (author to set)
const PLACEHOLDER_RAGE_TIME := 20.0           # s in total: Rage ends (author to set)
const WEAPON_NODES := {"martellone": "Hammer", "palline": "PaperBallGun", "paletta": "SandShovel",
	"pistola_acqua": "WaterPistol", "spada_gomma": "RubberSword"}
const ABILITY_NODES := {"palla_ombra": "PallaOmbra", "rotolata": "Rotolata", "palloncino": "Balloon"}
const PLACEHOLDER_SPIN_MANA := 1.0            # the combo's last hit (spin cut) costs this instead (author 2026-11-08: 2; B5 halves it)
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
const LAYER_TALL := 4                         # walls and tall furniture (shelves, columns...): stop shots and sight
const LAYER_LOW := 2                          # low furniture (tables, desks, benches): a roll passes under
const COMBO_LENGTH := 3
const RADIUS := 18.0
const INK := Color(0.17, 0.29, 0.54)
const HERO := "pigtails"                      # hero sketch shown (assets/hero/<HERO>/)
const HEROES := {1: "pigtails", 2: "bimba", 3: "bimba"}   # hero sketch of each act (set_act; Act III not designed)
const BASIC_WEAPONS := {1: "scissors", 2: "pastellone", 3: "pastellone"}   # the act's own weapon (Forbici card), same combo
const PLACEHOLDER_CRAYON_DAMAGE := 1.2         # Pastellone base damage (scissors: PLACEHOLDER_ATTACK_DAMAGE); buffs add on top
const PLACEHOLDER_CRAYON_PUSH := 40.0         # px every enemy a Pastellone swing hits is shoved away (scissors: none)
const PLACEHOLDER_FLOAT_HEIGHT := 16.0        # px she hangs over the floor under the Palloncino
const PLACEHOLDER_SLAP_DAMAGE := 1            # bare hands (slot 1 stolen by the Baule Mio-Mio): one weak hit, no combo, no buffs
const PLACEHOLDER_HERO_SCALE := 0.66          # baked frames are half the sketch's size; mobs use ~0.6-0.66
const HERO_PIVOT := 30.0                      # px above the feet: she rolls / spins around this point

var max_health: int = PLACEHOLDER_MAX_HEALTH
var health: int = PLACEHOLDER_MAX_HEALTH
var move_speed: float = PLACEHOLDER_MOVE_SPEED
var attack_damage: int = PLACEHOLDER_ATTACK_DAMAGE
var damage_reduction: int = 0            # subtracted from every hit taken
var equipment: Dictionary = {}           # slot -> item_id, e.g. "weapon" -> "gummy_sword"
var abilities: Array[String] = []
## The one weapon in her hand (Square / left click). "" = bare hands: the Baule Mio-Mio took all she had.
var weapon := "scissors"
## Her other weapons, on her back. Weapon cards and Cambio arma swap them with the one in her hand.
var backpack: Array[String] = []
## Ability buttons L2 / R2 / L1 / R1: ability cards fill the next free one ("" = free).
var ability_buttons: Array[String] = ["", "", "", ""]
var passive_slots := 1                   # passives: 1 slot by default, up to 3
var passives: Array[String] = []
var move_factor := 1.0                   # speed multiplier set by a weapon (hammer wind-up)
var ground_factor := 1.0                 # walking speed multiplier set by the floor (sand); dash and roll ignore it
var glue_factor := 1.0                   # set by the floor (glue puddles): below 1 = stuck, slow walk and no dash
var silenced := false                    # trapped in a soap bubble: no weapon or ability button works
var slippery := false                    # set by the floor (puddles): she slides a bit after she stops walking
var floating := false                    # Palloncino: over the floor (no sand, puddles, glue, slime, ground hits), can't attack
var hiding := false                     # Nascondino: mobs can't see her (they wander)
var act := 1                             # set_act()
var napping := false                     # Pisolino: lying down, can't move or act
var damage_taken_multiplier := 1         # Pisolino: hits taken while napping count double
const PLACEHOLDER_SLIP := 700.0          # px/s lost per second while sliding on a puddle (lower = longer slide)
var _slip := Vector2.ZERO
var facing := Vector2.RIGHT
var dead := false
var combo_step := 0          # last attack of the combo: 0 = none, 1-2 = snip, 3 = spin cut
var reach_multiplier := 1.0  # attack reach (Devastazione: hits pierce farther)
var block_hits := 0          # Obiezione: the next hits taken are cancelled
var next_hit_multiplier := 1 # Prova schiacciante: the next attack that lands deals this many times the damage
var free_combos := false     # Devastazione: scissor swings cost no mana
const PLACEHOLDER_SLANCIO_SPEED := 1.35     # x move speed
const PLACEHOLDER_SLANCIO_TIME := 3.0
const PLACEHOLDER_FRESCO_DAMAGE := 1.3      # x weapon damage
const PLACEHOLDER_FRESCO_TIME := 3.0
const PLACEHOLDER_COPERTINA_TIME := 2.0
const PLACEHOLDER_RESTO_MANA := 1
var slancio_left := 0.0      # s left of each weapon-switch burst (weapon_switched)
var fresco_left := 0.0
var cover_left := 0.0        # Copertina: the next hit is cancelled
var shield := 0              # Shield card: hits left that it softens
var rage_bonus := 0          # Rage card: damage it adds right now
var ability_uses := {}       # ability / passive id -> uses left (only limited ones)
var _rage_total_left := 0.0
var _rage_idle_left := 0.0
var rooted := false          # smashing a loot pile: can't walk, dash or roll
## What the Baule Mio-Mio holds, oldest first: {"kind": "weapon" / "ability" / "passive" / "card" / "basic", "id", ...}.
## Kept here so it survives the chest's room reset (her death, an online rejoin); ToyChest.give_back returns one.
var stolen: Array = []
## Card levels: playing a card again while its weapon / ability / passive / timed effect is on raises its level.
## Weapons keep their level on her back and while the Baule holds them.
## Each level above 1 adds PLACEHOLDER_LEVEL_DAMAGE to that card's damage (rounded up). card id -> level.
var card_levels: Dictionary = {}
const HAMMER_UPGRADES := ["lancio_martello", "terremoto", "richiamo"]   # they last some hammer hits
const PLACEHOLDER_LEVEL_DAMAGE := 0.2
## Each weapon grows its own way. Fast ones gain attack speed per level (and these two only a bit of damage).
const PLACEHOLDER_LEVEL_SPEED := 0.1
const PLACEHOLDER_FAST_LEVEL_DAMAGE := 0.1   # per level, weapons that also gain speed
const SPEED_WEAPON_CARDS := ["forbici", "palline_carta", "pistola_acqua"]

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
var hero := HERO                 # hero sketch shown now (set_act)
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
	var dir := FighterInput.aim(self)
	if dir != Vector2.ZERO:
		facing = dir

## Where a shot leaving from `offset` (her hand) flies: through the mouse cursor, else where she faces.
func aim_from(offset: Vector2) -> Vector2:
	if not aim_with_mouse or not is_inside_tree():
		return facing
	var to := get_global_mouse_position() - (global_position + offset)
	return to.normalized() if to.length() > 4.0 else facing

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
	var back := preload("res://scripts/fighter/back_gear.gd").new()
	back.name = "BackGear"
	back.show_behind_parent = true      # added before the body: the sprite covers its near side
	add_child(back)
	body = Node2D.new()
	body.position = Vector2(0, -HERO_PIVOT)
	body.scale = Vector2.ONE * PLACEHOLDER_HERO_SCALE
	body.show_behind_parent = true       # card markers (_draw) stay visible on top of her
	add_child(body)
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.position = Vector2(0, HERO_PIVOT / PLACEHOLDER_HERO_SCALE)   # feet back on the fighter's position
	body.add_child(sprite)
	_load_hero()
	BoostFx.attach(self)                 # what the card boosts look like on her

func _load_hero() -> void:
	for set_id in ["idle", "walk", "attack"]:
		_hero_frames[set_id] = _load_hero_set(set_id)
	_show_hero(0.0)

## The act's body and basic weapon: Act I = Pigtails with the scissors, Act II = Bimba with the Pastellone.
## Collision, stats and the other weapons are untouched.
func set_act(new_act: int) -> void:
	act = new_act
	var now: String = "" if stolen.any(func(s): return s.kind == "basic") else BASIC_WEAPONS.get(act, "scissors")
	var old := basic_weapon()
	if old != "" and old == weapon:
		weapon = now
	elif old != "":
		backpack.erase(old)
		if now != "":
			backpack.append(now)
	elif now != "":
		if weapon == "":
			weapon = now
		else:
			backpack.append(now)
	var h: String = HEROES.get(act, HERO)
	if h != hero:
		hero = h
		_load_hero()

## The basic weapon she owns (in hand or on her back): "scissors", "pastellone" or "".
func basic_weapon() -> String:
	if is_basic(weapon):
		return weapon
	for w in backpack:
		if is_basic(w):
			return w
	return ""

static func is_basic(weapon_id: String) -> bool:
	return weapon_id in BASIC_WEAPONS.values()

## The Pastellone is in her hand.
func has_crayon() -> bool:
	return weapon == "pastellone"

## One baked frame set of the hero sketch (tools/bake_hero.sh, bake_bimba.sh): {frames, anchor, fps}.
func _load_hero_set(set_id: String) -> Dictionary:
	var dir := "res://assets/hero/%s/%s/" % [hero, set_id]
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
		swing_done = 1.0 - _swing_left / swing_time(spin)
		frame = clampi(int(swing_done * n), 0, n - 1)
	hero_anim = set_id
	sprite.texture = s.frames[frame]
	sprite.offset = -s.anchor
	if absf(facing.x) > 0.1:
		body.scale.x = absf(body.scale.x) * signf(facing.x)
	body.position.y = -HERO_PIVOT - (PLACEHOLDER_FLOAT_HEIGHT if floating else 0.0)
	body.modulate.a = 0.45 if hiding else 1.0
	if napping:
		body.rotation = -PI * 0.5 * signf(body.scale.x)
	elif is_rolling():
		body.rotation = _roll_left * 40.0
	elif spin:
		body.rotation = swing_done * TAU * signf(body.scale.x)
	else:
		body.rotation = 0.0

func _physics_process(delta: float) -> void:
	if dead:
		velocity = Vector2.ZERO
		return
	slancio_left = maxf(slancio_left - delta, 0.0)
	fresco_left = maxf(fresco_left - delta, 0.0)
	if cover_left > 0.0:
		cover_left = maxf(cover_left - delta, 0.0)
		if cover_left == 0.0:
			queue_redraw()
	_tick(delta)
	var dir := FighterInput.vector()      # online: the fighter player's input for this tick
	if rooted or napping:
		dir = Vector2.ZERO
	# With mouse aim she keeps facing the cursor through a swing (walking does not turn her mid-swing).
	if dir != Vector2.ZERO and not is_dashing() and not (is_attacking() and FighterInput.aim(self) != Vector2.ZERO):
		facing = dir.normalized()
	if FighterInput.pressed("fighter_dash") and not dash(dir):
		_dash_buffer = PLACEHOLDER_DASH_BUFFER
	elif _dash_buffer > 0.0 and dash(dir):
		pass                                 # buffered dash came out
	# Square: next to a loot pile it hits the pile with anything; else scissors / Pastellone / slap swing here and
	# the other weapons read the button themselves (weapon_action).
	if not _hands_tied() and FighterInput.pressed("fighter_attack_1"):
		var pile := pile_in_reach()
		if pile:
			hit_pile(pile)
		elif weapon == "" or is_basic(weapon):
			attack()
	if is_rolling():
		_roll_step(delta)
	elif is_dashing():
		# Last frame moves only the time left, so the dash covers exactly its distance.
		var step := minf(_dash_left, delta)
		velocity = _dash_dir * (PLACEHOLDER_DASH_DISTANCE / PLACEHOLDER_DASH_TIME) * (step / delta)
		_dash_left -= delta
	else:
		var target := dir * move_speed * (PLACEHOLDER_SLANCIO_SPEED if slancio_left > 0.0 else 1.0) * move_factor * ground_factor * glue_factor * (PLACEHOLDER_ATTACK_MOVE_FACTOR if is_attacking() else 1.0)
		var rate := move_speed / (PLACEHOLDER_ACCEL_TIME if target != Vector2.ZERO else PLACEHOLDER_STOP_TIME)
		_walk = target if _snap_walk else _walk.move_toward(target, rate * delta)
		_snap_walk = false
		velocity = _walk
		if slippery and dir == Vector2.ZERO and not rooted:
			_slip = _slip.move_toward(Vector2.ZERO, PLACEHOLDER_SLIP * delta)
			velocity = _slip
		else:
			_slip = velocity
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
	if rage_bonus > 0:
		_rage_total_left -= delta
		_rage_idle_left -= delta
		if _rage_total_left <= 0.0 or _rage_idle_left <= 0.0:
			attack_damage -= rage_bonus
			rage_bonus = 0
			rage_ended.emit()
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
	_combo_cooldown = PLACEHOLDER_COMBO_COOLDOWN / level_speed("forbici")

func is_dashing() -> bool:
	return _dash_left > 0.0

func is_rolling() -> bool:
	return _roll_left > 0.0

## Roll (Rotolata card): longer than a dash, goes under low furniture and enemies, hurts each enemy
## it passes once. Walls, columns and tombs still stop it. If it ends on top of a table it keeps
## rolling until clear. False while dashing, rolling or dead.
func roll(direction := Vector2.ZERO) -> bool:
	if dead or rooted or napping or is_dashing() or is_rolling() or not pay_mana(PLACEHOLDER_ACTION_MANA):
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
				and e.global_position.distance_to(global_position) <= RADIUS + 22.0 + Mob.pad_of(e):
			_roll_hit[e] = true
			fought()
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
## Ignored during the combo cooldown. Each snip costs 1 mana, the spin cut 2 (free with `free_combos`);
## without the mana the swing doesn't happen (a missing spin cut ends the combo).
func attack() -> void:
	if dead or napping or floating or _combo_cooldown > 0.0 or not (weapon == "" or is_basic(weapon)):
		return
	if is_attacking() or is_dashing() or is_rolling():
		_attack_buffered = true
		return
	var slap := weapon == ""                 # everything stolen: a weak slap, no combo, buffs don't count
	var step := combo_step + 1 if _combo_left > 0.0 and not slap else 1
	var cost: float = 0.0 if free_combos else (PLACEHOLDER_SPIN_MANA if step == COMBO_LENGTH else PLACEHOLDER_HIT_MANA)
	if not pay_mana(cost):
		if step == COMBO_LENGTH:
			_end_combo()
		return
	combo_step = step
	_combo_left = 0.0
	fought()
	aim()
	var spin := combo_step == COMBO_LENGTH
	_swing_left = swing_time(spin)
	var hits := 0
	var crayon := has_crayon()
	# The Pastellone is blunt: its own base damage instead of the scissors', and it shoves what it hits.
	var damage := attack_damage - PLACEHOLDER_ATTACK_DAMAGE + PLACEHOLDER_CRAYON_DAMAGE if crayon else attack_damage * PLACEHOLDER_SCISSOR_DAMAGE
	if slap:
		damage = PLACEHOLDER_SLAP_DAMAGE
	else:
		damage = weapon_damage("forbici", damage)
		if has_node("Effect_filo_affilato"):
			damage += level_damage("filo_affilato", CardLibrary.PLACEHOLDER_FILO_BONUS)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and e.has_method("take_damage") \
				and _in_reach(e.global_position - global_position, spin, Mob.radius_of(e)):
			var away: Vector2 = e.global_position - global_position
			e.take_damage(weapon_damage("devastazione", maxf(damage, 0.0) * next_hit_multiplier))
			hits += 1
			if not slap and has_node("Effect_filo_fuoco") and e.has_method("burn"):
				e.burn(level_damage("filo_fuoco", CardLibrary.PLACEHOLDER_BURN_DAMAGE))
			if crayon and e is CharacterBody2D and is_instance_valid(e) and not e.is_queued_for_deletion():
				e.move_and_collide((away.normalized() if away != Vector2.ZERO else facing) * PLACEHOLDER_CRAYON_PUSH)
	if hits > 0 and next_hit_multiplier != 1:
		next_hit_multiplier = 1
	_start_lunge(PLACEHOLDER_SPIN_LUNGE if spin else PLACEHOLDER_SNIP_LUNGE)
	_spawn_trail(CutTrail.Kind.SPIN if spin else CutTrail.Kind.SNIP, global_position, global_position + facing, combo_step)
	snipped.emit(combo_step, hits)

## Spends `cost` from the shared mana pool. False (nothing spent) if there isn't enough.
## Without the Game autoload (bare test scenes) actions are free.
func pay_mana(cost: float) -> bool:
	if cost <= 0:
		return true
	var game := get_node_or_null("/root/Game")
	return game == null or game.spend_mana(cost)

## A loot pile close enough for Square to hit (DocumentPile, group "loot_piles"), or null.
func pile_in_reach() -> Node2D:
	for p in get_tree().get_nodes_in_group("loot_piles"):
		if p.can_hit_from(global_position):
			return p
	return null

## Square on a loot pile: a snip that counts as one hit on the pile. No mana, no cooldown, no combo.
func hit_pile(pile: Node2D) -> void:
	if dead or is_dashing() or is_rolling():
		return
	facing = (pile.global_position - global_position).normalized() if pile.global_position != global_position else facing
	combo_step = 0                   # not part of a combo: the next normal Square starts at snip 1
	_combo_left = 0.0
	_attack_buffered = false
	_swing_left = swing_time(false)
	_anim_t = 0.0
	pile.hit(self)
	_spawn_trail(CutTrail.Kind.SNIP, global_position, global_position + facing, 1)

func _in_reach(to: Vector2, spin: bool, body := SNIP_TARGET_RADIUS) -> bool:
	if spin:
		return to.length() - (body - SNIP_TARGET_RADIUS) <= PLACEHOLDER_SPIN_RADIUS * reach_multiplier
	var d := to.length()
	if d - (body - SNIP_TARGET_RADIUS) > PLACEHOLDER_SNIP_RANGE * reach_multiplier:
		return false
	if d <= body:
		return true                      # on top of the fighter
	# The cone is thin near the fighter: widen it by the mob's body so anything the slash covers is hit.
	var half := deg_to_rad(PLACEHOLDER_SNIP_ARC_DEG) * 0.5 + asin(body / d)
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
	if dead or rooted or napping or glue_factor < 1.0 or is_dashing() or is_rolling() or _dash_cooldown > 0.0 \
			or not pay_mana(PLACEHOLDER_ACTION_MANA):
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
	t.setup(kind, from, to, step, has_crayon() and kind != CutTrail.Kind.DASH)
	add_child(t)

func _draw() -> void:
	# Drawn over the hero sprite (its holder is set to show behind this node).
	var mid := Vector2(0, -HERO_PIVOT)
	# Speed lines behind a dash.
	if is_dashing():
		for i in 3:
			var side := _dash_dir.orthogonal() * (i - 1) * 9.0 + mid
			draw_line(side - _dash_dir * (RADIUS + 6), side - _dash_dir * (RADIUS + 30), INK, 2.0)
	if cover_left > 0.0:
		draw_arc(mid, HERO_PIVOT + 6, 0, TAU, 32, Color(0.29, 0.56, 0.85), 2.5)
	if block_hits > 0:
		# Obiezione: a raised hand-shield ring around the fighter.
		draw_arc(mid, HERO_PIVOT + 10, 0, TAU, 32, Color(0.85, 0.28, 0.23), 2.5)
	if next_hit_multiplier > 1:
		# Prova schiacciante: an orange spark in front of her.
		draw_circle(mid + facing * (RADIUS + 12), 5, Color(0.91, 0.45, 0.12))

func take_damage(amount: int) -> void:
	if dead:
		return
	if block_hits > 0:
		block_hits -= 1
		hit_blocked.emit()
		queue_redraw()
		return
	if cover_left > 0.0:
		cover_left = 0.0
		hit_blocked.emit()
		queue_redraw()
		return
	var final_amount := maxi(amount - damage_reduction, 0) * damage_taken_multiplier
	if shield > 0 and final_amount > 0:
		final_amount -= PLACEHOLDER_SHIELD_BLOCK
		shield -= 1
		if shield == 0:
			shield_broken.emit()
	fought()
	health = maxi(health - final_amount, 0)
	health_changed.emit(health, max_health)
	if final_amount > 0:
		damaged.emit(final_amount)
	if health == 0:
		dead = true
		died.emit()

## A hit that comes along the floor (slam rings, shockwaves, hands from the ground): floating over it, it misses.
func take_ground_hit(amount: int) -> void:
	if not floating:
		take_damage(amount)

## A fire / ice hit: damage as usual, then `element_hit` if the hit wasn't blocked (armor doesn't stop it).
func take_element_hit(amount: int, element: String) -> void:
	if dead:
		return
	var blocked := block_hits > 0 or cover_left > 0.0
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
	rooted = false
	silenced = false
	floating = false
	hiding = false
	napping = false
	damage_taken_multiplier = 1
	glue_factor = 1.0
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

## True while no weapon or ability button works: in a soap bubble, asleep, or hanging from the balloon.
func _hands_tied() -> bool:
	return silenced or napping or floating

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

## True if the weapon is in her hand or on her back.
func owns_weapon(weapon_id: String) -> bool:
	return weapon_id != "" and (weapon == weapon_id or weapon_id in backpack)

## Puts a new weapon on her back. False if she already has it.
func add_weapon(weapon_id: String) -> bool:
	if owns_weapon(weapon_id):
		return false
	backpack.append(weapon_id)
	queue_redraw()
	return true

## Takes a weapon in hand (from her back, or a new one); the one she held goes on her back.
## False if she already holds it.
func equip_weapon(weapon_id: String) -> bool:
	if weapon_id == "" or weapon_id == weapon:
		return false
	backpack.erase(weapon_id)
	if weapon != "":
		backpack.append(weapon)
	weapon = weapon_id
	_reset_swing()
	equipped.emit("weapon", weapon_id)
	queue_redraw()
	return true

## A combo or wind-up does not carry over to another weapon.
func _reset_swing() -> void:
	combo_step = 0
	_combo_left = 0.0
	_attack_buffered = false
	move_factor = 1.0

## The attack button if this weapon is in her hand and usable, or "". Next to a loot pile the button hits the pile.
func weapon_action(weapon_id: String) -> String:
	if weapon_id != weapon or weapon_id == "" or _hands_tied() or (not is_basic(weapon_id) and pile_in_reach() != null):
		return ""
	return "fighter_attack_1"

## Input action of the ability button holding this ability, or "" if it has none.
func ability_action(ability_id: String) -> String:
	var i := ability_buttons.find(ability_id)
	return "fighter_ability_%d" % (i + 1) if i >= 0 and not _hands_tied() else ""

## Switches a passive on (B plays the card, the fighter uses it). False if already on or no free slot.
func add_passive(passive_id: String) -> bool:
	if passive_id in passives or passives.size() >= passive_slots:
		return false
	passives.append(passive_id)
	return true

# ---------- limited buffs (BALANCE §2) ----------

## Shield card: a pool of PLACEHOLDER_SHIELD_POOL hits, each made PLACEHOLDER_SHIELD_BLOCK smaller. Playing it again refills.
func add_shield() -> void:
	shield = PLACEHOLDER_SHIELD_POOL
	queue_redraw()

## Rage card: +amount damage until PLACEHOLDER_RAGE_IDLE_END s without fighting or PLACEHOLDER_RAGE_TIME s in total.
## Playing it again stacks the damage and restarts both clocks.
func add_rage(amount: int) -> void:
	attack_damage += amount
	rage_bonus += amount
	_rage_total_left = PLACEHOLDER_RAGE_TIME
	_rage_idle_left = PLACEHOLDER_RAGE_IDLE_END

## She swung, hit or got hit: Rage's "no fighting" clock starts over.
func fought() -> void:
	if rage_bonus > 0:
		_rage_idle_left = PLACEHOLDER_RAGE_IDLE_END

## Baule Mio-Mio: takes a weapon away, from her hand or her back. Returns what was taken ({} if she has not got it):
## {"kind": "basic"} for the scissors / Pastellone, else {"kind": "weapon"} with the Martellone's Terremoto and throw
## (they go with it). If it was in her hand she takes another from her back (the basic one first).
func take_weapon(weapon_id: String) -> Dictionary:
	if not owns_weapon(weapon_id):
		return {}
	var item := {"kind": "basic", "id": weapon_id}
	if not is_basic(weapon_id):
		item = {"kind": "weapon", "id": weapon_id,
			"quake": weapon_id == "martellone" and has_node("Hammer") and get_node("Hammer").quake,
			"throw": weapon_id == "martellone" and "lancio_martello" in abilities,
			"quake_uses": ability_uses.get("terremoto", 0), "throw_uses": ability_uses.get("lancio_martello", 0)}
		var node_name: String = WEAPON_NODES.get(weapon_id, "")
		var node := get_node_or_null(node_name) if node_name != "" else null
		if node:
			node.name = node_name + "_taken"     # a card can make a new one this same frame
			node.queue_free()
		if weapon_id == "martellone":
			remove_ability("lancio_martello")     # nothing left to throw (Terremoto goes with the hammer)
			ability_uses.erase("lancio_martello")
			ability_uses.erase("terremoto")
	if weapon == weapon_id:
		weapon = ""
		_reset_swing()
		if not backpack.is_empty():
			var next := basic_weapon()
			equip_weapon(next if next != "" else backpack.back())
	else:
		backpack.erase(weapon_id)
	queue_redraw()
	return item

## Baule Mio-Mio: takes the newest passive. Returns {"kind": "passive", "id", "uses"} ({} if there is none).
func remove_passive() -> Dictionary:
	if passives.is_empty():
		return {}
	var id: String = passives.pop_back()
	var item := {"kind": "passive", "id": id, "uses": ability_uses.get(id, 0)}
	ability_uses.erase(id)
	return item

## Ability (or passive) with a use count: one use. At 0 it is gone and its button / slot frees up.
func use_ability(ability_id: String) -> void:
	if not ability_uses.has(ability_id):
		return
	ability_uses[ability_id] -= 1
	if ability_uses[ability_id] <= 0:
		ability_uses.erase(ability_id)
		if ability_id in HAMMER_UPGRADES:
			card_levels.erase(ability_id)     # played again later, it starts over
		if ability_id in passives:
			passives.erase(ability_id)
		elif ability_id == "terremoto":
			if has_node("Hammer"):
				get_node("Hammer").quake = false
		else:
			remove_ability(ability_id)
		used_up.emit(ability_id)

## One hammer swing or throw (hit or miss): counts against each of the hammer's upgrades that is on.
func use_hammer_upgrades() -> void:
	for id in HAMMER_UPGRADES:
		use_ability(id)

func remove_ability(ability_id: String) -> void:
	abilities.erase(ability_id)
	var i := ability_buttons.find(ability_id)
	if i >= 0:
		ability_buttons[i] = ""
	var node_name: String = ABILITY_NODES.get(ability_id, "")
	var node := get_node_or_null(node_name) if node_name != "" else null
	if node:
		node.name = node_name + "_used"
		node.queue_free()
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

## A weapon's hit at its card's level, decimals kept: +20% per level, fast weapons +10% (plus +10% speed).
func weapon_damage(card_id: String, base: float) -> float:
	var step := PLACEHOLDER_FAST_LEVEL_DAMAGE if card_id in SPEED_WEAPON_CARDS else PLACEHOLDER_LEVEL_DAMAGE
	var fresh := PLACEHOLDER_FRESCO_DAMAGE if fresco_left > 0.0 and card_id != "devastazione" else 1.0
	return base * (1.0 + step * maxi(card_level(card_id) - 1, 0)) * fresh

## A card changed the weapon in her hand (`before` = what she held): the powers that are on give their burst.
func weapon_switched(before: String) -> void:
	if weapon == before:
		return
	if has_node("Effect_slancio"):
		slancio_left = PLACEHOLDER_SLANCIO_TIME
	if has_node("Effect_colpo_fresco"):
		fresco_left = PLACEHOLDER_FRESCO_TIME
	if has_node("Effect_copertina"):
		cover_left = PLACEHOLDER_COPERTINA_TIME
		queue_redraw()
	if has_node("Effect_resto"):
		get_node("/root/Game").add_mana(PLACEHOLDER_RESTO_MANA)

## How many times faster the card's weapon attacks at its level (1.0 for slow weapons).
func level_speed(card_id: String) -> float:
	if not card_id in SPEED_WEAPON_CARDS:
		return 1.0
	return 1.0 + PLACEHOLDER_LEVEL_SPEED * maxi(card_level(card_id) - 1, 0)

## s a scissor swing lasts (snip or spin cut), shorter with the Forbici's level.
func swing_time(spin: bool) -> float:
	return (PLACEHOLDER_SPIN_TIME if spin else PLACEHOLDER_SNIP_TIME) / level_speed("forbici")

func teleport_to(world_pos: Vector2) -> void:
	global_position = world_pos
	velocity = Vector2.ZERO
	_dash_left = 0.0
	_dash_start = Vector2.INF
	_roll_left = 0.0
	collision_mask = LAYER_WALLS | LAYER_LOW
