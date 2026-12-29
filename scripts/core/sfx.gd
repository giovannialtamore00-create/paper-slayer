extends Node
## Sound effects, all made in code (no sound files). Autoload name: Sfx (after Game).
## Everything plays on the Master bus, which Game mutes at start (game rule).
## The palette is soft on purpose (felt, paper, wood): every sound has its own quiet level, a gentle start and no
## harsh highs (see _build_sounds), pitches are pulled towards the middle, and quick repeats are skipped.
## Keys: M = sound on/off, - / = = volume down / up (0.1% .. 100%), 0 = sound board (plays the next sound).
## Use: Sfx.play("snip"). Unknown names are ignored with a warning.

const RATE := 22050
const POOL_SIZE := 12
const VOLUME_STEPS: Array[float] = [0.001, 0.003, 0.01, 0.03, 0.1, 0.2, 0.3, 0.5, 0.75, 1.0]
const PLACEHOLDER_PITCH_JITTER := 0.05   # each play is up to +-5% pitch, so repeats don't sound identical
const PLACEHOLDER_PITCH_SOFTEN := 0.5    # 1 = pitches as asked, 0 = always the same pitch (keeps high ones from piercing)
const PLACEHOLDER_REPEAT_FRAMES := 5     # the same sound again within this many frames is skipped (no machine-gun)
const PLACEHOLDER_LAYER_GAIN := 0.55     # a second sound on top of another one (cut paper, mob hurt)
const MAX_LOG := 200
const DIAL_BRIGHT_TIME := 2.0

var sounds: Dictionary = {}          # name -> AudioStreamWAV
var played: Array[String] = []       # recent sounds asked for (skipped repeats too), for tests
var skipped := 0                     # repeats skipped so far
var _last_frame: Dictionary = {}     # sound name -> physics frame it last played
var board_name := ""                 # last sound played by the sound board (key 0)
const PLACEHOLDER_LOOP_VOLUME := 0.35  # background loops are quiet next to the effects
var loops: Dictionary = {}           # name -> looping AudioStreamWAV (background sound: "playground")
var loop_name := ""                  # background sound playing now ("" = none)
var _loop_player: AudioStreamPlayer
var _loop_gain := 0.0                # 0..1 fade
var _loop_target := 0.0
var _loop_fade := 1.0                # s for a full fade
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _board_index := -1
var _dial: VolumeDial
var _dial_timer := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 7
	_build_sounds()
	_rng.randomize()
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_loop_player = AudioStreamPlayer.new()
	_loop_player.bus = "Master"
	add_child(_loop_player)
	_build_dial()
	var settings := get_node_or_null("/root/Settings")   # loads before Sfx
	if settings:
		settings.changed.connect(_poke_dial)
	get_tree().node_added.connect(_hook)

# --- which game event makes which sound ---

## Extra sound for a card, on top of the "flip" every played card makes: id -> [sound, pitch].
const CARD_SOUNDS := {"filo_affilato": ["snip", 1.2], "filo_fuoco": ["snip", 0.7], "trapassanti": ["crumple", 1.5],
	"infuocate": ["crumple", 0.8], "slancio": ["whoosh", 1.3], "colpo_fresco": ["ding", 1.2], "copertina": ["flip", 0.7], "resto": ["chime", 1.2], "oliate": ["pop", 0.8], 
	"forbici": ["snip", 0.9], "cambio_arma": ["flip", 0.8],
	"panino": ["eat", 1.0], "merenda": ["eat", 1.2], "rage": ["thud", 1.3], "shield": ["ding", 0.7],
	"greed": ["flip", 1.3], "fast_boost": ["whoosh", 1.4],
	"palla_ombra": ["chime", 0.6], "anatrasportele": ["pop", 1.2], "mudino": ["blip", 1.0],
	"devastazione": ["tear", 0.7], "rilassamento": ["chime", 0.7], "pioggia_graffette": ["snip", 1.6],
	"rotolata": ["whoosh", 0.8], "risarcimento": ["chime", 1.2], "cavillo": ["scribble", 1.3],
	"obiezione": ["ding", 0.8], "appello": ["scribble", 1.0], "ordine": ["ding", 1.6],
	"sentenza": ["thud", 0.8], "prova_schiacciante": ["thud", 1.1], "condono": ["chime", 1.1],
	"campanella": ["ding", 1.25], "sciopero": ["buzz", 0.7], "martellone": ["thud", 0.9],
	"lancio_martello": ["thud", 0.9], "richiamo": ["chime", 1.3], "terremoto": ["thud", 0.5],
	"palline_carta": ["crumple", 1.3],
	"catapulta": ["whoosh", 0.7], "damnatio_memoriae": ["scribble", 0.8], "annibale": ["thud", 0.6],
	"peste_nera": ["buzz", 0.5], "rinascimento": ["chime", 1.4], "testuggine": ["ding", 0.6],
	"panem_circenses": ["chime", 1.0], "vesuvio": ["thud", 0.4], "corsi_ricorsi": ["flip", 0.9],
	"nota_pie_pagina": ["scribble", 1.5], "polvere_da_sparo": ["pop", 0.8],
}

## Mob attack moments ("mob_id:event" from the sketch loop) -> [sound, pitch]. Unlisted events pop.
const MOB_SOUNDS := {
	"goblin_judges:shoot": ["pop", 0.8], "floating_gavel:slam": ["thud", 1.0],
	"paper_hole:tear_open": ["tear", 0.6], "appeal_ghost:throw": ["swish", 1.2],
	"pencil_knight:charge": ["scribble", 0.8], "foot_monster:stomp": ["thud", 0.6],
	"spinning_globe:fling": ["swish", 0.9], "tombstone:slam": ["thud", 0.7],
	"revisionist:erase": ["scribble", 1.4], "emperor_bust:summon": ["pop", 0.6],
	"ember_imp:shoot": ["whoosh", 1.5], "frost_imp:shoot": ["ding", 2.0],
}
const MOB_SILENT_EVENTS := ["stop", "aim"]   # a charge's end, and Act II mobs picking their spot: no sound of their own

## Gives sounds to game objects as they appear, through their own signals.
func _hook(node: Node) -> void:
	var script := node.get_script() as Script
	if script == null:
		return
	if node.has_signal("acted"):   # every Mob
		node.acted.connect(_on_mob_acted.bind(node))
		node.hurt.connect(func(_a): play("hit", 1.6, PLACEHOLDER_LAYER_GAIN))
		node.defeated.connect(func(_m): play("crumple"))
		return
	match script.get_global_name():
		"MiniBust":
			node.smashed.connect(func(): play("pop", 1.4))
		"SpeechBubble":   # mobs, NPCs and Mudino talking
			node.spoke.connect(func(_l): play("blip"))
		"Dungeon":
			node.room_locked.connect(func(_r): play("thud", 0.7))
			node.room_cleared.connect(func(_r): play("chime"))
			node.fighter_respawned.connect(func(): play("chime", 0.6))
			node.slid.connect(func(): play("whoosh", 0.8))
		"FloorView":
			node.stairs_entered.connect(func(_s): play("flip", 0.7))
		"Fighter":
			node.snipped.connect(_on_snipped.bind(node))
			node.dashed.connect(func(_d): play("whoosh"))
			node.rolled.connect(func(_d): play("whoosh", 0.7))
			node.damaged.connect(func(_a): play("hit"))
			node.hit_blocked.connect(func(): play("ding", 0.7))
			node.element_hit.connect(_on_element_hit)
			node.died.connect(func(): play("tear", 0.6))
		"Hammer":
			node.slammed.connect(func(_h): play("thud"))
			node.thrown.connect(func(): play("swish", 0.6))
			node.caught.connect(func(): play("pop", 0.7))
		"ThrownHammer":
			node.landed.connect(func(): play("thud", 1.2))
		"PaperBallGun":
			node.shot.connect(func(_b): play("pop"))
		"TrainingDummy":
			node.hit.connect(func(): play("hit", 1.3))
		"TimedEffect":   # a card effect ran out
			node.ended.connect(func(): play("ding", 0.5))
		"QuakeRing":
			play("thud", 0.5)
		"ShadowBall":
			play("whoosh", 1.3)
		"VerdictStamp":
			play("thud", 0.8)

func _on_mob_acted(event_name: String, mob: Node) -> void:
	if event_name in MOB_SILENT_EVENTS:
		return
	var s: Array = MOB_SOUNDS.get("%s:%s" % [mob.mob_id, event_name], ["pop", 1.0])
	play(s[0], s[1])

func _on_snipped(step: int, hits: int, fighter: Node) -> void:
	if fighter.has_crayon():       # Act II: the Pastellone scribbles and thumps instead of cutting
		play("scribble", 0.9 if step >= 3 else 1.2 + 0.1 * step)
		if hits > 0:
			play("hit", 0.8, PLACEHOLDER_LAYER_GAIN)
		return
	if step >= 3:
		play("swish", 0.85)   # spin cut
	else:
		play("snip", 1.0 + 0.1 * step)
	if hits > 0:
		play("tear", 1.2, PLACEHOLDER_LAYER_GAIN)

func _on_element_hit(element: String) -> void:
	if element == "fire":
		play("crumple", 0.7)   # cards catch fire
	elif element == "water":
		play("pop", 0.5)       # a card gets soggy
	else:
		play("ding", 1.8)      # a card freezes

## A card was played: the paper flick plus its own sound.
func play_card(id: String) -> void:
	play("flip")
	if CARD_SOUNDS.has(id):
		play(CARD_SOUNDS[id][0], CARD_SOUNDS[id][1], 0.8)

# --- public API ---

func play(sound: String, pitch := 1.0, gain := 1.0) -> void:
	if not sounds.has(sound):
		push_warning("Sfx: no sound named " + sound)
		return
	played.append(sound)
	if played.size() > MAX_LOG:
		played.remove_at(0)
	var frame := Engine.get_physics_frames()
	if _last_frame.has(sound) and frame - _last_frame[sound] < PLACEHOLDER_REPEAT_FRAMES:
		skipped += 1
		return
	_last_frame[sound] = frame
	var p := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = sounds[sound]
	p.volume_db = linear_to_db(gain)
	p.pitch_scale = pow(pitch, PLACEHOLDER_PITCH_SOFTEN) * (1.0 + _rng.randf_range(-PLACEHOLDER_PITCH_JITTER, PLACEHOLDER_PITCH_JITTER))
	p.play()

## Starts a looping background sound (from `loops`), fading in over `fade` s. One at a time.
func start_loop(sound: String, fade := 1.0) -> void:
	if not loops.has(sound):
		push_warning("Sfx: no loop named " + sound)
		return
	if loop_name != sound:
		_loop_player.stream = loops[sound]
		_loop_gain = 0.0
		_loop_player.volume_db = linear_to_db(0.0001)
		_loop_player.play()
	loop_name = sound
	_loop_target = 1.0
	_loop_fade = maxf(fade, 0.01)

## Fades the background sound out over `fade` s, then stops it.
func stop_loop(fade := 1.0) -> void:
	_loop_target = 0.0
	_loop_fade = maxf(fade, 0.01)

func volume() -> float:
	return db_to_linear(AudioServer.get_bus_volume_db(_master()))

func is_muted() -> bool:
	return AudioServer.is_bus_mute(_master())

## Through the Settings autoload when it exists, so the Options menu and these keys stay in sync.
func set_volume(v: float) -> void:
	var settings := get_node_or_null("/root/Settings")
	if settings:
		settings.set_volume(clampf(v, VOLUME_STEPS[0], 1.0))
	else:
		AudioServer.set_bus_volume_db(_master(), linear_to_db(clampf(v, VOLUME_STEPS[0], 1.0)))
	_poke_dial()

func toggle_mute() -> void:
	var settings := get_node_or_null("/root/Settings")
	if settings:
		settings.set_sound(is_muted())
	else:
		AudioServer.set_bus_mute(_master(), not is_muted())
	_poke_dial()

func volume_down() -> void:
	var v := volume()
	for i in range(VOLUME_STEPS.size() - 1, -1, -1):
		if VOLUME_STEPS[i] < v - 0.0001:
			set_volume(VOLUME_STEPS[i])
			return
	set_volume(VOLUME_STEPS[0])

func volume_up() -> void:
	var v := volume()
	for s in VOLUME_STEPS:
		if s > v + 0.0001:
			set_volume(s)
			return
	set_volume(1.0)

func play_next_on_board() -> void:
	var names := sounds.keys()
	_board_index = (_board_index + 1) % names.size()
	board_name = names[_board_index]
	play(board_name, 1.0)
	_poke_dial()

func _master() -> int:
	return AudioServer.get_bus_index("Master")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("sound_mute"):
		toggle_mute()
	elif event.is_action_pressed("sound_down", true):
		volume_down()
	elif event.is_action_pressed("sound_up", true):
		volume_up()
	elif event.is_action_pressed("sound_board"):
		play_next_on_board()

# --- volume dial (top right; same dial as the Options page, bright for a moment after a change) ---

func _build_dial() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_dial = VolumeDial.new()
	_dial.compact = true
	_dial.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_dial.position = Vector2(-128, 28)   # left of the health bar
	_dial.modulate.a = 0.5
	layer.add_child(_dial)

func _poke_dial() -> void:
	_dial_timer = DIAL_BRIGHT_TIME
	if _dial:
		_dial.modulate.a = 1.0
		_dial.caption = "" if board_name == "" else "0: " + board_name
		_dial.queue_redraw()

func _process(delta: float) -> void:
	if loop_name != "":
		_loop_gain = move_toward(_loop_gain, _loop_target, delta / _loop_fade)
		_loop_player.volume_db = linear_to_db(maxf(_loop_gain * PLACEHOLDER_LOOP_VOLUME, 0.0001))
		if _loop_gain <= 0.0 and _loop_target <= 0.0:
			_loop_player.stop()
			loop_name = ""
	if _dial_timer > 0.0:
		_dial_timer -= delta
		if _dial_timer <= 0.0:
			_dial.modulate.a = 0.5
			_dial.caption = ""
			_dial.queue_redraw()

# --- sound making ---

## _wav(samples, loudest point 0..1, highs cut above this many Hz, seconds to fade in).
## Things heard all the time (cursor, snip, cards) are the quietest; rare heavy moments may be a bit louder.
func _build_sounds() -> void:
	sounds["snip"] = _wav(_snip(), 0.30, 2400.0, 0.003)
	sounds["swish"] = _wav(_swish(0.22, 300.0, 1500.0), 0.24, 1800.0, 0.02)
	sounds["whoosh"] = _wav(_swish(0.34, 200.0, 900.0), 0.28, 1200.0, 0.03)
	sounds["thud"] = _wav(_thud(0.3, 80.0), 0.48, 500.0, 0.006)
	sounds["hit"] = _wav(_hit(), 0.38, 900.0, 0.004)
	sounds["pop"] = _wav(_sweep(0.09, 480.0, 210.0), 0.26, 1200.0, 0.006)
	sounds["blip"] = _wav(_sweep(0.07, 420.0, 390.0), 0.16, 1000.0, 0.01)
	sounds["flip"] = _wav(_flip(), 0.24, 2200.0, 0.004)
	sounds["crumple"] = _wav(_crackle(0.32, 0.012, 2.0, 1500.0), 0.26, 1600.0, 0.015)
	sounds["tear"] = _wav(_crackle(0.22, 0.006, 1.5, 2000.0), 0.24, 1900.0, 0.012)
	sounds["scribble"] = _wav(_scribble(), 0.20, 1600.0, 0.02)
	sounds["ding"] = _wav(_ding(), 0.24, 1800.0, 0.008)
	sounds["chime"] = _wav(_chime(), 0.26, 1800.0, 0.01)
	sounds["buzz"] = _wav(_buzz(), 0.26, 700.0, 0.012)
	sounds["tick"] = _wav(_sweep(0.04, 620.0, 520.0), 0.12, 1200.0, 0.005)    # card cursor
	sounds["eat"] = _wav(_eat(), 0.45, 2200.0, 0.004)                         # food cards
	var playground := _wav(_playground(), 0.5, 1300.0, 0.003)
	playground.loop_mode = AudioStreamWAV.LOOP_FORWARD
	playground.loop_begin = 0
	playground.loop_end = playground.data.size() / 2
	loops["playground"] = playground

## Kids playing far away (loop): a low murmur, a few short wobbling "giggle" blips, one slow swing creak.
func _playground() -> PackedFloat32Array:
	var seconds := 4.0
	var b := _buf(seconds)
	var n := b.size()
	var lp := 0.0
	var k := _lp_coef(450.0)
	for i in n:                                    # murmur: filtered noise that swells twice per loop
		lp += (_noise() - lp) * k
		b[i] = lp * (0.9 + 0.5 * sin(TAU * 2.0 * i / n))
	for g in 5:                                    # giggles: 2-3 quick high notes each
		var start := _rng.randf_range(0.1, seconds - 0.8)
		var freq := _rng.randf_range(900.0, 1500.0)
		for note in _rng.randi_range(2, 3):
			var note_len := int(0.09 * RATE)
			var at := int((start + note * 0.13) * RATE)
			var phase := 0.0
			for i in note_len:
				var x := float(i) / note_len
				phase += TAU * freq * (1.0 - 0.1 * note) * (1.0 + 0.12 * sin(TAU * 18.0 * i / RATE)) / RATE
				b[at + i] += sin(phase) * sin(PI * x) * 0.1
	var creak_at := int(1.6 * RATE)                # swing creak: a slow rising-falling squeak
	var creak_len := int(0.6 * RATE)
	var cp := 0.0
	for i in creak_len:
		var x := float(i) / creak_len
		cp += TAU * (300.0 + 90.0 * sin(PI * x)) / RATE
		b[creak_at + i] += (sin(cp) + 0.4 * sin(cp * 3.0)) * sin(PI * x) * 0.05
	return b

## Raw samples -> sound: two gentle low-pass passes, then the asked level, a soft start and a soft end.
func _wav(samples: PackedFloat32Array, level: float, cutoff: float, attack: float) -> AudioStreamWAV:
	var k := _lp_coef(cutoff)
	for _pass in 2:
		var y := 0.0
		for i in samples.size():
			y += (samples[i] - y) * k
			samples[i] = y
	var fade_in := clampi(int(attack * RATE), 1, samples.size() / 3)
	for i in fade_in:
		samples[i] *= 0.5 - 0.5 * cos(PI * i / fade_in)
	var peak := 0.0001
	for s in samples:
		peak = maxf(peak, absf(s))
	var gain := level / peak
	var fade_out := mini(int(0.015 * RATE), samples.size() / 4)
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var f := 1.0
		if i >= samples.size() - fade_out:
			f = float(samples.size() - 1 - i) / fade_out
		data.encode_s16(i * 2, int(clampf(samples[i] * gain * f, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w

func _buf(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b

func _noise() -> float:
	return _rng.randf_range(-1.0, 1.0)

func _lp_coef(cutoff: float) -> float:
	return 1.0 - exp(-TAU * cutoff / RATE)

## Two short dull clicks: scissors closing on paper.
func _snip() -> PackedFloat32Array:
	var b := _buf(0.1)
	for i in b.size():
		var t := float(i) / RATE
		for start in [0.0, 0.045]:
			var d: float = t - start
			if d >= 0.0:
				b[i] += (_noise() * 0.9 + sin(TAU * 900.0 * d) * 0.5) * exp(-d * 150.0)
	return b

## Filtered noise that opens and closes: a swing through the air.
func _swish(seconds: float, low: float, high: float) -> PackedFloat32Array:
	var b := _buf(seconds)
	var y := 0.0
	for i in b.size():
		var p := float(i) / b.size()
		var env := sin(PI * p)
		y += _lp_coef(lerpf(low, high, env)) * (_noise() - y)
		b[i] = y * env
	return b

## Falling low tone plus a noise puff: something heavy landing.
func _thud(seconds: float, freq: float) -> PackedFloat32Array:
	var b := _buf(seconds)
	var phase := 0.0
	var y := 0.0
	for i in b.size():
		var t := float(i) / RATE
		phase += TAU * (freq * exp(-t * 8.0) + 40.0) / RATE
		y += _lp_coef(600.0) * (_noise() - y)
		b[i] = sin(phase) * exp(-t * 16.0) + y * exp(-t * 40.0) * 0.8
	return b

## Short punchy smack: taking damage.
func _hit() -> PackedFloat32Array:
	var b := _buf(0.16)
	var phase := 0.0
	for i in b.size():
		var t := float(i) / RATE
		phase += TAU * lerpf(170.0, 75.0, t / 0.16) / RATE
		b[i] = sin(phase) * exp(-t * 22.0) + _noise() * exp(-t * 70.0) * 0.4
	return b

## Sine sliding from one pitch to another: pops, blips.
func _sweep(seconds: float, from: float, to: float) -> PackedFloat32Array:
	var b := _buf(seconds)
	var phase := 0.0
	for i in b.size():
		var p := float(i) / b.size()
		phase += TAU * lerpf(from, to, p) / RATE
		b[i] = sin(phase) * (1.0 - p)
	return b

## Two quick paper flicks: a card being played.
func _flip() -> PackedFloat32Array:
	var b := _buf(0.09)
	var y := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var x := _noise() * (exp(-t * 120.0) + 0.7 * exp(-maxf(t - 0.04, 0.0) * 140.0) * (1.0 if t > 0.04 else 0.0))
		y += _lp_coef(5000.0) * (x - y)
		b[i] = y
	return b

## Noise cut into random-loudness grains: paper crumpling or tearing.
func _crackle(seconds: float, grain: float, sharpness: float, cutoff: float) -> PackedFloat32Array:
	var b := _buf(seconds)
	var y := 0.0
	var level := 0.0
	var grain_len := maxi(1, int(grain * RATE))
	for i in b.size():
		if i % grain_len == 0:
			level = pow(_rng.randf(), sharpness)
		y += _lp_coef(cutoff) * (_noise() - y)
		var p := float(i) / b.size()
		b[i] = y * level * minf(1.0, p * 8.0) * (1.0 - p * 0.5)
	return b

## Two crunchy bites timed with EatFx (food at her mouth from 0.12 s, second bite at 0.21 s) and a small gulp.
func _eat() -> PackedFloat32Array:
	var b := _buf(0.42)
	var y := 0.0
	var level := 0.0
	var phase := 0.0
	for i in b.size():
		var t := float(i) / RATE
		if i % int(0.007 * RATE) == 0:
			level = 0.25 + 0.75 * _rng.randf()   # crunch: noise in uneven grains
		y += _lp_coef(1800.0) * (_noise() - y)
		for start in [0.1, 0.21]:
			var d: float = t - start
			if d >= 0.0:
				b[i] += (y * level * 2.0 + sin(TAU * 150.0 * d) * 0.35) * minf(d / 0.006, 1.0) * exp(-d * 32.0)
		var g := t - 0.32
		if g >= 0.0:
			phase += TAU * lerpf(210.0, 330.0, g / 0.1) / RATE
			b[i] += sin(phase) * sin(PI * minf(g / 0.1, 1.0)) * 0.3
	return b

## Slowly wobbling soft noise: a pencil scratching on paper.
func _scribble() -> PackedFloat32Array:
	var b := _buf(0.35)
	var y := 0.0
	for i in b.size():
		var t := float(i) / RATE
		y += _lp_coef(3000.0) * (_noise() - y)
		var wob := 0.5 + 0.5 * sin(TAU * (9.0 + 3.0 * sin(TAU * 2.0 * t)) * t)
		b[i] = y * wob * (1.0 - t / 0.35)
	return b

## Small wooden bell (like a kalimba): a good thing happened.
func _ding() -> PackedFloat32Array:
	var b := _buf(0.6)
	for i in b.size():
		var t := float(i) / RATE
		b[i] = sin(TAU * 523.0 * t) * exp(-t * 7.0) + 0.18 * sin(TAU * 1046.0 * t) * exp(-t * 14.0)
	return b

## Three rising soft notes: a reward or a power up.
func _chime() -> PackedFloat32Array:
	var b := _buf(0.65)
	var notes := [392.0, 494.0, 587.0]
	for i in b.size():
		var t := float(i) / RATE
		for n in notes.size():
			var d: float = t - n * 0.09
			if d >= 0.0:
				b[i] += sin(TAU * notes[n] * d) * minf(d / 0.01, 1.0) * exp(-d * 8.0)
	return b

## Two low soft notes going down ("nuh-uh"): refused, not allowed.
func _buzz() -> PackedFloat32Array:
	var b := _buf(0.24)
	for i in b.size():
		var t := float(i) / RATE
		var d := fmod(t, 0.12)
		var freq := 196.0 if t < 0.12 else 156.0
		b[i] = (sin(TAU * freq * d) + 0.25 * sin(TAU * freq * 2.0 * d)) * sin(PI * d / 0.12)
	return b
