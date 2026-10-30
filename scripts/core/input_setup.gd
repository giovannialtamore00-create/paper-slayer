extends Node
## Input map for both players, built in code so it is easy to read and change.
## Controller-first: pad 0 = Player A (fighter), pad 1 = Player B (cards).
## Keyboard fallback for testing: A = WASD / J / Space / K / L, B = arrows / Enter / Backspace / mouse.

const FIGHTER_PAD := 0
const CARDS_PAD := 1
const STICK_DEADZONE := 0.25

func _ready() -> void:
	# Player A: fighter
	_axis("fighter_left", FIGHTER_PAD, JOY_AXIS_LEFT_X, -1.0)
	_axis("fighter_right", FIGHTER_PAD, JOY_AXIS_LEFT_X, 1.0)
	_axis("fighter_up", FIGHTER_PAD, JOY_AXIS_LEFT_Y, -1.0)
	_axis("fighter_down", FIGHTER_PAD, JOY_AXIS_LEFT_Y, 1.0)
	_button("fighter_left", FIGHTER_PAD, JOY_BUTTON_DPAD_LEFT)
	_button("fighter_right", FIGHTER_PAD, JOY_BUTTON_DPAD_RIGHT)
	_button("fighter_up", FIGHTER_PAD, JOY_BUTTON_DPAD_UP)
	_button("fighter_down", FIGHTER_PAD, JOY_BUTTON_DPAD_DOWN)
	_key("fighter_left", KEY_A)
	_key("fighter_right", KEY_D)
	_key("fighter_up", KEY_W)
	_key("fighter_down", KEY_S)
	_button("fighter_attack", FIGHTER_PAD, JOY_BUTTON_X)    # Square / X
	_key("fighter_attack", KEY_J)
	_button("fighter_dash", FIGHTER_PAD, JOY_BUTTON_A)      # Cross / A
	_key("fighter_dash", KEY_SPACE)
	_button("fighter_ability", FIGHTER_PAD, JOY_BUTTON_Y)   # Triangle / Y
	_key("fighter_ability", KEY_K)
	_button("fighter_roll", FIGHTER_PAD, JOY_BUTTON_B)      # Circle / B (needs the Rotolata card)
	_key("fighter_roll", KEY_L)

	# Player B: cards
	_button("cards_left", CARDS_PAD, JOY_BUTTON_DPAD_LEFT)
	_button("cards_right", CARDS_PAD, JOY_BUTTON_DPAD_RIGHT)
	_key("cards_left", KEY_LEFT)
	_key("cards_right", KEY_RIGHT)
	_button("cards_play", CARDS_PAD, JOY_BUTTON_A)          # Cross / A
	_key("cards_play", KEY_ENTER)
	_button("cards_cancel", CARDS_PAD, JOY_BUTTON_B)        # Circle / B
	_key("cards_cancel", KEY_BACKSPACE)
	_axis("cards_cursor_left", CARDS_PAD, JOY_AXIS_LEFT_X, -1.0)
	_axis("cards_cursor_right", CARDS_PAD, JOY_AXIS_LEFT_X, 1.0)
	_axis("cards_cursor_up", CARDS_PAD, JOY_AXIS_LEFT_Y, -1.0)
	_axis("cards_cursor_down", CARDS_PAD, JOY_AXIS_LEFT_Y, 1.0)

	# Shared
	_button("restart", -1, JOY_BUTTON_START)
	_key("restart", KEY_R)

func _ensure(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, STICK_DEADZONE)

func _key(action: String, key: Key) -> void:
	_ensure(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)

func _button(action: String, device: int, button: JoyButton) -> void:
	_ensure(action)
	var ev := InputEventJoypadButton.new()
	ev.device = device
	ev.button_index = button
	InputMap.action_add_event(action, ev)

func _axis(action: String, device: int, axis: JoyAxis, dir: float) -> void:
	_ensure(action)
	var ev := InputEventJoypadMotion.new()
	ev.device = device
	ev.axis = axis
	ev.axis_value = dir
	InputMap.action_add_event(action, ev)
