extends Mob
class_name BookGolem
## Boss of the Great Auditorium (sketch 11, `bash tools/bake_boss.sh`): a giant of loose pages over a paper tornado.
## Hovers at a distance, strafing around the fighter, and casts one spell every few seconds, in turn:
##   Fireball  - a fan of fireballs; fire hits burn Player B's hand. Snip one (or hit it) to send it back: fire damage.
##   Page Storm - his body comes apart into a ring of sharp pages that flies out and back like a boomerang, then
##                he rebuilds (can't be hit meanwhile); dash or roll through it.
##   Lightning Runes - ink circles on the floor (one under the fighter), lightning strikes them after a moment.
##   Clones     - paper copies of himself appear around him (`golem_clone.gd`, one hit pops them).
##   Teleport   - collapses into pages and comes back in a clone's place (the clone takes his). Also when the
##                fighter stays too close to him while a clone is up.
## Phase 2 (health at half): more clones at once, faster spells, bigger fireball fans and more runes.
## Passives: physical damage x0.5, fire damage x2; card stuns (Ordine, Campanella, Sciopero) and Sentenza don't work.
## Health bar across the top of the screen while the fight is on.

const PLACEHOLDER_HEALTH := 60
const PLACEHOLDER_SPEED := 95.0
const PLACEHOLDER_KEEP_DISTANCE := 260.0      # px he tries to keep from the fighter
const PLACEHOLDER_STRAFE_TIME := 2.5          # s before he drifts the other way (up / down)
const PLACEHOLDER_DRIFT_HEIGHT := 80.0        # px above / below the fighter he drifts to
const PLACEHOLDER_STUCK_TIME := 0.8           # s against a wall before he moves to the fighter's other side
const PLACEHOLDER_SPELL_GAP := 1.8            # s hovering between two spells
const PLACEHOLDER_PHYSICAL_TAKEN := 0.5       # physical damage multiplier
const PLACEHOLDER_FIRE_TAKEN := 2.0           # fire damage multiplier
const PLACEHOLDER_FIREBALLS := 3
const PLACEHOLDER_FIREBALL_SPREAD := 0.28     # rad between two fireballs of the fan
const PLACEHOLDER_FIREBALL_SPEED := 250.0
const PLACEHOLDER_FIREBALL_DAMAGE := Damage.SCRATCH
const PLACEHOLDER_RUNES := 3
const PLACEHOLDER_RUNE_SCATTER := 150.0       # px around the fighter for the runes after the first
const PLACEHOLDER_CLONES := 2                 # clones up at once (phase 1)
const PLACEHOLDER_CLONE_DISTANCE := 230.0     # px from him where clones appear
const PLACEHOLDER_ESCAPE_RANGE := 120.0       # px: fighter this close ...
const PLACEHOLDER_ESCAPE_TIME := 0.8          # ... for this long, with a clone up -> he teleports away
const PLACEHOLDER_TELEPORT_TIME := 0.5        # s to vanish, and again to come back
const PLACEHOLDER_PHASE2_AT := 0.5            # health fraction where phase 2 starts
const PLACEHOLDER_PHASE2_CLONES := 3
const PLACEHOLDER_PHASE2_SPELL_GAP := 1.2
const PLACEHOLDER_PHASE2_FIREBALLS := 5
const PLACEHOLDER_PHASE2_RUNES := 5
const PLACEHOLDER_ART_SCALE := 1.15
const PLACEHOLDER_BUBBLE := "SHHH! SILENCE!"
const PLACEHOLDER_PHASE2_BUBBLE := "LATE FEES!"
const CAST_AT := 0.5                          # s into the cast animation: the spell goes off
const CAST_HOLD_AT := 0.4                     # s into the cast animation: arms up, held before the spell
const PLACEHOLDER_WINDUP := 0.35              # s it is held
const DEATH_TIME := 1.0                       # s: collapses into pages (teleport frames), then gone
const SPELLS := ["fireball", "clones", "page_storm", "teleport", "runes"]

var hp := 0.0                                 # exact health (halved hits leave fractions); `health` = ceil(hp)
var state := "hover"                          # hover / cast / tp_out / tp_in / dying
var phase := 1
var spell_gap := PLACEHOLDER_SPELL_GAP
var fireball_count := PLACEHOLDER_FIREBALLS
var rune_count := PLACEHOLDER_RUNES
var max_clones := PLACEHOLDER_CLONES
var clones: Array = []                        # living GolemClones
var teleports := 0
var _close_t := 0.0
var storm: PageStorm                          # his body, flying out and back, while state is "storm"
var state_t := 0.0
var spell := ""
var spell_index := 0
var spells_cast: Array[String] = []           # every spell so far, in order (tests)
var strafe := 1.0
var bar: BossBar
var _strafe_t := 0.0
var _side := 0.0                              # -1 left of the fighter, 1 right
var _stuck_t := 0.0
var _idle_t := 0.0
var _cast_done := false
var _sets := {}                               # "idle" / "cast" / "teleport" -> {frames, anchor}
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	super()
	mob_id = "book_golem"
	is_boss = true
	max_health = PLACEHOLDER_HEALTH
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	art_scale = PLACEHOLDER_ART_SCALE
	collision_mask = 1                        # floats over benches and desks; walls and columns stop him

func _ready() -> void:
	var net := get_node_or_null("/root/Net")   # by node, like follower.gd
	if net and net.online:
		_rng.seed = net.next_seed()         # the same rolls on both games online
	super()
	hp = max_health
	for c in get_children():
		if c is CollisionShape2D:
			(c.shape as CircleShape2D).radius = 34.0

func _load_frames() -> void:
	for set_name in ["idle", "cast", "teleport"]:
		var dir := "res://assets/mobs/book_golem/%s/" % set_name
		var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "meta.json"))
		var frames: Array[Texture2D] = []
		for i in int(meta.frames):
			frames.append(load(dir + "frame_%02d.png" % i))
		_sets[set_name] = {"frames": frames, "anchor": Vector2(meta.anchor[0], meta.anchor[1])}
		_fps = meta.fps
		if set_name == "idle":
			_size_body(meta)
	_frames = _sets.idle.frames
	_anchor = _sets.idle.anchor

func activate(fighter: Fighter) -> void:
	super(fighter)
	state = "hover"
	state_t = 0.0
	bubble.say(PLACEHOLDER_BUBBLE)
	if bar == null:
		bar = BossBar.new()
		bar.boss = self
		add_child(bar)

# Card stuns and Sentenza don't work on the boss.
func freeze(_seconds: float) -> void:
	pass

func strike(_seconds: float) -> void:
	pass

func execute() -> void:
	pass

## Physical hit (snips, hammer, paper balls, cards): halved.
func take_damage(amount: float) -> void:
	_hurt(amount * PLACEHOLDER_PHYSICAL_TAKEN)

## Fire hit (a fireball sent back): doubled.
func take_fire_damage(amount: float) -> void:
	_hurt(amount * PLACEHOLDER_FIRE_TAKEN)

## A burn tick is fire: doubled too.
func _burn_hurt(amount: float) -> void:
	take_fire_damage(amount)

## Can't be hit while his body is pages (teleporting, Page Storm).
func can_be_hit() -> bool:
	return not state in ["tp_out", "tp_in", "storm_out", "storm", "storm_in"]

func _hurt(amount: float) -> void:
	if health <= 0 or state == "dying" or not can_be_hit():
		return
	hp = maxf(hp - amount, 0.0)
	health = snappedf(hp, 0.01)
	_flash = PLACEHOLDER_HIT_FLASH
	if health == 0:
		_on_zero_health()
	elif phase == 1 and hp <= max_health * PLACEHOLDER_PHASE2_AT:
		_enter_phase_two()

## Phase 2: more clones at once (topped up now), faster spells, bigger fans, more runes.
func _enter_phase_two() -> void:
	phase = 2
	spell_gap = PLACEHOLDER_PHASE2_SPELL_GAP
	fireball_count = PLACEHOLDER_PHASE2_FIREBALLS
	rune_count = PLACEHOLDER_PHASE2_RUNES
	max_clones = PLACEHOLDER_PHASE2_CLONES
	bubble.say(PLACEHOLDER_PHASE2_BUBBLE)
	if active:
		summon_clones()

func _on_zero_health() -> void:
	state = "dying"
	state_t = 0.0
	velocity = Vector2.ZERO
	remove_from_group("enemies")
	for c in living_clones():
		c.take_damage(1)
	defeated.emit(self)

## The Page Storm came back: he rebuilds (teleport frames backwards).
func _on_storm_back() -> void:
	storm = null
	state = "storm_in"
	state_t = 0.0

func _exit_tree() -> void:
	if is_instance_valid(storm):
		storm.queue_free()

func living_clones() -> Array:
	clones = clones.filter(func(c): return is_instance_valid(c) and not c.popped)
	return clones

func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_idle_t += delta
	_tick_traits(delta)
	state_t += delta * (attack_rate() if state in ["hover", "cast"] else 1.0)
	if state == "dying":
		if state_t >= DEATH_TIME:
			queue_free()
		_show_frame()
		return
	if not active or target == null or target.dead:
		_show_frame()
		return
	match state:
		"hover":
			velocity = _hover_velocity(delta)
			_close_t = _close_t + delta if global_position.distance_to(target.global_position) <= PLACEHOLDER_ESCAPE_RANGE else 0.0
			if _close_t >= PLACEHOLDER_ESCAPE_TIME and not living_clones().is_empty():
				_close_t = 0.0
				_start_teleport()
			elif state_t >= spell_gap:
				var next := _next_spell()
				if next == "teleport":
					spells_cast.append(next)
					_start_teleport()
				elif next == "page_storm":
					spells_cast.append(next)
					state = "storm_out"
					state_t = 0.0
				else:
					_start_cast(next)
		"cast":
			velocity = Vector2.ZERO
			if windup_left > 0.0 and state_t >= CAST_HOLD_AT:
				windup_left = maxf(windup_left - delta, 0.0)
				state_t = CAST_HOLD_AT
			if not _cast_done and state_t >= CAST_AT:
				_cast_done = true
				_cast(spell)
			if state_t >= _sets.cast.frames.size() / _fps:
				state = "hover"
				state_t = 0.0
		"tp_out":
			velocity = Vector2.ZERO
			if state_t >= PLACEHOLDER_TELEPORT_TIME:
				_swap_with_clone()
				state = "tp_in"
				state_t = 0.0
		"tp_in", "storm_in":
			velocity = Vector2.ZERO
			if state_t >= PLACEHOLDER_TELEPORT_TIME:
				state = "hover"
				state_t = 0.0
		"storm_out":                          # comes apart, then his pages fly out as the storm
			velocity = Vector2.ZERO
			if state_t >= PLACEHOLDER_TELEPORT_TIME:
				state = "storm"
				state_t = 0.0
				storm = PageStorm.new()
				storm.target = target
				storm.position = global_position
				storm.finished.connect(_on_storm_back)
				_floor().add_child(storm)
		"storm":
			velocity = Vector2.ZERO
	velocity *= move_rate()
	move_and_slide()
	var dx := target.global_position.x - global_position.x
	if absf(dx) > 4.0:
		body.scale.x = absf(body.scale.x) * signf(dx)
	_show_frame()

## Next spell in turn; Clones is skipped while he has as many as he can, Teleport while he has none.
func _next_spell() -> String:
	for i in SPELLS.size():
		var s: String = SPELLS[spell_index % SPELLS.size()]
		spell_index += 1
		if s == "clones" and living_clones().size() >= max_clones:
			continue
		if s == "teleport" and living_clones().is_empty():
			continue
		return s
	return "fireball"

## Hovers beside the fighter (left or right, `keep_distance` away, so he stays on the wide screen), drifting
## up and down. Pushed against a wall for a while: moves over to the fighter's other side.
func _hover_velocity(delta: float) -> Vector2:
	_strafe_t += delta
	if _strafe_t >= PLACEHOLDER_STRAFE_TIME:
		_strafe_t = 0.0
		strafe = -strafe
	if _side == 0.0:
		_side = signf(global_position.x - target.global_position.x) if global_position.x != target.global_position.x else 1.0
	_stuck_t = _stuck_t + delta if get_slide_collision_count() > 0 else 0.0
	if _stuck_t >= PLACEHOLDER_STUCK_TIME:
		_stuck_t = 0.0
		_side = -_side
	var goal := target.global_position + Vector2(_side * keep_distance, strafe * PLACEHOLDER_DRIFT_HEIGHT)
	var to := goal - global_position
	if to.length() < 8.0:
		return Vector2.ZERO
	return to.normalized() * speed * clampf(to.length() / 40.0, 0.3, 1.0)

func _start_cast(which: String) -> void:
	windup_left = PLACEHOLDER_WINDUP * windup_scale
	state = "cast"
	state_t = 0.0
	spell = which
	_cast_done = false

func _start_teleport() -> void:
	state = "tp_out"
	state_t = 0.0

## Comes back where a clone stood; the clone takes his old place (so the fighter loses track of him).
func _swap_with_clone() -> void:
	var left := living_clones()
	if left.is_empty():
		return
	var c: GolemClone = left[_rng.randi() % left.size()]
	var was := global_position
	global_position = c.global_position
	c.global_position = was
	c.home = was
	_side = signf(global_position.x - target.global_position.x) if global_position.x != target.global_position.x else 1.0
	teleports += 1

func _cast(which: String) -> void:
	spells_cast.append(which)
	match which:
		"fireball":
			cast_fireballs(fireball_count)
		"clones":
			summon_clones()
		"runes":
			for i in rune_count:
				var rune := LightningRune.new()
				rune.target = target
				var off := Vector2.ZERO if i == 0 else Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(60.0, PLACEHOLDER_RUNE_SCATTER)
				rune.position = target.global_position + off
				_floor().add_child(rune)

## Paper copies appear around him until he has `max_clones`, on free floor where possible. Returns the new ones.
func summon_clones() -> Array:
	var out := []
	var need := max_clones - living_clones().size()
	var view := _floor() as FloorView
	for k in need:
		var spot := global_position
		for tries in 8:
			var p := global_position + Vector2.from_angle(_rng.randf() * TAU) * PLACEHOLDER_CLONE_DISTANCE
			if view == null or (view.walkable.has(FloorView.tile_at(p)) and view.room_at(p) == view.room_at(global_position)):
				spot = p
				break
		var c := GolemClone.new()
		c.golem = self
		c.position = spot
		_floor().add_child(c)
		if target:
			c.activate(target)
		clones.append(c)
		out.append(c)
	return out

## A fan of `n` fireballs aimed at the fighter. Returns them.
func cast_fireballs(n: int, from := Vector2.INF) -> Array:
	var out := []
	var start := global_position + Vector2(0, -60) if from == Vector2.INF else from
	for i in n:
		var s := GolemFireball.new()
		var a := (i - (n - 1) * 0.5) * PLACEHOLDER_FIREBALL_SPREAD
		s.setup("", (target.global_position - start).normalized().rotated(a) * PLACEHOLDER_FIREBALL_SPEED,
			PLACEHOLDER_FIREBALL_DAMAGE, 0.0, target)
		s.element = "fire"
		s.caster = self
		s.position = start
		_floor().add_child(s)
		out.append(s)
	return out

func _show_frame() -> void:
	if _sets.is_empty():
		return
	var set_name := "idle"
	var frames: Array = _sets.idle.frames
	var i := int(_idle_t * _fps) % frames.size()
	if state == "cast":
		set_name = "cast"
		frames = _sets.cast.frames
		i = mini(int(state_t * _fps), frames.size() - 1)
	elif state == "dying":
		set_name = "teleport"
		frames = _sets.teleport.frames
		i = mini(int(state_t / DEATH_TIME * frames.size()), frames.size() - 1)
	elif state in ["tp_out", "tp_in", "storm_out", "storm_in"]:   # collapsing into pages; coming back = backwards
		set_name = "teleport"
		frames = _sets.teleport.frames
		i = mini(int(state_t / PLACEHOLDER_TELEPORT_TIME * frames.size()), frames.size() - 1)
		if state == "tp_in" or state == "storm_in":
			i = frames.size() - 1 - i
	sprite.visible = state != "storm"                   # his body is out flying as the Page Storm
	sprite.texture = frames[i]
	sprite.offset = -_sets[set_name].anchor
	sprite.modulate = Color(1, 0.55, 0.55) if _flash > 0.0 else Color.WHITE

func _draw() -> void:
	pass                                      # no small bar: the boss bar is on top of the screen
