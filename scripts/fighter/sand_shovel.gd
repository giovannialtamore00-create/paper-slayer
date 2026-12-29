extends Node2D
class_name SandShovel
## Paletta (Act II weapon card). Lives on the fighter; works while it is the weapon in her hand.
## Its button flings sand in a cone in front of her: every mob it hits is blinded for a moment (it wanders and
## does not attack; then it is immune for a while, Mob.sand()). No damage at level 1, +1 per level above.
## Each fling costs mana.

signal flung(hits: int)

const PLACEHOLDER_RANGE := 130.0          # px from the fighter's centre
const PLACEHOLDER_ARC_DEG := 80.0         # cone in front of her
const PLACEHOLDER_DAMAGE := 2.1
const PLACEHOLDER_COOLDOWN := 0.8         # s between flings
const SHOW := 0.3                         # s the sand cloud stays drawn
const SAND := Color(0.86, 0.72, 0.42)

var cooldown_left := 0.0
var _show := 0.0
var _dir := Vector2.RIGHT

func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	_show = maxf(_show - delta, 0.0)
	var f := get_parent() as Fighter
	var action := f.weapon_action("paletta") if f else ""
	if f and not f.dead and action != "" and FighterInput.pressed(action):
		fling()
	queue_redraw()

## Flings sand where she faces. Returns how many mobs were blinded, -1 if nothing was flung
## (cooldown, mid-dash, no mana).
func fling() -> int:
	var f := get_parent() as Fighter
	if f == null or cooldown_left > 0.0 or f.is_dashing() or f.is_rolling() \
			or not f.pay_mana(Fighter.PLACEHOLDER_HEAVY_MANA):
		return -1
	cooldown_left = PLACEHOLDER_COOLDOWN
	_dir = f.facing
	_show = SHOW
	var hits := 0
	var damage := f.weapon_damage("paletta", PLACEHOLDER_DAMAGE)
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Node2D and e.has_method("take_damage")) or e.is_queued_for_deletion():
			continue
		var to: Vector2 = e.global_position - f.global_position
		if to.length() - Mob.pad_of(e) > PLACEHOLDER_RANGE:
			continue
		if to.length() <= Mob.radius_of(e) or absf(_dir.angle_to(to)) <= deg_to_rad(PLACEHOLDER_ARC_DEG) * 0.5:
			if e.has_method("sand") and e.sand():
				hits += 1
			e.take_damage(damage)
	f.fought()
	flung.emit(hits)
	return hits

func _draw() -> void:
	if _show <= 0.0:
		return
	# A puff of sand grains spreading out through the cone.
	var k := 1.0 - _show / SHOW
	var half := deg_to_rad(PLACEHOLDER_ARC_DEG) * 0.5
	var from := Vector2(0, -Fighter.HERO_PIVOT * 0.5)
	for i in 28:
		var a := _dir.angle() + lerpf(-half, half, fmod(i * 0.381, 1.0))
		var d := PLACEHOLDER_RANGE * (0.25 + 0.75 * fmod(i * 0.618, 1.0)) * (0.4 + 0.6 * k)
		draw_circle(from + Vector2.from_angle(a) * d, 2.0 + (i % 3), Color(SAND, 1.0 - k))
