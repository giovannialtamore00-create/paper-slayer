extends CharacterBody2D
class_name Mob
## Base of every mob. The art is the author's sketch baked into frames (tools/bake_mobs.sh): one 4 s loop
## that holds the whole attack, so attacks fire at the same moment the drawing does them.
## A mob waits (idle part of its loop) until its room locks, then walks/attacks the fighter.
## In group "enemies" with take_damage(amount). Solid to walls, not to the fighter.

signal defeated(mob: Mob)
signal hurt(amount: int)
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

var mob_id := ""
var max_health := 4
var health := 4
var speed := 80.0                        # px/s while the loop's walk part plays
var walk_until := 1.0                    # s into the loop: walks before this, stands after
var keep_distance := 0.0                 # px: stops walking when this close to the fighter
var idle_range := Vector2(0.0, 1.0)      # loop part played while waiting
var art_scale := 0.6
var bubble_text := ""
var bubble_at := -1.0                    # s into the loop the bubble pops (shown 2 s)
var events := {}                         # event name -> s into the loop; calls _on_event(name)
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

func _init() -> void:
	collision_layer = 0                  # nothing bumps into mobs; they bump into walls (layer 1)
	collision_mask = 1 | 2               # walls (1) and low furniture (2)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	z_index = 1                          # over the floor drawing (the Paper Hole sits at 0, under mobs)

func _ready() -> void:
	add_to_group("enemies")
	health = max_health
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

func _load_frames() -> void:
	var dir := "res://assets/mobs/%s/" % mob_id
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "meta.json"))
	_anchor = Vector2(meta.anchor[0], meta.anchor[1])
	_fps = meta.fps
	for i in int(meta.frames):
		_frames.append(load(dir + "frame_%02d.png" % i))

## Activates the mob (its room just locked) and starts its attack loop from the top.
func activate(fighter: Fighter) -> void:
	target = fighter
	add_collision_exception_with(fighter)    # the fighter is on the wall layer; mobs walk through it
	active = true
	loop_t = 0.0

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
	strike_left = maxf(strike_left - delta, 0.0)
	scare_left = maxf(scare_left - delta, 0.0)
	blind_left = maxf(blind_left - delta, 0.0)
	fallen_left = maxf(fallen_left - delta, 0.0)
	body.rotation = PI * 0.5 if fallen_left > 0.0 else 0.0
	body.modulate = Color(0.55, 0.78, 1.0) if frozen_left > 0.0 and fallen_left <= 0.0 else (Color(0.72, 0.72, 0.72) if strike_left > 0.0 \
		else (Color(1.0, 0.88, 0.55) if scare_left > 0.0 else (Color(0.93, 0.82, 0.55) if blind_left > 0.0 else Color.WHITE)))
	if frozen_left > 0.0:
		frozen_left = maxf(frozen_left - delta, 0.0)
		velocity = Vector2.ZERO
		return
	if not active:
		loop_t += delta
		if loop_t >= idle_range.y:
			loop_t = idle_range.x
		_show_frame()
		return
	var before := loop_t
	if not loop_hold:
		loop_t += delta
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
		velocity = _velocity() if target and not target.dead else Vector2.ZERO
	move_and_slide()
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
	sprite.modulate = Color(1, 0.55, 0.55) if _flash > 0.0 else Color.WHITE
	queue_redraw()

func _on_event(_name: String) -> void:
	pass

## False while the mob cannot be hit (e.g. the Paper Hole under the sheet).
func can_be_hit() -> bool:
	return true

func take_damage(amount: int) -> void:
	if health <= 0 or not can_be_hit():
		return
	health = maxi(health - amount, 0)
	hurt.emit(amount)
	_flash = PLACEHOLDER_HIT_FLASH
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
