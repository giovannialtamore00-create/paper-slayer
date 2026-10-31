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

static func _net() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Net")
