extends Node2D
class_name Balloon
## Ability given by the Palloncino card (Act II). Lives on the fighter. Its ability button lifts her off the
## floor for a few seconds: puddles, sand, glue, slime, holes and hits that come along the floor don't touch
## her (`Fighter.floating`), and she can't attack. Limited uses.

signal floated
signal landed

const PLACEHOLDER_FLOAT_TIME := 3.0       # s in the air
const PLACEHOLDER_COOLDOWN := 6.0         # s between floats, counted from the lift-off
const RED := Color(0.88, 0.28, 0.25)

var float_left := 0.0
var cooldown_left := 0.0

func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	var f := get_parent() as Fighter
	if f == null:
		return
	if float_left > 0.0:
		float_left -= delta
		if float_left <= 0.0 or f.dead:
			land()
	else:
		var action := f.ability_action("palloncino")
		if not f.dead and action != "" and FighterInput.pressed(action):
			float_up()
	queue_redraw()

## Lifts her off the floor. False while floating, on cooldown, asleep, mid-roll or without mana.
func float_up() -> bool:
	var f := get_parent() as Fighter
	if f == null or f.dead or f.napping or f.is_rolling() or float_left > 0.0 or cooldown_left > 0.0 \
			or not f.pay_mana(Fighter.PLACEHOLDER_ACTION_MANA):
		return false
	float_left = PLACEHOLDER_FLOAT_TIME
	cooldown_left = PLACEHOLDER_COOLDOWN
	f.floating = true
	floated.emit()
	return true

## Back on her feet: one use of the ability (the last one takes it away).
func land() -> void:
	float_left = 0.0
	var f := get_parent() as Fighter
	if f:
		f.floating = false
		landed.emit()
		f.use_ability("palloncino")

func _exit_tree() -> void:
	var f := get_parent() as Fighter
	if f and float_left > 0.0:
		f.floating = false

func _draw() -> void:
	if float_left > 0.0:
		# The balloon over her head, its string down to her hand; it blinks in the last second.
		if float_left > 1.0 or fmod(float_left, 0.2) < 0.12:
			var top := Vector2(6, -Fighter.HERO_PIVOT * 2.0 - Fighter.PLACEHOLDER_FLOAT_HEIGHT - 34)
			draw_line(top + Vector2(0, 17), Vector2(4, -Fighter.HERO_PIVOT - Fighter.PLACEHOLDER_FLOAT_HEIGHT), Fighter.INK, 1.5)
			draw_set_transform(top, 0.0, Vector2(1.0, 1.2))
			draw_circle(Vector2.ZERO, 14.0, RED)
			draw_arc(Vector2.ZERO, 14.0, 0, TAU, 20, Fighter.INK, 2.0, true)
			draw_set_transform(Vector2.ZERO)
		# Her shadow stays on the floor.
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 16.0, Color(0.35, 0.32, 0.27, 0.3))
		draw_set_transform(Vector2.ZERO)
		return
	# Cooldown ring under the fighter: full = ready.
	var c := Vector2(-18, Fighter.RADIUS + 12)
	var ready := cooldown_left == 0.0
	draw_circle(c, 5, RED if ready else Color(RED, 0.25))
	if not ready:
		draw_arc(c, 8, -PI / 2, -PI / 2 + TAU * (1.0 - cooldown_left / PLACEHOLDER_COOLDOWN), 20, RED, 2.0)
