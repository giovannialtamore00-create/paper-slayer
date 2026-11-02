extends Follower
class_name Mudino
## Pet summoned by the Mudino card: a follower (counts toward the one-follower limit). Follows the fighter
## and now and then says its line in a bubble.

const LINES := ["mu", "muu", "mu mu", "muuuu", "muu mu"]
const PLACEHOLDER_MU_TALK_MIN := 3.0      # s between lines (random in this range); DESIGN says 15-60, kept as built
const PLACEHOLDER_MU_TALK_MAX := 7.0
const ART_SIZE := 46.0                    # px wide on the map (PLACEHOLDER size)

var sprite: Sprite2D
var _art: Dictionary
var _scale := 1.0
var _trot := 0.0

func _init() -> void:
	lines = LINES.duplicate()
	talk_min = PLACEHOLDER_MU_TALK_MIN
	talk_max = PLACEHOLDER_MU_TALK_MAX

func _ready() -> void:
	_art = BakedSprite.load_set("mudino")    # sketch 20: a little cow, trot loop
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.offset = -_art.anchor
	sprite.texture = _art.frames[0]
	_scale = ART_SIZE / float(sprite.texture.get_width())
	sprite.scale = Vector2.ONE * _scale
	add_child(sprite)
	bubble_height = sprite.texture.get_height() * _scale + 4
	super()

## Trot frames while moving, standing frame when still.
func _process(delta: float) -> void:
	if moving:
		_trot += delta
		sprite.texture = _art.frames[int(_trot * _art.fps) % _art.frames.size()]
	else:
		_trot = 0.0
		sprite.texture = _art.frames[0]

func _face(left: bool) -> void:
	sprite.scale.x = -_scale if left else _scale
