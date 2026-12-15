extends Node2D
class_name PallaOmbra
## Ability given by the Palla ombra card. Lives on the fighter.
## The fighter shoots a shadow ball with its ability button (L2 / R2 / L1 / R1, the one it got), once every 10 s.

const COOLDOWN := 10.0
const PLACEHOLDER_DAMAGE := 3
const PLACEHOLDER_SPEED := 620.0
const PLACEHOLDER_RANGE_SECONDS := 1.2

var cooldown_left := 0.0

func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	var f := get_parent() as Fighter
	var action := f.ability_action("palla_ombra") if f else ""
	if f and not f.dead and cooldown_left == 0.0 and action != "" and FighterInput.pressed(action):
		shoot()
	queue_redraw()

func shoot() -> bool:
	var f := get_parent() as Fighter
	if cooldown_left > 0.0 or f == null:
		return false
	var ball := ShadowBall.new()
	ball.velocity = f.facing * PLACEHOLDER_SPEED
	ball.damage = f.level_damage("palla_ombra", PLACEHOLDER_DAMAGE)
	ball.life = PLACEHOLDER_RANGE_SECONDS
	ball.position = f.global_position + f.facing * (Fighter.RADIUS + 10)
	f.get_parent().add_child(ball)
	cooldown_left = COOLDOWN
	f.use_ability("palla_ombra")   # limited shots (BALANCE §2)
	return true

func _draw() -> void:
	# Cooldown ring above the fighter: full = ready.
	var c := Vector2(0, -Fighter.HERO_PIVOT * 2.0 - 14.0)   # above her cap (the hero art is ~60 px tall)
	var ready := cooldown_left == 0.0
	draw_circle(c, 7, Color(0.3, 0.12, 0.42) if ready else Color(0.3, 0.12, 0.42, 0.25))
	if not ready:
		var frac := 1.0 - cooldown_left / COOLDOWN
		draw_arc(c, 9, -PI / 2, -PI / 2 + TAU * frac, 24, Color(0.3, 0.12, 0.42), 2.0)
