extends Node
## Online play for 2 players. Autoload name: Net (runs before every game node each physics tick).
## Lockstep: both games run the same simulation. Every tick each game sends only its own player's
## input (fighter stick + buttons, or the card plays) for INPUT_DELAY ticks ahead; a tick runs on
## both sides only when both inputs for it are there, otherwise the game waits (tree paused).
## Same seed + same inputs = same game. Every HASH_EVERY ticks both compare a state hash; if they
## differ, the guest takes the host's numbers (fighter, mana, mobs).
## Local mode (default, and in tests): everything reads Input directly, nothing here runs.

signal lobby_status(text: String)

enum Mode { LOCAL, ONLINE }

const ROLE_FIGHTER := "fighter"
const ROLE_CARDS := "cards"
const MENU_SCENE := "res://scenes/menu.tscn"
const GAME_SCENE := "res://scenes/level_1.tscn"
const PLACEHOLDER_INPUT_DELAY := 4      # ticks (1 tick = 1/60 s): input lag that hides the connection's delay
const HASH_EVERY := 30                  # ticks between state checks
const WAIT_SHOW := 0.35                 # s stuck before "Waiting for partner…" shows
const LEFT_AFTER := 8.0                 # s without any packet = partner gone
const PING_EVERY := 1.0
const BUTTONS := ["fighter_attack", "fighter_dash", "fighter_ability", "fighter_roll"]

var mode := Mode.LOCAL
var role := ""                 # this player's role online
var is_host := false
var code := ""
var link                       # NetLink, or a fake one in tests (untyped on purpose)
var game_seed := 0
var running := false           # lockstep active (online game scene is up)
var tick := 0                  # next tick to simulate
var current_tick := -1         # tick being simulated right now
var stall := 0.0               # s the game has been waiting for the partner
var silence := 0.0             # s since the last packet
var partner_left := false
var ping_ms := -1
var desyncs := 0
var corrections := 0

var _sent_tick := 0
var _local := {}               # tick -> frame [tick, qx, qy, buttons, cmds]
var _remote := {}
var _held_buttons := 0
var _cur_dir := Vector2.ZERO
var _cur_buttons := 0
var _pending_cmds: Array = []
var _main: Node
var _seed_counter := 0
var _hashes := {}              # tick -> own hash
var _remote_hashes := {}       # tick -> [hash, snapshot]
var _ping_left := 0.0
var _started := false          # lobby: game scene requested
var _ui: CanvasLayer
var _wait_label: Label
var _status_label: Label
var _menu_button: Button
var _js_cb := []
var url_start_used := false   # menu: ?host= / ?join= test shortcuts run once per page load

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -1000
	_build_ui()
	_setup_js_hooks()

var online: bool:
	get: return mode == Mode.ONLINE

# ---------- lobby ----------

func host(my_role: String) -> void:
	_reset_session()
	role = my_role
	is_host = true
	code = NetLink.random_code()
	for arg in _url_args():
		if arg.begins_with("code="):      # tests pick their own room code
			code = NetLink.clean_code(arg.trim_prefix("code="))
	link = NetLink.new()
	link.status_changed.connect(func(t): lobby_status.emit(t))
	link.open(code)

func join(room_code: String) -> void:
	_reset_session()
	is_host = false
	code = NetLink.clean_code(room_code)
	link = NetLink.new()
	link.status_changed.connect(func(t): lobby_status.emit(t))
	link.join(code)

## Starts lockstep over an already open link (also used by tests with a fake link).
func start_with_link(l, host_side: bool, my_role: String, the_seed: int) -> void:
	_reset_session()
	link = l
	is_host = host_side
	role = my_role
	game_seed = the_seed
	mode = Mode.ONLINE

func _reset_session() -> void:
	if link:
		link.close()
	link = null
	mode = Mode.LOCAL
	running = false
	partner_left = false
	_started = false
	tick = 0
	current_tick = -1
	_sent_tick = 0
	_local.clear()
	_remote.clear()
	_hashes.clear()
	_remote_hashes.clear()
	_pending_cmds.clear()
	_held_buttons = 0
	_cur_dir = Vector2.ZERO
	_cur_buttons = 0
	stall = 0.0
	silence = 0.0
	ping_ms = -1
	desyncs = 0
	corrections = 0
	get_tree().paused = false
	InputSetup.build()      # back to the local 2-player controls

## Back to the menu, closing the connection.
func leave() -> void:
	if link and link.is_open():
		_send([&"B"])
	_reset_session()
	_update_ui()
	get_tree().change_scene_to_file(MENU_SCENE)

func _begin_game() -> void:
	_started = true
	mode = Mode.ONLINE
	get_tree().change_scene_to_file(GAME_SCENE)

# ---------- game side ----------

## Called by the game root when the level is ready. root must have execute_command(cmd),
## state_hash() -> int, snapshot() -> Array, apply_snapshot(snap).
func attach(root: Node) -> void:
	_main = root
	_seed_counter = 0
	if online:
		running = true
		InputSetup.any_pad_for("fighter_" if role == ROLE_FIGHTER else "cards_")

func detach(root: Node) -> void:
	if _main == root:
		_main = null
		running = false

## A different but shared seed for each thing that needs randomness (deck, Mudino...). Same order on both sides.
func next_seed() -> int:
	_seed_counter += 1
	return hash([game_seed, _seed_counter]) & 0x7fffffff

func controls_cards() -> bool:
	return not running or role == ROLE_CARDS

func fighter_vector() -> Vector2:
	if not running:
		return Input.get_vector("fighter_left", "fighter_right", "fighter_up", "fighter_down")
	return _cur_dir

func fighter_pressed(action: String) -> bool:
	if not running:
		return Input.is_action_just_pressed(action)
	return _cur_buttons & (1 << BUTTONS.find(action)) != 0

## Card plays etc.: run on both games at the same tick.
func queue_command(cmd: Dictionary) -> void:
	_pending_cmds.append(cmd)

# ---------- tick ----------

func _physics_process(delta: float) -> void:
	if link == null:
		return
	_receive(delta)
	if mode == Mode.ONLINE and not running:
		return                        # game scene still loading
	if not running:
		_lobby_step()
		return
	_ping_left -= delta
	if _ping_left <= 0.0:
		_ping_left = PING_EVERY
		_send([&"P", Time.get_ticks_msec()])
	if partner_left:
		get_tree().paused = true
		_update_ui()
		return
	_collect_local_buttons()
	while _sent_tick < tick + PLACEHOLDER_INPUT_DELAY:
		_send_frame(_sent_tick)
		_sent_tick += 1
	if _remote.has(tick):
		_run_tick()
	else:
		get_tree().paused = true
		stall += delta
	_update_ui()

func _lobby_step() -> void:
	if is_host and link.is_open() and not _started:
		game_seed = randi() & 0x7fffffff
		_send([&"S", game_seed, ROLE_CARDS if role == ROLE_FIGHTER else ROLE_FIGHTER])
		_begin_game()

func _run_tick() -> void:
	var mine: Array = _local[tick]
	var theirs: Array = _remote[tick]
	var f: Array = mine if role == ROLE_FIGHTER else theirs
	_cur_dir = Vector2(f[1] / 127.0, f[2] / 127.0)
	_cur_buttons = f[3]
	get_tree().paused = false
	stall = 0.0
	current_tick = tick
	if tick % HASH_EVERY == 0 and _main:
		_check_state()
	var host_frame: Array = mine if is_host else theirs
	var guest_frame: Array = theirs if is_host else mine
	for cmd in host_frame[4] + guest_frame[4]:
		if _main:
			_main.execute_command(cmd)
	_local.erase(tick)
	_remote.erase(tick)
	tick += 1

func _collect_local_buttons() -> void:
	if role != ROLE_FIGHTER:
		return
	for i in BUTTONS.size():
		if Input.is_action_just_pressed(BUTTONS[i]):
			_held_buttons |= 1 << i

func _send_frame(t: int) -> void:
	var qx := 0
	var qy := 0
	var buttons := 0
	if role == ROLE_FIGHTER:
		var d := Input.get_vector("fighter_left", "fighter_right", "fighter_up", "fighter_down")
		qx = roundi(d.x * 127.0)
		qy = roundi(d.y * 127.0)
		buttons = _held_buttons
		_held_buttons = 0
	var frame := [t, qx, qy, buttons, _pending_cmds.duplicate()]
	_pending_cmds.clear()
	_local[t] = frame
	_send([&"F"] + frame)

func _send(msg: Array) -> void:
	if link:
		link.send(var_to_bytes(msg))

func _receive(delta: float) -> void:
	var packets: Array = link.poll(delta)
	if packets.is_empty():
		silence += delta
	else:
		silence = 0.0
	for p in packets:
		var msg = bytes_to_var(p)
		if not (msg is Array) or msg.is_empty():
			continue
		match msg[0]:
			&"F":
				_remote[msg[1]] = msg.slice(1)
			&"S":
				game_seed = msg[1]
				role = msg[2]
				_begin_game()
			&"P":
				_send([&"Q", msg[1]])
			&"Q":
				ping_ms = Time.get_ticks_msec() - int(msg[1])
			&"H":
				_remote_hashes[msg[1]] = [msg[2], msg[3]]
				_compare_hash(msg[1])
			&"B":
				partner_left = true
	if running and (silence > LEFT_AFTER or link.is_lost()):
		partner_left = true

# ---------- keeping both games the same ----------

func _check_state() -> void:
	var h: int = _main.state_hash()
	_hashes[tick] = h
	_send([&"H", tick, h, _main.snapshot() if is_host else null])
	_compare_hash(tick)

func _compare_hash(t: int) -> void:
	if not (_hashes.has(t) and _remote_hashes.has(t)):
		return
	var theirs: Array = _remote_hashes[t]
	if _hashes[t] != theirs[0]:
		desyncs += 1
		if not is_host and theirs[1] != null and _main:
			_main.apply_snapshot(theirs[1])
			corrections += 1
	_hashes.erase(t)
	_remote_hashes.erase(t)

# ---------- screen ----------

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 100
	add_child(_ui)
	_status_label = Label.new()
	_status_label.position = Vector2(16, 96)
	_status_label.add_theme_color_override("font_color", Color(0.17, 0.29, 0.54, 0.8))
	_status_label.add_theme_font_size_override("font_size", 13)
	_ui.add_child(_status_label)
	var center := CenterContainer.new()      # middle of the screen whatever its size
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(center)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(box)
	_wait_label = Label.new()
	_wait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wait_label.add_theme_color_override("font_color", Color(0.85, 0.2, 0.2))
	_wait_label.add_theme_font_size_override("font_size", 26)
	box.add_child(_wait_label)
	_menu_button = Button.new()
	_menu_button.text = "Back to menu"
	_menu_button.custom_minimum_size = Vector2(150, 40)
	_menu_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_menu_button.pressed.connect(leave)
	box.add_child(_menu_button)
	_update_ui()

func _update_ui() -> void:
	if _ui == null:
		return
	_status_label.visible = running
	_wait_label.visible = running and (partner_left or stall > WAIT_SHOW)
	_menu_button.visible = running and partner_left
	if not running:
		return
	_status_label.text = "Online · room %s · you: %s · ping %s" % [code, "Fighter" if role == ROLE_FIGHTER else "Cards",
		("%d ms" % ping_ms) if ping_ms >= 0 else "…"]
	if desyncs > 0:
		_status_label.text += " · resynced %d" % corrections
	_wait_label.text = "Your partner left" if partner_left else "Waiting for partner…"

# ---------- browser test hooks ----------

func _url_args() -> Array:
	if not OS.has_feature("web"):
		return []
	var search := str(JavaScriptBridge.eval("location.search", true))
	return search.trim_prefix("?").split("&", false)

## window.psPress(action) / psRelease(action) / psCard(i, x, y); window.psState holds a JSON summary.
func _setup_js_hooks() -> void:
	if not OS.has_feature("web"):
		return
	var w = JavaScriptBridge.get_interface("window")
	var press = JavaScriptBridge.create_callback(func(args): Input.action_press(str(args[0])))
	var release = JavaScriptBridge.create_callback(func(args): Input.action_release(str(args[0])))
	var card = JavaScriptBridge.create_callback(func(args):
		if _main and _main.has_method("debug_play"):
			_main.debug_play(int(args[0]), Vector2(float(args[1]), float(args[2]))))
	_js_cb = [press, release, card]
	w.psPress = press
	w.psRelease = release
	w.psCard = card

func _process(_delta: float) -> void:
	if not OS.has_feature("web") or Engine.get_process_frames() % 10 != 0:
		return
	var s := {"mode": "online" if online else "local", "running": running, "role": role, "code": code,
		"tick": tick, "stall": stall, "left": partner_left, "ping": ping_ms, "desyncs": desyncs,
		"lobby": link.state if link else -1, "error": link.error if link else "",
		"ws": link._ws.get_ready_state() if link and link._ws else -1, "phys": Engine.get_physics_frames()}
	if _main and _main.has_method("debug_state"):
		s.merge(_main.debug_state())
	JavaScriptBridge.get_interface("window").psState = JSON.stringify(s)
