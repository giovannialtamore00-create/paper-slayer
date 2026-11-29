extends Node2D
class_name Follower
## A follower (DESIGN "Followers"): up to MAX_FOLLOWERS at a time, got from a card, follows the fighter and now
## and then says one line of its list in a bubble. Has half the fighter's max health and dies at 0; its powers
## die with it. Mobs never aim at it, but their shots and attacks hurt it when it stands in the area
## (`Follower.hurt_near()` / `Follower.all()`, called by each mob attack). Lives next to the fighter (same parent),
## so it changes floors with her. Subclasses: Mudino, Stagista.

signal died
signal roared(scared: int)

## Ruggito (power): roars now and every PLACEHOLDER_ROAR_EVERY s; enemies near it are scared.
const PLACEHOLDER_ROAR_EVERY := 10.0
const PLACEHOLDER_ROAR_RADIUS := 220.0    # px around the follower
const PLACEHOLDER_SCARE_TIME := 2.0       # s enemies walk away and don't attack
const PLACEHOLDER_ROAR_LINE := "ROAR!"
## Incoraggiamento (power, literate followers only): these join its lines; on each fighter kill it says one
## and the team gains confidence.
const ENCOURAGEMENT_WORDS := ["grande", "forte", "sublime", "potente"]
const GIFT_WORDS := ["peso", "gusoso"]    # gift mode only (DESIGN); gift mode does not exist yet, so unused
const PLACEHOLDER_CONFIDENCE_PER_KILL := 1
const PLACEHOLDER_FOLLOW_GAP := 46.0      # px it stays behind the fighter
const PLACEHOLDER_SPEED := 300.0
const PLACEHOLDER_TALK_MIN := 15.0        # s between lines (random in this range), DESIGN: 15-60 s
const PLACEHOLDER_TALK_MAX := 60.0
const PLACEHOLDER_HEALTH := 5             # only until it knows its fighter: then half her max health
const MAX_FOLLOWERS := 2                  # author 2026-11-29: "max 2"
const PLACEHOLDER_SECOND_GAP := 56.0      # px the second follower walks behind the first

var fighter: Fighter
var lines: Array = []
var talk_min := PLACEHOLDER_TALK_MIN
var talk_max := PLACEHOLDER_TALK_MAX
var max_health := PLACEHOLDER_HEALTH
var health := PLACEHOLDER_HEALTH
var powers: Array[String] = []            # power cards played on it (Ruggito, Incoraggiamento)
var literate := false                     # can use Incoraggiamento's words
var talk_left := 0.0
var roar_left := 0.0
var moving := false                       # walking this frame (for the walk frames)
var rng := RandomNumberGenerator.new()
var bubble: SpeechBubble
var bubble_height := 44.0                 # px above its feet
var health_bar: Node2D

## The fighter's first (oldest) follower, or null.
static func of(f: Fighter) -> Follower:
	var list := all_of(f)
	return list[0] if not list.is_empty() else null

## All the fighter's followers, oldest first.
static func all_of(f: Fighter) -> Array:
	var list := []
	for n in f.get_parent().get_children():
		if n is Follower and not n.is_queued_for_deletion() and n.health > 0:
			list.append(n)
	return list

## Every living follower in the game (for mob attacks).
static func all(tree: SceneTree) -> Array:
	var list := []
	for n in tree.get_nodes_in_group("followers"):
		if n is Follower and not n.is_queued_for_deletion() and n.health > 0:
			list.append(n)
	return list

## A mob attack's area: every follower within `radius` of `pos` takes `amount`. `skip` (optional Dictionary)
## holds followers this attack already hit: they are skipped, new ones are added. Returns how many it hit.
static func hurt_near(tree: SceneTree, pos: Vector2, radius: float, amount: int, skip = null) -> int:
	var n := 0
	for fo in all(tree):
		if skip != null and skip.has(fo):
			continue
		if fo.global_position.distance_to(pos) <= radius:
			if skip != null:
				skip[fo] = true
			fo.take_damage(amount)
			n += 1
	return n

## Joins the fighter with half her max health (rounded up), full.
func set_fighter(f: Fighter) -> void:
	fighter = f
	max_health = maxi(ceili(f.max_health / 2.0), 1)
	health = max_health

func _ready() -> void:
	add_to_group("followers")
	var net := get_node_or_null("/root/Net")   # by node: tests compile this before the autoload exists
	if net and net.online:
		rng.seed = net.next_seed()   # same lines on both screens
	z_index = 2
	talk_left = rng.randf_range(0.5, talk_max)
	bubble = SpeechBubble.new()
	bubble.position = Vector2(0, -bubble_height)
	add_child(bubble)
	health_bar = HealthBar.new()
	health_bar.position = Vector2(0, 10)
	add_child(health_bar)

func _physics_process(delta: float) -> void:
	if fighter == null or not is_instance_valid(fighter):
		return
	var spot := fighter.global_position - fighter.facing * PLACEHOLDER_FOLLOW_GAP
	if all_of(fighter).find(self) == 1:      # the second one walks behind the first, not on top of it
		spot -= fighter.facing * PLACEHOLDER_SECOND_GAP
	var to := spot - global_position
	moving = false
	if to.length() > 400.0:
		global_position = spot                  # left behind (teleport, stairs): catch up at once
	elif to.length() > 4.0:
		global_position += to.normalized() * minf(PLACEHOLDER_SPEED * delta, to.length())
		moving = true
		if absf(to.x) > 1.0:
			_face(to.x < 0.0)
	talk_left -= delta
	if talk_left <= 0.0:
		say_something()
	if "ruggito" in powers:
		roar_left -= delta
		if roar_left <= 0.0:
			roar()

## A power card played on this follower. Powers last as long as the follower lives.
func add_power(id: String) -> void:
	if id in powers:
		return
	powers.append(id)
	if id == "ruggito":
		roar()
	elif id == "incoraggiamento":
		lines.append_array(ENCOURAGEMENT_WORDS)
		fighter.killed.connect(_on_fighter_kill)

## Incoraggiamento: cheers the kill with one of its words, +1 confidence.
func _on_fighter_kill(_enemy: Node) -> void:
	bubble.say(ENCOURAGEMENT_WORDS[rng.randi() % ENCOURAGEMENT_WORDS.size()])
	get_node("/root/Game").add_confidence(PLACEHOLDER_CONFIDENCE_PER_KILL)   # by node: tests compile this before Game exists

## Ruggito: bubble, ring, and every enemy within the radius is scared. Returns how many.
func roar() -> int:
	roar_left = PLACEHOLDER_ROAR_EVERY
	bubble.say(PLACEHOLDER_ROAR_LINE)
	var ring := RoarRing.new()
	add_child(ring)
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and e.has_method("scare") and not e.is_queued_for_deletion() \
				and e.global_position.distance_to(global_position) <= PLACEHOLDER_ROAR_RADIUS:
			e.scare(PLACEHOLDER_SCARE_TIME)
			n += 1
	roared.emit(n)
	return n

## The roar's pen rings, growing out to the scare radius and fading.
class RoarRing extends Node2D:
	const TIME := 0.45
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		if t >= TIME:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k := t / TIME
		var c := Color(0.13, 0.23, 0.55, 1.0 - k)
		for i in 3:
			var r := Follower.PLACEHOLDER_ROAR_RADIUS * clampf(k - i * 0.12, 0.05, 1.0)
			draw_arc(Vector2(0, -20), r, 0.0, TAU, 48, c, 2.5 - i * 0.6)

## Mirrors the art to face left or right.
func _face(_left: bool) -> void:
	pass

func say_something() -> void:
	if lines.is_empty():
		return
	bubble.say(lines[rng.randi() % lines.size()])
	talk_left = rng.randf_range(talk_min, talk_max)

func take_damage(amount: int) -> void:
	if health <= 0:
		return
	health = maxi(health - amount, 0)
	if health_bar:
		health_bar.queue_redraw()
	if health == 0:
		died.emit()
		queue_free()

## A short pen bar under its feet, shown once it has lost health.
class HealthBar extends Node2D:
	const W := 34.0

	func _draw() -> void:
		var fo: Follower = get_parent()
		if fo.health >= fo.max_health:
			return
		draw_rect(Rect2(-W / 2, 0, W * fo.health / float(fo.max_health), 5), Color(0.75, 0.15, 0.15))
		draw_rect(Rect2(-W / 2, 0, W, 5), Color(0.13, 0.23, 0.55), false, 1.5)
