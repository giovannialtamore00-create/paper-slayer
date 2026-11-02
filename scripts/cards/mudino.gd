extends Follower
class_name Mudino
## Pet summoned by the Mudino card: a follower (counts toward the one-follower limit). Follows the fighter
## and now and then says its line in a bubble.

const LINES := ["mu", "muu", "mu mu", "muuuu", "muu mu"]
const PLACEHOLDER_MU_TALK_MIN := 3.0      # s between lines (random in this range); DESIGN says 15-60, kept as built
const PLACEHOLDER_MU_TALK_MAX := 7.0
const ART_SIZE := 40.0                    # px drawn

var sprite: Sprite2D

func _init() -> void:
	lines = LINES.duplicate()
	talk_min = PLACEHOLDER_MU_TALK_MIN
	talk_max = PLACEHOLDER_MU_TALK_MAX
	bubble_height = ART_SIZE + 4

func _ready() -> void:
	super()
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/cards/mudino.png")
	var t := sprite.texture.get_size()
	sprite.scale = Vector2.ONE * ART_SIZE / maxf(t.x, t.y)
	sprite.position = Vector2(0, -ART_SIZE * 0.5)
	add_child(sprite)

func _face(left: bool) -> void:
	sprite.flip_h = left
