extends Node2D
class_name Follower
## A follower (DESIGN "Followers"): one at a time, got from a card, follows the fighter and now and then
## says one line of its list in a bubble. Has health and can die; its powers die with it.
## Mobs still target the fighter and nothing hits followers yet. Lives next to the fighter (same parent),
## so it changes floors with her. Subclasses: Mudino, Stagista.

signal died

const PLACEHOLDER_FOLLOW_GAP := 46.0      # px it stays behind the fighter
const PLACEHOLDER_SPEED := 300.0
const PLACEHOLDER_TALK_MIN := 15.0        # s between lines (random in this range), DESIGN: 15-60 s
const PLACEHOLDER_TALK_MAX := 60.0
const PLACEHOLDER_HEALTH := 5

var fighter: Fighter
var lines: Array = []
var talk_min := PLACEHOLDER_TALK_MIN
var talk_max := PLACEHOLDER_TALK_MAX
var max_health := PLACEHOLDER_HEALTH
var health := PLACEHOLDER_HEALTH
var powers: Array[String] = []            # power cards played on it (Ruggito, Incoraggiamento)
var literate := false                     # can use Incoraggiamento's words
var talk_left := 0.0
var moving := false                       # walking this frame (for the walk frames)
var rng := RandomNumberGenerator.new()
var bubble: SpeechBubble
var bubble_height := 44.0                 # px above its feet

## The fighter's follower, or null.
static func of(f: Fighter) -> Follower:
	for n in f.get_parent().get_children():
		if n is Follower and not n.is_queued_for_deletion():
			return n
	return null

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

func _physics_process(delta: float) -> void:
	if fighter == null or not is_instance_valid(fighter):
		return
	var spot := fighter.global_position - fighter.facing * PLACEHOLDER_FOLLOW_GAP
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
	if health == 0:
		died.emit()
		queue_free()
