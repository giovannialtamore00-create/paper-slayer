extends Node
## Online play for 2 players. Autoload name: Net (runs before every game node each physics tick).
## Lockstep: both games run the same simulation. Every tick each game sends only its own player's
## input (fighter stick + buttons, or the card plays) for INPUT_DELAY ticks ahead; a tick runs on
## both sides only when both inputs for it are there, otherwise the game waits (tree paused).
## Same seed + same inputs = same game. Every HASH_EVERY ticks both compare a state hash; if they
## differ, the guest takes the host's numbers (fighter, mana, mobs).
## Partner gone (crash, lag, Back to menu): the game waits and the player still in takes the room code
## back (becomes host if the host crashed; joins instead if the partner still holds it). When the
## partner rejoins with the same code, the host sends its progress (main.progress()) and both games
## restart from it: same floor, cleared rooms, deck, mana, fighter stats; the room being fought resets.
## Start lobby: after the code is entered both wait on the menu's lobby screen; the level loads only
## when the host presses Start (start_game()), on both games at tick 0.
## Away from the browser tab: the browser stops drawing hidden pages, which would stop the whole game (the
## partner hears nothing for LEFT_AFTER s = "gone"). While connected, KEEP_ALIVE_JS keeps it running.
## Local mode (default, and in tests): everything reads Input directly, nothing here runs.

signal lobby_status(text: String)

enum Mode { LOCAL, ONLINE }

const ROLE_FIGHTER := "fighter"
const ROLE_CARDS := "cards"
const MENU_SCENE := "res://scenes/menu.tscn"
const GAME_SCENE := "res://scenes/level_1.tscn"
const ACT2_SCENE := "res://scenes/level_2.tscn"
const ACT3_SCENE := "res://scenes/level_3.tscn"    # Act III stub (one empty classroom)
const PLACEHOLDER_INPUT_DELAY := 4      # ticks (1 tick = 1/60 s): smallest input lag that hides the connection's delay
const PLACEHOLDER_MAX_INPUT_DELAY := 15 # ticks (250 ms): the most input lag a slow connection gets
const DELAY_MARGIN := 2                 # ticks on top of half the worst recent ping (covers jitter)
const STALL_FRAMES := 3                 # frames waiting in a row before the delay grows
const SHRINK_HOLD := 8.0                # s after a stall during which the delay does not shrink
const PING_SAMPLES := 5                # recent pings looked at (the worst one counts)
const HASH_EVERY := 30                  # ticks between state checks
const WAIT_SHOW := 0.35                 # s stuck before "Waiting for partner…" shows
const LEFT_AFTER := 8.0                 # s without any packet = partner gone
const PLACEHOLDER_LOAD_WAIT := 60.0     # s the partner may take to load the level (no tick run yet) before counting as gone
const PING_EVERY := 1.0
const PLACEHOLDER_RETRY_EVERY := 2.0    # s between tries to get the room code back
const PLACEHOLDER_MAX_TRIES := 150      # about 5 min of tries, then "Couldn't reconnect"
const BUTTONS := ["fighter_attack_1", "fighter_dash",
	"fighter_ability_1", "fighter_ability_2", "fighter_ability_3", "fighter_ability_4", "fighter_interact"]
## The engine asks the browser for each next frame (requestAnimationFrame); a hidden page never gets one.
## psKeepAlive(true): a small background worker (browsers don't slow those down) hands out the frames instead
## whenever the browser hasn't for 250 ms. Back on the tab, the browser's own frames take over again.
const KEEP_ALIVE_JS := """
(function () {
	if (window.psKeepAlive) return;
	const real = window.requestAnimationFrame.bind(window);
	const waiting = new Map();
	let id = 0, asked = false, lastReal = performance.now(), worker = null;
	function run(t) {
		const list = Array.from(waiting.values());
		waiting.clear();
		for (const f of list) f(t);
	}
	window.requestAnimationFrame = function (f) {
		waiting.set(++id, f);
		if (!asked) {
			asked = true;
			real(function (t) { asked = false; lastReal = performance.now(); run(t); });
		}
		return id;
	};
	window.cancelAnimationFrame = function (i) { waiting.delete(i); };
	window.psKeepAlive = function (on) {
		if (on === (worker !== null)) return;
		if (!on) { worker.terminate(); worker = null; return; }
		const url = URL.createObjectURL(new Blob(["onmessage = () => setTimeout(() => postMessage(0), 14);"]));
		const w = worker = new Worker(url);
		w.onmessage = function () {
			if (worker !== w) return;
			try { if (performance.now() - lastReal > 250) run(performance.now()); }
			finally { w.postMessage(0); }
		};
		w.postMessage(0);
	};
})();
"""
const HELD_SHIFT := 16                  # bits 16+ of a frame's buttons = held down (bits 0+ = just pressed)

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
var left_reason := ""          # why the partner counted as gone (shown on screen)
var ping_ms := -1
var input_delay := PLACEHOLDER_INPUT_DELAY   # ticks; grows with a slow connection (else the game keeps waiting)
var _pings: Array[int] = []
var _stall_run := 0            # physics frames waiting in a row
var _no_shrink_until := 0      # ms timestamp
var desyncs := 0
var corrections := 0
var gave_up := false           # reconnect tries used up
var bot_cards := false         # solo play: the computer plays the cards (set by the menu, offline only)
var bot_fighter := false       # solo play: the computer fights (set by the menu, offline only)
var bot_driving := false       # the Fighter bot holds the pad right now (FighterInput reads the three below)
var bot_dir := Vector2.ZERO
var bot_just := {}             # action -> true: pressed this tick
var bot_held := {}
var resume_progress = null     # rejoin: progress the next game scene starts from (main reads it)
var link_factory := func(): return NetLink.new()   # tests swap in a fake link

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
var _code_label: Label
var _menu_button: Button
var _rehost := false           # reconnecting: true = holding the room code, false = joining the partner
var _tries := 0
var _retry_left := 0.0
var _js_cb := []
var _kept_alive := false       # browser: the game goes on while its tab is hidden
var url_start_used := false   # menu: ?host= / ?join= test shortcuts run once per page load
var lobby_partner := false    # lobby: both players connected, waiting for the host's Start
var stalled_frames := 0       # test counter: physics frames spent waiting for the partner
var _test_lag := 0.0          # browser tests: ?lag=ms&jitter=ms delays every packet we send (fake internet)
var _test_jitter := 0.0
var _test_out := []           # [release time ms, bytes], released in order
var _test_rng := RandomNumberGenerator.new()   # own dice: the game's randf() must not change in tests
var test_log = null           # sync probe: Dictionary tick -> [qx, qy, buttons] of every fighter frame sent
var test_feed = null          # sync probe: Dictionary tick -> [qx, qy, buttons] replayed instead of the keys
var reopening := false        # lobby: the guest left, the host is opening the same room code again

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -1000
	_build_ui()
	_setup_js_hooks()
	for arg in _url_args():
		if arg.begins_with("lag="):
			_test_lag = float(arg.trim_prefix("lag="))
		elif arg.begins_with("jitter="):
			_test_jitter = float(arg.trim_prefix("jitter="))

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
	link = _make_link()
	link.open(code)

func join(room_code: String) -> void:
	_reset_session()
	is_host = false
	code = NetLink.clean_code(room_code)
	link = _make_link()
	link.join(code)

func _make_link():
	var l = link_factory.call()
	l.status_changed.connect(func(t): lobby_status.emit(t))
	return l

## Starts lockstep over an already open link (also used by tests with a fake link).
func start_with_link(l, host_side: bool, my_role: String, the_seed: int) -> void:
	_reset_session()
	link = l
	is_host = host_side
	role = my_role
	game_seed = the_seed
	mode = Mode.ONLINE

func _reset_session() -> void:
	bot_cards = false
	bot_fighter = false
	bot_driving = false
	if link:
		link.close()
	link = null
	mode = Mode.LOCAL
	running = false
	_started = false
	lobby_partner = false
	reopening = false
	resume_progress = null
	_clear_lockstep()
	ping_ms = -1
	input_delay = PLACEHOLDER_INPUT_DELAY
	_pings.clear()
	_stall_run = 0
	_no_shrink_until = 0
	desyncs = 0
	corrections = 0
	InputSetup.build()      # back to the local 2-player controls

## Lockstep back to tick 0 (new session, or both games restarting after a rejoin).
func _clear_lockstep() -> void:
	partner_left = false
	gave_up = false
	_tries = 0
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
	get_tree().paused = false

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
	var act: int = resume_progress.get("act", 1) if resume_progress is Dictionary else 1   # rejoin: back in the same act
	get_tree().change_scene_to_file(scene_for_act(act))

func scene_for_act(act: int) -> String:
	return {2: ACT2_SCENE, 3: ACT3_SCENE}.get(act, GAME_SCENE)

# ---------- game side ----------

## Called by the game root when the level is ready. root must have execute_command(cmd),
## state_hash() -> int, snapshot() -> Array, apply_snapshot(snap).
func attach(root: Node) -> void:
	_main = root
	_seed_counter = 0
	if online:
		running = true
		silence = 0.0          # our own level loading is not the partner's silence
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
	if bot_driving:
		return bot_dir
	if not running:
		return Input.get_vector("fighter_left", "fighter_right", "fighter_up", "fighter_down")
	return _cur_dir

func fighter_pressed(action: String) -> bool:
	if bot_driving:
		return bot_just.has(action)
	if not running:
		return Input.is_action_just_pressed(action)
	var i := BUTTONS.find(action)
	return i >= 0 and _cur_buttons & (1 << i) != 0

## Button held down this tick (charging a shot).
func fighter_held(action: String) -> bool:
	if bot_driving:
		return bot_held.has(action)
	if not running:
		return Input.is_action_pressed(action)
	var i := BUTTONS.find(action)
	return i >= 0 and _cur_buttons & (1 << (i + HELD_SHIFT)) != 0

## Card plays etc.: run on both games at the same tick.
func queue_command(cmd: Dictionary) -> void:
	_pending_cmds.append(cmd)

# ---------- tick ----------

func _physics_process(delta: float) -> void:
	if link == null:
		return
	_flush_test_lag()
	_receive(delta)
	if mode == Mode.ONLINE and not running:
		return                        # game scene still loading
	if not running:
		if link:              # a lobby packet may have closed the session
			_lobby_step(delta)
		return
	_ping_left -= delta
	if _ping_left <= 0.0:
		_ping_left = PING_EVERY
		_send([&"P", Time.get_ticks_msec()])
	if partner_left:
		get_tree().paused = true
		_reconnect_step(delta)
		_update_ui()
		return
	_collect_local_buttons()
	while _sent_tick < tick + input_delay:
		_send_frame(_sent_tick)
		_sent_tick += 1
	if _remote.has(tick):
		_stall_run = 0
		_run_tick()
	else:
		get_tree().paused = true
		stall += delta
		stalled_frames += 1
		_stall_run += 1
		if _stall_run == STALL_FRAMES:      # a real wait, not a one-frame hiccup: the delay is too short
			_widen_after_stall()
	_update_ui()

## Lobby (menu screen): nothing loads until the host presses Start. Host: when the guest connects, tell
## them their role ("L"). The guest leaving or dropping sends the host back to waiting on the same code.
## Guest: the host leaving or dropping sends the guest back to the menu.
func _lobby_step(delta: float) -> void:
	if _started:
		return
	if is_host:
		if link.is_open() and not lobby_partner:
			lobby_partner = true
			reopening = false
			_send([&"L", partner_role()])
			lobby_status.emit("Partner connected")
		elif link.is_lost() and (lobby_partner or reopening):
			_retry_left -= delta
			if lobby_partner or _retry_left <= 0.0:
				_reopen_room()
	elif lobby_partner and link.is_lost():
		_host_left_lobby()

func partner_role() -> String:
	return ROLE_CARDS if role == ROLE_FIGHTER else ROLE_FIGHTER

## Host, in the lobby with a partner: load the level on both games.
func start_game() -> void:
	if not (is_host and lobby_partner and link and link.is_open()) or _started:
		return
	game_seed = randi() & 0x7fffffff
	_send([&"S", game_seed, partner_role()])
	_begin_game()

## Host: the guest left the lobby; open the same room code again and wait for a player.
func _reopen_room() -> void:
	if not reopening:
		_tries = 0
	_tries += 1
	lobby_partner = false
	if _tries > PLACEHOLDER_MAX_TRIES:
		reopening = false
		lobby_status.emit("Couldn't open the room again")
		return
	reopening = true
	_retry_left = PLACEHOLDER_RETRY_EVERY
	if link:
		link.close()
	link = _make_link()
	link.open(code)

func _host_left_lobby() -> void:
	_reset_session()
	lobby_status.emit("The host closed the room")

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
		for i in BUTTONS.size():
			if Input.is_action_pressed(BUTTONS[i]):
				buttons |= 1 << (i + HELD_SHIFT)
		if test_feed != null:                  # sync probe replay: the recorded input instead of the keys
			var r: Array = test_feed.get(t, [0, 0, 0])
			qx = r[0]
			qy = r[1]
			buttons = r[2]
	var frame := [t, qx, qy, buttons, _pending_cmds.duplicate()]
	if test_log != null:
		test_log[t] = [qx, qy, buttons]
	_pending_cmds.clear()
	_local[t] = frame
	_send([&"F"] + frame)

func _send(msg: Array) -> void:
	if not link:
		return
	if _test_lag > 0.0 or _test_jitter > 0.0:
		var at := Time.get_ticks_msec() + _test_lag + _test_rng.randf() * _test_jitter
		if not _test_out.is_empty():
			at = maxf(at, _test_out[-1][0])      # ordered channel: never overtake
		_test_out.append([at, var_to_bytes(msg)])
		return
	link.send(var_to_bytes(msg))

func _flush_test_lag() -> void:
	while not _test_out.is_empty() and _test_out[0][0] <= Time.get_ticks_msec():
		if link:
			link.send(_test_out[0][1])
		_test_out.pop_front()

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
			&"L":
				if not is_host and not running:
					role = msg[1]
					lobby_partner = true
					lobby_status.emit("Partner connected")
			&"S":
				game_seed = msg[1]
				role = msg[2]
				_begin_game()
			&"P":
				_send([&"Q", msg[1]])
			&"Q":
				ping_ms = Time.get_ticks_msec() - int(msg[1])
				_adapt_delay(ping_ms)
			&"H":
				_remote_hashes[msg[1]] = [msg[2], msg[3]]
				_compare_hash(msg[1])
			&"R":
				is_host = false
				role = msg[2]
				_resume(msg[1], msg[3])     # packets after this one belong to the new session
			&"B":
				if running:
					_lose_partner("they went back to the menu")
				elif not _started and is_host:
					_reopen_room()
					return
				elif not _started:
					_host_left_lobby()
					return
	if running and not partner_left:
		var limit := LEFT_AFTER if tick > 0 else PLACEHOLDER_LOAD_WAIT   # tick 0: partner may still be loading
		if link.is_lost():
			_lose_partner("connection: %s" % link.status)
		elif silence > limit:
			_lose_partner("no data for %d s" % int(silence))

## Lockstep only runs smoothly if each input arrives before its tick: the input delay must be longer than the
## trip to the partner (half the ping). Too short = the game stops every few frames to wait (stutter, slow
## motion). Grows at once to cover the worst recent ping, shrinks one tick per ping when the line is better.
## Each game sets its own: a frame is never skipped (shrinking just sends nothing until the tick catches up).
func _adapt_delay(ms: int) -> void:
	_pings.append(ms)
	if _pings.size() > PING_SAMPLES:
		_pings.pop_front()
	var trip_ticks := ceili(float(_pings.max()) * 0.5 / (1000.0 / Engine.physics_ticks_per_second))
	var want := clampi(trip_ticks + DELAY_MARGIN, PLACEHOLDER_INPUT_DELAY, PLACEHOLDER_MAX_INPUT_DELAY)
	if want > input_delay:
		input_delay = want
	elif want < input_delay and Time.get_ticks_msec() >= _no_shrink_until:
		input_delay -= 1

## The game just had to wait for the partner's input: the once-a-second ping missed a spike.
## Add a tick of delay now and keep it for a few seconds, so the delay does not hunt up and down.
func _widen_after_stall() -> void:
	input_delay = mini(input_delay + 1, PLACEHOLDER_MAX_INPUT_DELAY)
	_no_shrink_until = Time.get_ticks_msec() + int(SHRINK_HOLD * 1000.0)

# ---------- partner gone: take the room back, rejoin ----------

func _lose_partner(reason := "") -> void:
	if partner_left:
		return
	partner_left = true
	left_reason = reason
	_tries = 0
	_reconnect(true)

## as_host: take the room code (host migration if the host is the one gone). Else join the partner,
## who still holds it.
func _reconnect(as_host: bool) -> void:
	if link:
		link.close()
	_tries += 1
	if _tries > PLACEHOLDER_MAX_TRIES:
		gave_up = true
		return
	_rehost = as_host
	is_host = as_host
	_retry_left = PLACEHOLDER_RETRY_EVERY
	link = _make_link()
	if as_host:
		link.open(code)
	else:
		link.join(code)

func _reconnect_step(delta: float) -> void:
	if gave_up:
		return
	if link.is_open():
		if _rehost:
			_resume_as_host()
		return                # joined: wait for the host's "R"
	if not link.is_lost():
		return
	if _rehost and link.taken:
		_reconnect(false)     # the partner is still here and got the code first: join them
		return
	_retry_left -= delta
	if _retry_left <= 0.0:
		_reconnect(true)

## The partner is back on our room code: send them our progress and restart both games from it.
func _resume_as_host() -> void:
	is_host = true
	var the_seed := randi() & 0x7fffffff
	var p: Dictionary = _main.progress() if _main else {}
	_send([&"R", the_seed, ROLE_CARDS if role == ROLE_FIGHTER else ROLE_FIGHTER, p])
	_resume(the_seed, p)

func _resume(the_seed: int, p: Dictionary) -> void:
	_clear_lockstep()
	game_seed = the_seed
	resume_progress = p
	running = false
	_begin_game()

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
	_code_label = Label.new()                 # top middle: the code a partner needs to rejoin
	_code_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_code_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_code_label.offset_top = 8
	_code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_label.add_theme_color_override("font_color", Color(0.85, 0.2, 0.2))
	_code_label.add_theme_font_size_override("font_size", 28)
	_ui.add_child(_code_label)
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
	_code_label.visible = running
	_code_label.text = "ROOM %s" % code
	_wait_label.visible = running and (partner_left or stall > WAIT_SHOW)
	_menu_button.visible = running and partner_left
	if not running:
		return
	_status_label.text = "Online · room %s · you: %s · ping %s" % [code, "Fighter" if role == ROLE_FIGHTER else "Cards",
		("%d ms" % ping_ms) if ping_ms >= 0 else "…"]
	_status_label.text += " · delay %d" % input_delay
	if desyncs > 0:
		_status_label.text += " · resynced %d" % corrections
	if not partner_left:
		_wait_label.text = "Waiting for partner…"
	elif gave_up:
		_wait_label.text = "Couldn't reconnect"
	else:
		_wait_label.text = "Partner disconnected (%s)\nWaiting for them to rejoin with code %s" % [left_reason, code]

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
	JavaScriptBridge.eval(KEEP_ALIVE_JS, true)
	var w = JavaScriptBridge.get_interface("window")
	var press = JavaScriptBridge.create_callback(func(args): Input.action_press(str(args[0])))
	var release = JavaScriptBridge.create_callback(func(args): Input.action_release(str(args[0])))
	var card = JavaScriptBridge.create_callback(func(args):
		if _main and _main.has_method("debug_play"):
			_main.debug_play(int(args[0]), Vector2(float(args[1]), float(args[2]))))
	var start = JavaScriptBridge.create_callback(func(_args): start_game())
	var leave_cb = JavaScriptBridge.create_callback(func(_args): leave())
	var cmd_cb = JavaScriptBridge.create_callback(func(args): queue_command(JSON.parse_string(str(args[0]))))
	_js_cb = [press, release, card, start, leave_cb, cmd_cb]
	w.psCmd = cmd_cb           # tests: a debug command, e.g. {"debug": "spawn", "id": "ember_imp"}
	w.psPress = press
	w.psRelease = release
	w.psCard = card
	w.psStart = start          # lobby: the host's Start button
	w.psLeave = leave_cb       # lobby: Leave / Cancel

func _process(_delta: float) -> void:
	if not OS.has_feature("web"):
		return
	if (link != null) != _kept_alive:      # from opening / joining a room until leaving; solo play still pauses
		_kept_alive = link != null
		JavaScriptBridge.get_interface("window").psKeepAlive(_kept_alive)
	if Engine.get_process_frames() % 10 != 0:
		return
	var s := {"mode": "online" if online else "local", "running": running, "role": role, "code": code,
		"tick": tick, "stall": stall, "left": partner_left, "ping": ping_ms, "desyncs": desyncs,
		"host": is_host, "tries": _tries, "partner": lobby_partner, "started": _started,
		"scene": str(get_tree().current_scene.scene_file_path) if get_tree().current_scene else "", "gave_up": gave_up, "lobby": link.state if link else -1, "error": link.error if link else "",
		"ws": link._ws.get_ready_state() if link and link._ws else -1, "phys": Engine.get_physics_frames(),
		"stalled": stalled_frames, "corr": corrections, "delay": input_delay, "fps": Engine.get_frames_per_second()}
	if _main and _main.has_method("debug_state"):
		s.merge(_main.debug_state())
	JavaScriptBridge.get_interface("window").psState = JSON.stringify(s)
