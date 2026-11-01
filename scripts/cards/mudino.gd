extends Node2D
class_name Mudino
## Pet summoned by the Mudino card. Follows the fighter and now and then says its line in a bubble.
## No boosts yet (the author plans them). Lives next to the fighter, so it changes floors with it.

const LINES := ["mu", "muu", "mu mu", "muuuu", "muu mu"]
const PLACEHOLDER_TALK_MIN := 3.0         # s between lines (random in this range)
const PLACEHOLDER_TALK_MAX := 7.0
const PLACEHOLDER_FOLLOW_GAP := 46.0      # px it stays behind the fighter
const PLACEHOLDER_SPEED := 300.0
const ART_SIZE := 46.0                    # px wide on the map (PLACEHOLDER size)

var fighter: Fighter
var talk_left := 0.0
var rng := RandomNumberGenerator.new()
var bubble: SpeechBubble
var sprite: Sprite2D

func _ready() -> void:
	var net := get_node_or_null("/root/Net")   # by node: tests compile this before the autoload exists
	if net and net.online:
		rng.seed = net.next_seed()   # same Mudino lines on both screens
	z_index = 2
	talk_left = rng.randf_range(0.5, PLACEHOLDER_TALK_MAX)
	_art = BakedSprite.load_set("mudino")    # sketch 20: a little cow, trot loop
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.offset = -_art.anchor
	sprite.texture = _art.frames[0]
	_scale = ART_SIZE / float(sprite.texture.get_width())
	sprite.scale = Vector2.ONE * _scale
	add_child(sprite)
	bubble = SpeechBubble.new()
	bubble.position = Vector2(0, -sprite.texture.get_height() * _scale - 4)
	add_child(bubble)

var _art: Dictionary
var _scale := 1.0
var _trot := 0.0

## Trot frames while moving, standing frame when still; mirrored to face where it walks.
func _animate(delta: float, moving: bool, dx: float) -> void:
	if moving:
		_trot += delta
		sprite.texture = _art.frames[int(_trot * _art.fps) % _art.frames.size()]
	else:
		_trot = 0.0
		sprite.texture = _art.frames[0]
	if absf(dx) > 1.0:
		sprite.scale.x = -_scale if dx < 0.0 else _scale

func _physics_process(delta: float) -> void:
	if fighter == null or not is_instance_valid(fighter):
		return
	var spot := fighter.global_position - fighter.facing * PLACEHOLDER_FOLLOW_GAP
	var to := spot - global_position
	if to.length() > 400.0:
		global_position = spot                  # left behind (teleport, stairs): catch up at once
	elif to.length() > 4.0:
		global_position += to.normalized() * minf(PLACEHOLDER_SPEED * delta, to.length())
	_animate(delta, to.length() > 4.0, to.x)
	talk_left -= delta
	if talk_left <= 0.0:
		say_something()

func say_something() -> void:
	bubble.say(LINES[rng.randi() % LINES.size()])
	talk_left = rng.randf_range(PLACEHOLDER_TALK_MIN, PLACEHOLDER_TALK_MAX)
