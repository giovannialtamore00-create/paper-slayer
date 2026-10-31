extends Mob
class_name BookGolem
## Boss of the Great Auditorium (sketch 11, `bash tools/bake_boss.sh`): a giant of loose pages over a paper tornado.
## Hovers at a distance, strafing around the fighter, and casts one spell every few seconds, in turn:
##   Fireball  - a fan of fireballs; fire hits burn Player B's hand. Snip one (or hit it) to send it back: fire damage.
##   Page Storm - a ring of sharp pages spreads out from him; dash or roll through it.
##   Lightning Runes - ink circles on the floor (one under the fighter), lightning strikes them after a moment.
## Passives: physical damage x0.5, fire damage x2; card stuns (Ordine, Campanella, Sciopero) and Sentenza don't work.
## Health bar across the top of the screen while the fight is on.

const PLACEHOLDER_HEALTH := 30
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
const PLACEHOLDER_FIREBALL_DAMAGE := 1
const PLACEHOLDER_RUNES := 3
const PLACEHOLDER_RUNE_SCATTER := 150.0       # px around the fighter for the runes after the first
const PLACEHOLDER_ART_SCALE := 1.15
const PLACEHOLDER_BUBBLE := "SHHH! SILENCE!"
const CAST_AT := 0.5                          # s into the cast animation: the spell goes off
const DEATH_TIME := 1.0                       # s: collapses into pages (teleport frames), then gone
const SPELLS := ["fireball", "page_storm", "runes"]

var hp := 0.0                                 # exact health (halved hits leave fractions); `health` = ceil(hp)
var state := "hover"                          # hover / cast / dying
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
func take_damage(amount: int) -> void:
	_hurt(amount * PLACEHOLDER_PHYSICAL_TAKEN)

## Fire hit (a fireball sent back): doubled.
func take_fire_damage(amount: int) -> void:
	_hurt(amount * PLACEHOLDER_FIRE_TAKEN)

func _hurt(amount: float) -> void:
	if health <= 0 or state == "dying":
		return
	hp = maxf(hp - amount, 0.0)
	health = ceili(hp)
	_flash = PLACEHOLDER_HIT_FLASH
	if health == 0:
		_on_zero_health()

func _on_zero_health() -> void:
	state = "dying"
	state_t = 0.0
	velocity = Vector2.ZERO
	remove_from_group("enemies")
	defeated.emit(self)

func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_idle_t += delta
	state_t += delta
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
			if state_t >= PLACEHOLDER_SPELL_GAP:
				_start_cast(SPELLS[spell_index % SPELLS.size()])
				spell_index += 1
		"cast":
			velocity = Vector2.ZERO
			if not _cast_done and state_t >= CAST_AT:
				_cast_done = true
				_cast(spell)
			if state_t >= _sets.cast.frames.size() / _fps:
				state = "hover"
				state_t = 0.0
	move_and_slide()
	var dx := target.global_position.x - global_position.x
	if absf(dx) > 4.0:
		body.scale.x = absf(body.scale.x) * signf(dx)
	_show_frame()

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
	state = "cast"
	state_t = 0.0
	spell = which
	_cast_done = false

func _cast(which: String) -> void:
	spells_cast.append(which)
	match which:
		"fireball":
			cast_fireballs(PLACEHOLDER_FIREBALLS)
		"page_storm":
			var storm := PageStorm.new()
			storm.target = target
			storm.position = global_position
			_floor().add_child(storm)
		"runes":
			for i in PLACEHOLDER_RUNES:
				var rune := LightningRune.new()
				rune.target = target
				var off := Vector2.ZERO if i == 0 else Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(60.0, PLACEHOLDER_RUNE_SCATTER)
				rune.position = target.global_position + off
				_floor().add_child(rune)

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
	sprite.texture = frames[i]
	sprite.offset = -_sets[set_name].anchor
	sprite.modulate = Color(1, 0.55, 0.55) if _flash > 0.0 else Color.WHITE

func _draw() -> void:
	pass                                      # no small bar: the boss bar is on top of the screen
