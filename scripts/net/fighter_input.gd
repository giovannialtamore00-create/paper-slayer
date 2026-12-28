extends RefCounted
class_name FighterInput
## The fighter's controls for this tick: the Net autoload's online input, or Input when playing locally.
## Looks Net up by node so fighter scripts don't depend on the autoload at compile time (tests).

static func vector() -> Vector2:
	var net := _net()
	return net.fighter_vector() if net else Input.get_vector("fighter_left", "fighter_right", "fighter_up", "fighter_down")

static func pressed(action: String) -> bool:
	var net := _net()
	return net.fighter_pressed(action) if net else Input.is_action_just_pressed(action)

static func held(action: String) -> bool:
	var net := _net()
	return net.fighter_held(action) if net else Input.is_action_pressed(action)

## Where she aims an attack: a direction, or ZERO = not aiming with the mouse. Online it comes with the fighter
## player's input, so both games aim at the same spot; locally it is this computer's mouse.
static func aim(fighter: Fighter) -> Vector2:
	var net := _net()
	if net and net.running:
		return net.fighter_aim()
	if not fighter.aim_with_mouse or not fighter.is_inside_tree():
		return Vector2.ZERO
	var to := fighter.get_global_mouse_position() - fighter.global_position
	return to.normalized() if to.length() > 4.0 else fighter.facing

static func _net() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Net")
