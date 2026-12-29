extends Node2D
class_name RubberSword
## Spada di Gomma (Act II weapon card; replaces the old Gummy Sword card). Lives on the fighter; works while
## it is the weapon in her hand. The attack button: a short wind-up, then a wide slow arc. Low damage, big knockback; a mob
## knocked into a wall (or furniture) takes bonus damage. A dash cancels the wind-up.

signal swung(hits: int)
signal bonked(mob: Node)                  # a mob hit a wall after the knockback

const PLACEHOLDER_WINDUP := 0.3           # s before the arc lands
const PLACEHOLDER_RANGE := 92.0           # px from the fighter's centre
const PLACEHOLDER_ARC_DEG := 200.0        # wide arc in front of her
const PLACEHOLDER_DAMAGE := 2.6
const PLACEHOLDER_KNOCKBACK := 150.0      # px every mob hit is thrown back
const PLACEHOLDER_WALL_DAMAGE := 1.3       # bonus when the knockback ends on a wall
const PLACEHOLDER_COOLDOWN := 0.6         # s between swings, counted from the hit
const PLACEHOLDER_WINDUP_MOVE := 0.5      # walking speed during the wind-up
const SHOW := 0.25
const PINK := Color(0.94, 0.44, 0.63)

var windup_left := 0.0
var cooldown_left := 0.0
var _show := 0.0
var _dir := Vector2.RIGHT

func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	_show = maxf(_show - delta, 0.0)
	var f := get_parent() as Fighter
	if f == null:
		return
	var action := f.weapon_action("spada_gomma")
	if windup_left > 0.0:
		if f.dead or f.is_dashing() or f.is_rolling() or action == "":
			windup_left = 0.0                 # cancelled
			f.move_factor = 1.0
		else:
			windup_left -= delta
			if windup_left <= 0.0:
				swing()
	elif not f.dead and action != "" and FighterInput.pressed(action):
		start()
	queue_redraw()

## Starts the wind-up. False on cooldown, mid-swing, mid-dash or without mana.
func start() -> bool:
	var f := get_parent() as Fighter
	if f == null or windup_left > 0.0 or cooldown_left > 0.0 or f.is_dashing() or f.is_rolling() \
			or not f.pay_mana(Fighter.PLACEHOLDER_HEAVY_MANA):
		return false
	windup_left = PLACEHOLDER_WINDUP
	f.move_factor = PLACEHOLDER_WINDUP_MOVE
	return true

## The arc lands: every enemy in it is hurt and thrown back. Returns how many were hit.
func swing() -> int:
	var f := get_parent() as Fighter
	windup_left = 0.0
	f.move_factor = 1.0
	cooldown_left = PLACEHOLDER_COOLDOWN
	_dir = f.facing
	_show = SHOW
	var hits := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Node2D and e.has_method("take_damage")) or e.is_queued_for_deletion():
			continue
		var to: Vector2 = e.global_position - f.global_position
		if to.length() - Mob.pad_of(e) > PLACEHOLDER_RANGE * f.reach_multiplier:
			continue
		if to.length() > Mob.radius_of(e) and absf(_dir.angle_to(to)) > deg_to_rad(PLACEHOLDER_ARC_DEG) * 0.5:
			continue
		e.take_damage(f.weapon_damage("spada_gomma", PLACEHOLDER_DAMAGE * f.next_hit_multiplier))
		hits += 1
		if is_instance_valid(e) and e.has_method("jellify"):
			e.jellify()
		if e is CharacterBody2D and is_instance_valid(e) and not e.is_queued_for_deletion():
			var away := to.normalized() if to != Vector2.ZERO else _dir
			if e.move_and_collide(away * PLACEHOLDER_KNOCKBACK) != null:
				e.take_damage(f.weapon_damage("spada_gomma", PLACEHOLDER_WALL_DAMAGE))
				bonked.emit(e)
	if hits > 0:
		f.next_hit_multiplier = 1
	f.fought()
	swung.emit(hits)
	return hits

func _draw() -> void:
	var f := get_parent() as Fighter
	if f == null:
		return
	var mid := Vector2(0, -Fighter.HERO_PIVOT * 0.6)
	var half := deg_to_rad(PLACEHOLDER_ARC_DEG) * 0.5
	if windup_left > 0.0:
		# Held back over her shoulder, wobbling.
		var a := f.facing.angle() + PI - 0.5 + sin(windup_left * 40.0) * 0.15
		draw_line(mid, mid + Vector2.from_angle(a) * 46.0, PINK, 9.0)
		draw_circle(mid + Vector2.from_angle(a) * 46.0, 5.0, PINK)
	elif _show > 0.0:
		var k := 1.0 - _show / SHOW
		draw_arc(mid, PLACEHOLDER_RANGE * (0.7 + 0.3 * k), _dir.angle() - half, _dir.angle() + half, 28, Color(PINK, 1.0 - k), 9.0)
		draw_arc(mid, PLACEHOLDER_RANGE * (0.45 + 0.3 * k), _dir.angle() - half, _dir.angle() + half, 28, Color(PINK, 0.5 * (1.0 - k)), 4.0)
