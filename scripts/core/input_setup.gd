extends Node
## Input map for both players, built in code so it is easy to read and change.
## Controller-first: pad 0 = Player A (fighter), pad 1 = Player B (cards).
## Keyboard fallback for testing: A = WASD / left click K L (attacks) / Space / U I O P (abilities) / E (talk), B = arrows / Enter / Backspace / mouse.

const FIGHTER_PAD := 0
const CARDS_PAD := 1
const STICK_DEADZONE := 0.25

func _ready() -> void:
	build()

## Online each player has one machine: that player's actions take any controller (pad 0 or 1).
## Calling build() again restores the local 2-player map.
func any_pad_for(prefix: String) -> void:
	for action in InputMap.get_actions():
		if not str(action).begins_with(prefix):
			continue
		for ev in InputMap.action_get_events(action):
			if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
				var copy: InputEvent = ev.duplicate()
				copy.device = -1
				InputMap.action_erase_event(action, ev)
				InputMap.action_add_event(action, copy)

func build() -> void:
	for action in InputMap.get_actions():
		var a := str(action)
		if a.begins_with("fighter_") or a.begins_with("cards_") or a == "restart":
			InputMap.erase_action(action)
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
	# One button for the weapon in her hand (weapon cards and Cambio arma change it).
	_button("fighter_attack_1", FIGHTER_PAD, JOY_BUTTON_X)  # Square / X
	# Mouse: left click presses attack 1 (fighter.gd _unhandled_input), so clicks the card hand uses never swing.
	_button("fighter_dash", FIGHTER_PAD, JOY_BUTTON_A)      # Cross / A
	_key("fighter_dash", KEY_SPACE)
	# Abilities 1-4 (ability cards fill them in order).
	_axis("fighter_ability_1", FIGHTER_PAD, JOY_AXIS_TRIGGER_LEFT, 1.0)    # L2
	_key("fighter_ability_1", KEY_U)
	_button("fighter_ability_1", FIGHTER_PAD, JOY_BUTTON_Y)                # Triangle / Y too
	_key("fighter_ability_1", KEY_K)
	_axis("fighter_ability_2", FIGHTER_PAD, JOY_AXIS_TRIGGER_RIGHT, 1.0)   # R2
	_key("fighter_ability_2", KEY_I)
	_button("fighter_ability_2", FIGHTER_PAD, JOY_BUTTON_B)                # Circle / B too
	_key("fighter_ability_2", KEY_L)
	_button("fighter_ability_3", FIGHTER_PAD, JOY_BUTTON_LEFT_SHOULDER)    # L1
	_key("fighter_ability_3", KEY_O)
	_button("fighter_ability_4", FIGHTER_PAD, JOY_BUTTON_RIGHT_SHOULDER)   # R1
	_key("fighter_ability_4", KEY_P)
	_button("fighter_interact", FIGHTER_PAD, JOY_BUTTON_BACK)               # Select / Share: talk to NPCs
	_key("fighter_interact", KEY_E)

	# Player B: cards
	_button("cards_left", CARDS_PAD, JOY_BUTTON_DPAD_LEFT)
	_button("cards_right", CARDS_PAD, JOY_BUTTON_DPAD_RIGHT)
	_axis("cards_left", CARDS_PAD, JOY_AXIS_LEFT_X, -1.0)    # the stick too (one step per push)
	_axis("cards_right", CARDS_PAD, JOY_AXIS_LEFT_X, 1.0)
	_key("cards_left", KEY_LEFT)
	_key("cards_right", KEY_RIGHT)
	_button("cards_play", CARDS_PAD, JOY_BUTTON_A)          # Cross / A
	_key("cards_play", KEY_ENTER)
	_button("cards_cancel", CARDS_PAD, JOY_BUTTON_B)        # Circle / B
	_key("cards_cancel", KEY_BACKSPACE)
	_button("cards_draw", CARDS_PAD, JOY_BUTTON_Y)          # Triangle / Y: buy a card (mana)
	_key("cards_draw", KEY_UP)
	_button("cards_shred", CARDS_PAD, JOY_BUTTON_X)         # Square / X: shred the whole hand (heals the fighter)
	_key("cards_shred", KEY_DOWN)
	_axis("cards_cursor_left", CARDS_PAD, JOY_AXIS_LEFT_X, -1.0)
	_axis("cards_cursor_right", CARDS_PAD, JOY_AXIS_LEFT_X, 1.0)
	_axis("cards_cursor_up", CARDS_PAD, JOY_AXIS_LEFT_Y, -1.0)
	_axis("cards_cursor_down", CARDS_PAD, JOY_AXIS_LEFT_Y, 1.0)

	# Shared
	_key("restart", KEY_R)                                  # pad: Restart is in the pause menu
	_button("pause", -1, JOY_BUTTON_START)                  # Start / Options: pause menu
	_key("pause", KEY_ESCAPE)
	# Sound (keyboard only): M on/off, - / = volume, 0 sound board (F9 is the boss jump, F11 is browser fullscreen)
	_key("sound_mute", KEY_M)
	_key("sound_down", KEY_MINUS)
	_key("sound_up", KEY_EQUAL)
	_key("sound_board", KEY_0)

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
