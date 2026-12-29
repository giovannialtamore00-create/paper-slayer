extends CharacterBody2D
class_name Mob
## Base of every mob. The art is the author's sketch baked into frames (tools/bake_mobs.sh): one 4 s loop
## that holds the whole attack, so attacks fire at the same moment the drawing does them.
## A mob waits (idle part of its loop) until its room locks, then walks/attacks the fighter.
## In group "enemies" with take_damage(amount). Solid to walls, not to the fighter.

signal defeated(mob: Mob)
signal hurt(amount: float)
signal acted(event_name: String)         # an attack event of the loop fired (sounds hook here)

const LOOP := 4.0                        # s, one sketch loop = one attack cycle
const INK := Color(0.13, 0.23, 0.55)
const PLACEHOLDER_HIT_FLASH := 0.15      # s
## Act II: every mob is a mini boss, one number for all of them (author balances).
const PLACEHOLDER_ACT2_MOB_HEALTH_MULT := 1.5
const PLACEHOLDER_ACT2_MOB_DAMAGE_STEP := 1   # damage categories up

static func act2_health(base: int) -> int:
	return ceili(base * PLACEHOLDER_ACT2_MOB_HEALTH_MULT)

static func act2_damage(base: int) -> int:
	return mini(base + PLACEHOLDER_ACT2_MOB_DAMAGE_STEP, Damage.HEAVY)
const PLACEHOLDER_JELLY_TIME := 2.0              # s Gelatinoso lasts (longer than the sword's cycle, so it stacks)
const PLACEHOLDER_HIT_KNOCKBACK := 260.0 # px/s shove away from the fighter when hit (dies out fast)
const PLACEHOLDER_KNOCK_DECAY := 2200.0  # px/s per s
const PLACEHOLDER_HEAVY_KNOCK := 0.3     # knock_weight of tanky mobs (Tombstone, Emperor Bust)
const PLACEHOLDER_HIT_SQUASH := 0.12     # s the art squashes after a hit

var mob_id := ""
var max_health := 4
var health := 4.0                        # decimals: weapons deal 0.8, 3.5...
var speed := 80.0                        # px/s while the loop's walk part plays
var walk_until := 1.0                    # s into the loop: walks before this, stands after
var keep_distance := 0.0                 # px: stops walking when this close to the fighter
var idle_range := Vector2(0.0, 1.0)      # loop part played while waiting
var art_scale := 0.6
var bubble_text := ""
var bubble_at := -1.0                    # s into the loop the bubble pops (shown 2 s)
var events := {}                         # event name -> s into the loop; calls _on_event(name)
var windups := {}                        # s into the loop -> s the wound-up pose is held there, before the attack
var windup_left := 0.0                   # s left of the current hold
static var windup_scale := 1.0          # tests set 0: attacks then fire at the drawing's own times
var faces_target := true                 # sketch faces right; mirrored when the fighter is left
var active := false
var room_id := ""
var spawn_index := -1                    # its entry in the room's "mobs" list (-1 = not from the list)
var target: Fighter
var loop_t := 0.0
var loop_hold := false                   # the loop waits on this frame (a drive, a hug) while the mob still moves
var frozen_left := 0.0                   # s (Ordine, Campanella)
var strike_left := 0.0                   # s (Sciopero)
var scare_left := 0.0                    # s (Ruggito)
var blind_left := 0.0                    # s (Paletta)
var fallen_left := 0.0                   # s (Tutti Giù per Terra); it is frozen for as long
var _wander_dir := Vector2.RIGHT
var _wander_t := 0.0
var card_kill := false                   # set while a card's own effect hits it (Pioggia graffette)
var executed := false                    # killed by Sentenza
var is_boss := false                     # bosses: Sentenza can't target them

var body: Node2D                         # mirrored holder of the sprite
var sprite: Sprite2D
var bubble: SpeechBubble
var _frames: Array[Texture2D] = []
var _fps := 12.0
var _anchor := Vector2.ZERO
var _flash := 0.0
var knock_weight := 1.0                  # 0 = never shoved by hits
var _knock := Vector2.ZERO               # px/s, hit shove dying out
var _squash := 0.0                       # s left of the hit squash

func _init() -> void:
	collision_layer = 0                  # nothing bumps into mobs; they bump into walls (layer 1)
	collision_mask = 1 | 2               # walls (1) and low furniture (2)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	z_index = 1                          # over the floor drawing (the Paper Hole sits at 0, under mobs)

func _ready() -> void:
	add_to_group("enemies")
	health = max_health
	_set_temperament()
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 14.0
	shape.shape = c
	add_child(shape)
	body = Node2D.new()
	add_child(body)
	sprite = Sprite2D.new()
	sprite.centered = false
	body.add_child(sprite)
	_load_frames()
	body.scale = Vector2.ONE * art_scale
	sprite.offset = -_anchor
	bubble = SpeechBubble.new()
	bubble.position = Vector2(0, -_anchor.y * art_scale - 6)
	add_child(bubble)
	loop_t = idle_range.x
	_show_frame()

# ---------- hit area by size ----------

const BASE_RADIUS := 14.0                     # px, the smallest hit area (and that of non-mobs)
const PLACEHOLDER_BODY_HEIGHT := 0.7          # x its art height: how far above its feet a shot still hits it
const PLACEHOLDER_SHOT_MARGIN := 12.0         # px added to the body radius for thrown things
const PLAIN_SHOT_RADIUS := 26.0               # px, hit distance for enemies that are not mobs

var body_height := 0.0                        # px above the feet a shot can hit

## Radius of an enemy's body on the floor: big mobs are hit from further away.
static func radius_of(e: Node) -> float:
	return e.body_radius if e is Mob else BASE_RADIUS

## How much bigger than the smallest body it is (added to reaches and ranges).
static func pad_of(e: Node) -> float:
	return radius_of(e) - BASE_RADIUS

## True if a thrown thing at `at` touches the enemy. A mob can be hit anywhere along its drawing,
## from its feet up, not only at its feet: what you see touching is what hits.
static func shot_hits(e: Node2D, at: Vector2) -> bool:
	if not e is Mob:
		return e.global_position.distance_to(at) <= PLAIN_SHOT_RADIUS
	var feet: Vector2 = e.global_position
	var near := Vector2(feet.x, clampf(at.y, feet.y - e.body_height, feet.y))
	return near.distance_to(at) <= e.body_radius + PLACEHOLDER_SHOT_MARGIN

# ---------- weapon effects ----------

const PLACEHOLDER_TRAIT_TIME := 0.8           # s Gelatinoso / Bagnato last (each new hit starts it again)
const PLACEHOLDER_TRAIT_STEP := 0.1           # slower per hit
const PLACEHOLDER_TRAIT_MAX_STACKS := 3       # 30% cap
const PLACEHOLDER_SAND_BLIND_TIME := 0.8      # s Accecato
const PLACEHOLDER_SAND_IMMUNE_TIME := 2.3     # s from the blinding before sand works again

var jelly_stacks := 0
var jelly_left := 0.0                    # s Gelatinoso (Spada di Gomma): slower attacks
var wet_stacks := 0
var wet_left := 0.0                      # s Bagnato (Pistola ad Acqua): slower walking
var sand_immune_left := 0.0

const PLACEHOLDER_BURN_TIME := 2.0            # s on fire (a new hit starts it again, no stacking)
const PLACEHOLDER_BURN_EVERY := 0.5           # s between burn ticks
const PLACEHOLDER_OIL_TIME := 2.0             # s slipping
const PLACEHOLDER_OIL_SLOW := 0.6             # x walking speed while oiled
const PLACEHOLDER_OIL_SLIDE := 320.0          # px/s shove along the ball's way

var burn_left := 0.0
var burn_damage := 0.0
var _burn_t := 0.0
var oil_left := 0.0

## Filo di Fuoco / Infuocate.
func burn(damage: float) -> void:
	if burn_left <= 0.0:
		_burn_t = 0.0
	burn_left = PLACEHOLDER_BURN_TIME
	burn_damage = damage

## Oliate: it slides and walks slower.
func oil(direction: Vector2) -> void:
	oil_left = PLACEHOLDER_OIL_TIME
	_knock += direction * PLACEHOLDER_OIL_SLIDE * knock_weight

## One burn tick: no shove, no paper scraps.
func _burn_hurt(amount: float) -> void:
	if health <= 0 or not can_be_hit():
		return
	health = snappedf(maxf(health - amount, 0.0), 0.01)
	hurt.emit(amount)
	_flash = PLACEHOLDER_HIT_FLASH
	if health == 0:
		_on_zero_health()

## Spada di Gomma. Bosses get it too.
func jellify() -> void:
	jelly_stacks = mini(jelly_stacks + 1, PLACEHOLDER_TRAIT_MAX_STACKS)
	jelly_left = PLACEHOLDER_JELLY_TIME

## Pistola ad Acqua. Bosses get it too.
func wet() -> void:
	wet_stacks = mini(wet_stacks + 1, PLACEHOLDER_TRAIT_MAX_STACKS)
	wet_left = PLACEHOLDER_TRAIT_TIME

## Paletta: sand in the eyes. Does not stack, and not again until the immunity ends. False if it did nothing.
func sand() -> bool:
	if is_boss or sand_immune_left > 0.0:
		return false
	sand_immune_left = PLACEHOLDER_SAND_IMMUNE_TIME
	blind(PLACEHOLDER_SAND_BLIND_TIME)
	return true

## 1.0 = normal; how fast its attack cycle runs.
func attack_rate() -> float:
	return 1.0 - PLACEHOLDER_TRAIT_STEP * jelly_stacks

## 1.0 = normal; how fast it walks.
func move_rate() -> float:
	return (1.0 - PLACEHOLDER_TRAIT_STEP * wet_stacks) * (PLACEHOLDER_OIL_SLOW if oil_left > 0.0 else 1.0)

func _tick_traits(delta: float) -> void:
	sand_immune_left = maxf(sand_immune_left - delta, 0.0)
	jelly_left = maxf(jelly_left - delta, 0.0)
	wet_left = maxf(wet_left - delta, 0.0)
	if jelly_left == 0.0:
		jelly_stacks = 0
	if wet_left == 0.0:
		wet_stacks = 0
	oil_left = maxf(oil_left - delta, 0.0)
	if burn_left > 0.0:
		burn_left = maxf(burn_left - delta, 0.0)
		_burn_t += delta
		if _burn_t >= PLACEHOLDER_BURN_EVERY - 0.001:
			_burn_t -= PLACEHOLDER_BURN_EVERY
			_burn_hurt(burn_damage)

func _load_frames() -> void:
	var dir := "res://assets/mobs/%s/" % mob_id
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "meta.json"))
	_anchor = Vector2(meta.anchor[0], meta.anchor[1])
	_fps = meta.fps
	_size_body(meta)
	for i in int(meta.frames):
		_frames.append(load(dir + "frame_%02d.png" % i))

## The hit area from the size of its art (any mob that loads its own frames calls this too).
func _size_body(meta: Dictionary) -> void:
	if meta.has("size"):
		body_radius = maxf(BASE_RADIUS, minf(meta.size[0], meta.size[1]) * art_scale * PLACEHOLDER_BODY_FRACTION)
		body_height = meta.size[1] * art_scale * PLACEHOLDER_BODY_HEIGHT

## Activates the mob (it noticed the fighter) and starts its attack loop from the top.
func activate(fighter: Fighter) -> void:
	target = fighter
	add_collision_exception_with(fighter)    # the fighter is on the wall layer; mobs walk through it
	active = true
	notice_left = 0.0
	_noticing = null
	loop_t = 0.0
	windup_left = 0.0

# ---------- noticing the fighter (mobs of a room do not all wake together) ----------

const PLACEHOLDER_NOTICE_SPEED := 320.0      # px of distance noticed per second (far mobs wake later)
const PLACEHOLDER_NOTICE_GAP := 0.7          # s at least between two mobs of a room waking up
const PLACEHOLDER_NO_SIGHT_RATE := 0.4       # x how fast it notices her while something tall hides her
const PLACEHOLDER_BOLD_NOTICE := 0.6         # x notice time of an aggressive mob
const PLACEHOLDER_COWARD_NOTICE := 1.4       # x notice time of a coward

var notice_left := 0.0                   # s until it notices the fighter (counts slower with no line of sight)
var _noticing: Fighter                   # the fighter it is about to notice (null = asleep or already awake)

## The room locked: it wakes up `seconds` from now (at once when hit). Bosses wake at once.
func alert(fighter: Fighter, seconds: float) -> void:
	if active:
		return
	if is_boss or seconds <= 0.0:
		activate(fighter)
		return
	_noticing = fighter
	notice_left = seconds

## True from the moment its room locked: waking up or awake.
func is_alerted() -> bool:
	return active or _noticing != null

## Wakes the mobs one after the other: the nearest first, far ones later, never two in the same moment.
static func alert_all(mobs: Array, fighter: Fighter) -> void:
	var order := mobs.duplicate()
	order.sort_custom(func(a, b): return a.global_position.distance_squared_to(fighter.global_position) < b.global_position.distance_squared_to(fighter.global_position))
	var last := -PLACEHOLDER_NOTICE_GAP
	for m in order:
		var t: float = m.global_position.distance_to(fighter.global_position) / PLACEHOLDER_NOTICE_SPEED * m.notice_factor()
		t = maxf(t, last + PLACEHOLDER_NOTICE_GAP)
		if m.is_boss:
			t = 0.0
		else:
			last = t
		m.alert(fighter, t)

func notice_factor() -> float:
	return PLACEHOLDER_BOLD_NOTICE if is_bold() else (PLACEHOLDER_COWARD_NOTICE if is_coward() else 1.0)

## True when nothing tall (wall, column, shelf...) stands between it and the point. Low furniture does not hide.
func sees(point: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position, point, Fighter.LAYER_TALL)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()

# ---------- temperament and personal space ----------

const PLACEHOLDER_BODY_FRACTION := 0.4       # body radius = this x the smaller side of its art
const PLACEHOLDER_BODY_OVERLAP := 0.8        # two mobs get no closer than this x their body radii (they overlap a bit)
const PLACEHOLDER_COWARD_BELOW := 0.34       # boldness under this = coward
const PLACEHOLDER_BOLD_ABOVE := 0.66         # boldness over this = aggressive
const PLACEHOLDER_COWARD_STANDOFF := 150.0   # px further back a coward stays while a braver mob is in front
const PLACEHOLDER_BOLD_SPEED := 1.25         # x walking speed of an aggressive mob

var boldness := 0.5                      # 0 coward .. 1 aggressive; set from its place in the room's list
var body_radius := 14.0                  # px, from its art
var rooted := false                      # never pushed aside by other mobs (holes, things that do not walk)

func is_coward() -> bool:
	return boldness < PLACEHOLDER_COWARD_BELOW and not is_boss

func is_bold() -> bool:
	return boldness > PLACEHOLDER_BOLD_ABOVE and not is_boss

## Mobs of the same room and kind still differ: a fixed spread (no dice: the same on both screens online).
func _set_temperament() -> void:
	if spawn_index >= 0:
		boldness = fmod(spawn_index * 0.618 + 0.15, 1.0)

## Plain walking only (a charge, a leap or a drive is left alone): aggressive mobs walk faster, cowards stop
## further back, and back off, while a braver mob of the room is nearer to the fighter.
func _temper(v: Vector2) -> Vector2:
	if v == Vector2.ZERO or v.length() > speed + 1.0 or is_boss:
		return v
	if is_bold():
		return v * PLACEHOLDER_BOLD_SPEED
	if not is_coward():
		return v
	var d := global_position.distance_to(target.global_position)
	var hold := keep_distance + PLACEHOLDER_COWARD_STANDOFF
	if d >= hold or not _someone_in_front(d):
		return v
	var toward := (target.global_position - global_position).normalized()
	if d < hold - 40.0:
		return -toward * speed * 0.5
	return v - toward * maxf(v.dot(toward), 0.0)

## Moving faster than it walks (a charge, a puck slide, a leap): it rushes through other mobs.
func _charging() -> bool:
	return velocity.length() > speed * PLACEHOLDER_BOLD_SPEED + 1.0

func _someone_in_front(my_distance: float) -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and e is Mob and e.active and e.room_id == room_id and not e.is_coward() \
				and e.global_position.distance_to(target.global_position) < my_distance:
			return true
	return false

## Mobs never lump together: pushed out of any other mob it overlaps by more than a little.
func _keep_apart() -> void:
	if rooted or is_boss or speed <= 0.0 or not can_be_hit() or _charging():
		return
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or not (e is Mob) or e.is_boss or not e.can_be_hit() or e._charging():
			continue
		var gap: float = (body_radius + e.body_radius) * PLACEHOLDER_BODY_OVERLAP
		var off: Vector2 = global_position - e.global_position
		var d := off.length()
		if d >= gap:
			continue
		if d < 0.01:                     # exactly on top of each other: step aside by their order in the tree
			off = Vector2.RIGHT if get_index() > e.get_index() else Vector2.LEFT
		var share := 1.0 if (e.rooted or e.speed <= 0.0 or not e.active) else 0.5
		move_and_collide(off.normalized() * (gap - d) * share)

## Ordine / Campanella: stands still, its attack loop paused, for `seconds`.
func freeze(seconds: float) -> void:
	frozen_left = maxf(frozen_left, seconds)

## Sciopero: keeps moving but does not attack (no attack events, no bubbles) for `seconds`.
func strike(seconds: float) -> void:
	strike_left = maxf(strike_left, seconds)

func is_on_strike() -> bool:
	return strike_left > 0.0

const PLACEHOLDER_SCARE_SPEED := 1.3     # x its speed while running away

## Ruggito: walks away from the fighter and does not attack (no attack events, no bubbles) for `seconds`.
## Bosses are not scared.
func scare(seconds: float) -> void:
	if not is_boss:
		scare_left = maxf(scare_left, seconds)

## True while it runs away (Ruggito) or can't find her (sand in its face, Nascondino): no attacks, no bubbles.
func is_scared() -> bool:
	return scare_left > 0.0 or is_lost()

const PLACEHOLDER_WANDER_SPEED := 0.6    # x its speed while it can't see her
const WANDER_TURN := 0.9                 # s between changes of direction

## Paletta: sand in its face, it wanders and does not attack for `seconds`. Bosses are not blinded.
func blind(seconds: float) -> void:
	if not is_boss:
		blind_left = maxf(blind_left, seconds)

## True while it can't see the fighter: blinded, or she is hiding (Nascondino).
func is_lost() -> bool:
	return blind_left > 0.0 or (target != null and is_instance_valid(target) and target.hiding and not is_boss)

## Tutti Giù per Terra: flat on the floor, loop paused, for `seconds`.
func fall(seconds: float) -> void:
	freeze(seconds)
	fallen_left = maxf(fallen_left, seconds)

## Sentenza: dies at once, no second chance (the Appeal Ghost does not appeal).
func execute() -> void:
	executed = true
	health = 0
	_on_zero_health()

func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_squash = maxf(_squash - delta, 0.0)
	_knock = _knock.move_toward(Vector2.ZERO, PLACEHOLDER_KNOCK_DECAY * delta)
	strike_left = maxf(strike_left - delta, 0.0)
	scare_left = maxf(scare_left - delta, 0.0)
	blind_left = maxf(blind_left - delta, 0.0)
	fallen_left = maxf(fallen_left - delta, 0.0)
	_tick_traits(delta)
	body.rotation = PI * 0.5 if fallen_left > 0.0 else 0.0
	body.modulate = Color(0.55, 0.78, 1.0) if frozen_left > 0.0 and fallen_left <= 0.0 else (Color(0.72, 0.72, 0.72) if strike_left > 0.0 \
		else (Color(1.0, 0.88, 0.55) if scare_left > 0.0 else (Color(0.93, 0.82, 0.55) if blind_left > 0.0 \
		else (Color(1.0, 0.7, 0.85) if jelly_left > 0.0 else (Color(0.66, 0.85, 1.0) if wet_left > 0.0 \
		else (Color(1.0, 0.6, 0.35) if burn_left > 0.0 else (Color(0.82, 0.8, 0.45) if oil_left > 0.0 else Color.WHITE)))))))
	if frozen_left > 0.0:
		frozen_left = maxf(frozen_left - delta, 0.0)
		velocity = Vector2.ZERO
		return
	if not active:
		if _noticing != null:
			if not is_instance_valid(_noticing):
				_noticing = null
			else:
				notice_left -= delta * (1.0 if sees(_noticing.global_position) else PLACEHOLDER_NO_SIGHT_RATE)
				if notice_left <= 0.0:
					activate(_noticing)
					return
		loop_t += delta
		if loop_t >= idle_range.y:
			loop_t = idle_range.x
		_show_frame()
		return
	var before := loop_t
	if is_on_strike() or is_scared():
		windup_left = 0.0                # no attack coming: nothing to wind up
	if windup_left > 0.0:
		windup_left = maxf(windup_left - delta, 0.0)
	elif not loop_hold:
		loop_t += delta * attack_rate()
		if not is_on_strike() and not is_scared():
			for at in windups:
				if windup_scale > 0.0 and before < at and loop_t >= at:
					loop_t = at
					windup_left = windups[at] * windup_scale
	if loop_t >= LOOP:
		loop_t -= LOOP
		before = -0.001
	for e in events:
		if before < events[e] and loop_t >= events[e] and not is_on_strike() and not is_scared():
			acted.emit(e)
			_on_event(e)
	if not is_on_strike() and not is_scared() and bubble_at >= 0.0 and before < bubble_at and loop_t >= bubble_at and bubble_text != "":
		bubble.say(bubble_text)
	if is_lost():
		_wander_t -= delta
		if _wander_t <= 0.0:
			_wander_t = WANDER_TURN
			_wander_dir = Vector2.RIGHT.rotated(_wander_dir.angle() + 2.4)   # a fixed turn: the same on both screens online
		velocity = _wander_dir * speed * PLACEHOLDER_WANDER_SPEED
	elif is_scared() and target:
		velocity = (global_position - target.global_position).normalized() * speed * PLACEHOLDER_SCARE_SPEED
	else:
		velocity = _temper(_velocity()) if target and not target.dead and windup_left <= 0.0 else Vector2.ZERO
	velocity *= move_rate()
	velocity += _knock
	move_and_slide()
	_keep_apart()
	if faces_target and target:
		var dx := target.global_position.x - global_position.x
		if absf(dx) > 4.0:
			body.scale.x = absf(body.scale.x) * signf(dx)
	_show_frame()

## Walks toward the fighter during the loop's walk part, keeping its distance.
func _velocity() -> Vector2:
	if loop_t >= walk_until:
		return Vector2.ZERO
	var to := target.global_position - global_position
	if to.length() <= keep_distance:
		return Vector2.ZERO
	return to.normalized() * speed

func _show_frame() -> void:
	if _frames.is_empty():
		return
	sprite.texture = _frames[int(loop_t * _fps) % _frames.size()]
	sprite.modulate = Color(1, 0.3, 0.3) if _flash > 0.0 else Color.WHITE
	var k := _squash / PLACEHOLDER_HIT_SQUASH   # wide and flat right after a hit, springs back
	sprite.scale = Vector2(1.0 + 0.25 * k, 1.0 - 0.2 * k)
	queue_redraw()

func _on_event(_name: String) -> void:
	pass

## False while the mob cannot be hit (e.g. the Paper Hole under the sheet).
func can_be_hit() -> bool:
	return true

func take_damage(amount: float) -> void:
	if health <= 0 or not can_be_hit():
		return
	health = snappedf(maxf(health - amount, 0.0), 0.01)
	if not active and _noticing != null and is_instance_valid(_noticing):
		activate(_noticing)                  # a hit wakes it at once
	hurt.emit(amount)
	_flash = PLACEHOLDER_HIT_FLASH
	_squash = PLACEHOLDER_HIT_SQUASH
	if target and knock_weight > 0.0:
		var away := global_position - target.global_position
		_knock = (away.normalized() if away.length() > 0.1 else Vector2.RIGHT) * PLACEHOLDER_HIT_KNOCKBACK * knock_weight
	if get_parent():
		var from := global_position - target.global_position if target else Vector2.ZERO
		HitScraps.spawn(get_parent(), global_position + Vector2(0, -_anchor.y * art_scale * 0.5), from.normalized())
	_show_frame()
	if health == 0:
		_on_zero_health()

func _on_zero_health() -> void:
	defeated.emit(self)
	if target and is_instance_valid(target) and not executed and not card_kill:
		target.killed.emit(self)                 # DESIGN "Killer": the fighter, unless a card did it alone
	queue_free()

## Point of the mob's art relative to its anchor (sketch px at bake scale), mirrored like the art.
func art_point(p: Vector2) -> Vector2:
	return global_position + Vector2(p.x * body.scale.x, p.y * absf(body.scale.y))

func _floor() -> Node:
	return get_parent()

## Fires a projectile from `from` toward the fighter, `angle` radians off the straight line.
func shoot(mob_id_of_shot: String, from: Vector2, spd: float, damage: int, push: float, angle := 0.0, spin := 0.0, art := 1.0) -> MobShot:
	var s := MobShot.new()
	s.setup(mob_id_of_shot, (target.global_position - from).normalized().rotated(angle) * spd, damage, push, target, spin, art)
	s.position = from
	_floor().add_child(s)
	return s

func _draw() -> void:
	# Small pen health bar above the mob once hurt.
	if health < max_health and health > 0:
		var w := 34.0
		var top := Vector2(-w * 0.5, -_anchor.y * art_scale - 2)
		draw_rect(Rect2(top, Vector2(w, 5)), Color(1, 1, 1, 0.8))
		draw_rect(Rect2(top, Vector2(w * health / max_health, 5)), Color(0.75, 0.2, 0.2))
		draw_rect(Rect2(top, Vector2(w, 5)), INK, false, 1.5)
