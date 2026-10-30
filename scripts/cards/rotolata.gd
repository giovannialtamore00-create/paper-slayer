extends Node2D
class_name Rotolata
## Ability given by the Rotolata card. Lives on the fighter.
## The fighter rolls with its ability button (L2 / R2 / L1 / R1, the one it got): see Fighter.roll().

const PLACEHOLDER_COOLDOWN := 1.5

var cooldown_left := 0.0

func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	var f := get_parent() as Fighter
	var action := f.ability_action("rotolata") if f else ""
	if f and not f.dead and action != "" and Input.is_action_just_pressed(action):
		do_roll(Input.get_vector("fighter_left", "fighter_right", "fighter_up", "fighter_down"))
	queue_redraw()

func do_roll(direction := Vector2.ZERO) -> bool:
	var f := get_parent() as Fighter
	if cooldown_left > 0.0 or f == null or not f.roll(direction):
		return false
	cooldown_left = PLACEHOLDER_COOLDOWN
	return true

func _draw() -> void:
	# Cooldown ring under the fighter: full = ready.
	var c := Vector2(0, Fighter.RADIUS + 12)
	var ready := cooldown_left == 0.0
	var col := Color(0.62, 0.42, 0.12)
	draw_circle(c, 5, col if ready else Color(col, 0.25))
	if not ready:
		draw_arc(c, 8, -PI / 2, -PI / 2 + TAU * (1.0 - cooldown_left / PLACEHOLDER_COOLDOWN), 20, col, 2.0)
