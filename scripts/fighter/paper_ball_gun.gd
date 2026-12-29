extends Node2D
class_name PaperBallGun
## Palline di carta (weapon card). Lives on the fighter; works while it is the weapon in her hand.
## Hold its attack button to charge (distance and damage grow), release to shoot one paper ball from her hand
## through the cursor (or straight where she faces). Levels make it charge and shoot faster.

signal shot(ball: PaperBall)

const PLACEHOLDER_CHARGE_TIME := 0.8      # s to full charge
const PLACEHOLDER_MIN_DISTANCE := 180.0   # px, a tap
const PLACEHOLDER_MAX_DISTANCE := 520.0   # px, full charge
const PLACEHOLDER_MIN_DAMAGE := 0.8        # x fighter attack_damage
const PLACEHOLDER_MAX_DAMAGE := 2.5
const PLACEHOLDER_ACT2_MIN_DAMAGE := 1.0
const PLACEHOLDER_ACT2_MAX_DAMAGE := 3.2
const PLACEHOLDER_COOLDOWN := 0.25        # s between shots
const INK := Color(0.17, 0.29, 0.54)
const HAND := Vector2(0, -Fighter.HERO_PIVOT * 0.5)   # where the ball leaves from, above her feet

var charging := false
var charge := 0.0                         # 0..1
var cooldown_left := 0.0

func _fighter() -> Fighter:
	return get_parent() as Fighter

func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	var f := _fighter()
	if f == null:
		return
	var action := f.weapon_action("palline")
	if f.dead or action == "" or f.is_dashing() or f.is_rolling():
		charging = false
		charge = 0.0
	elif FighterInput.held(action):
		if charging:
			charge = minf(charge + delta * f.level_speed("palline_carta") / PLACEHOLDER_CHARGE_TIME, 1.0)
		elif cooldown_left == 0.0:
			charging = true
			charge = 0.0
	elif charging:
		release()
	queue_redraw()

## Shoots with the current charge. Null if not charging, or no mana for the shot (the charge is lost).
func release() -> PaperBall:
	if not charging:
		return null
	var f := _fighter()
	charging = false
	if not f.pay_mana(Fighter.PLACEHOLDER_HIT_MANA):
		charge = 0.0
		return null
	f.aim()
	var ball := PaperBall.new()
	ball.direction = f.aim_from(HAND)
	ball.distance = lerpf(PLACEHOLDER_MIN_DISTANCE, PLACEHOLDER_MAX_DISTANCE, charge)
	var low := PLACEHOLDER_ACT2_MIN_DAMAGE if f.act >= 2 else PLACEHOLDER_MIN_DAMAGE
	var high := PLACEHOLDER_ACT2_MAX_DAMAGE if f.act >= 2 else PLACEHOLDER_MAX_DAMAGE
	ball.damage = f.weapon_damage("palline_carta", f.attack_damage * lerpf(low, high, charge) * f.next_hit_multiplier)
	ball.pierce = f.has_node("Effect_trapassanti")
	if f.has_node("Effect_infuocate"):
		ball.burn = f.level_damage("infuocate", CardLibrary.PLACEHOLDER_BURN_DAMAGE)
	ball.oily = f.has_node("Effect_oliate")
	ball.fighter = f
	ball.position = f.global_position + HAND + ball.direction * (Fighter.RADIUS + 8)
	f.get_parent().add_child(ball)
	charge = 0.0
	cooldown_left = PLACEHOLDER_COOLDOWN / f.level_speed("palline_carta")
	f.fought()
	shot.emit(ball)
	return ball

func _draw() -> void:
	if not charging:
		return
	var f := _fighter()
	# Dotted aim line as long as the shot will fly, plus a ball growing in her hand.
	var dir := f.aim_from(HAND)
	var from := HAND + dir * (Fighter.RADIUS + 8)
	var length := lerpf(PLACEHOLDER_MIN_DISTANCE, PLACEHOLDER_MAX_DISTANCE, charge)
	var d := 0.0
	while d < length:
		draw_line(from + dir * d, from + dir * minf(d + 6, length), Color(INK, 0.6), 1.5)
		d += 14.0
	PaperBall.draw_ball(self, from, 6.0 + 5.0 * charge)
