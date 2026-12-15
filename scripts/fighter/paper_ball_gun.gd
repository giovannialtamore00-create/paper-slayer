extends Node2D
class_name PaperBallGun
## Palline di carta (weapon card). Lives on the fighter, in one of her attack slots.
## Hold its attack button to charge (distance and damage grow), release to shoot one paper ball straight ahead.

signal shot(ball: PaperBall)

const PLACEHOLDER_CHARGE_TIME := 1.0      # s to full charge
const PLACEHOLDER_MIN_DISTANCE := 180.0   # px, a tap
const PLACEHOLDER_MAX_DISTANCE := 520.0   # px, full charge
const PLACEHOLDER_MIN_DAMAGE := 1         # x fighter attack_damage
const PLACEHOLDER_MAX_DAMAGE := 3
const PLACEHOLDER_COOLDOWN := 0.25        # s between shots
const INK := Color(0.17, 0.29, 0.54)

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
			charge = minf(charge + delta / PLACEHOLDER_CHARGE_TIME, 1.0)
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
	ball.direction = f.facing
	ball.distance = lerpf(PLACEHOLDER_MIN_DISTANCE, PLACEHOLDER_MAX_DISTANCE, charge)
	ball.damage = f.level_damage("palline_carta",
		f.attack_damage * int(round(lerpf(PLACEHOLDER_MIN_DAMAGE, PLACEHOLDER_MAX_DAMAGE, charge))) * f.next_hit_multiplier)
	ball.fighter = f
	ball.position = f.global_position + f.facing * (Fighter.RADIUS + 8) + Vector2(0, -Fighter.HERO_PIVOT * 0.5)
	f.get_parent().add_child(ball)
	charge = 0.0
	cooldown_left = PLACEHOLDER_COOLDOWN
	f.fought()
	shot.emit(ball)
	f.use_weapon("palline")       # durability: the last shot breaks it
	return ball

func _draw() -> void:
	if not charging:
		return
	var f := _fighter()
	# Dotted aim line as long as the shot will fly, plus a ball growing in her hand.
	var from := f.facing * (Fighter.RADIUS + 8) + Vector2(0, -Fighter.HERO_PIVOT * 0.5)
	var length := lerpf(PLACEHOLDER_MIN_DISTANCE, PLACEHOLDER_MAX_DISTANCE, charge)
	var d := 0.0
	while d < length:
		draw_line(from + f.facing * d, from + f.facing * minf(d + 6, length), Color(INK, 0.6), 1.5)
		d += 14.0
	PaperBall.draw_ball(self, from, 6.0 + 5.0 * charge)
