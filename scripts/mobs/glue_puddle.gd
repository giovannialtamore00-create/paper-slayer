extends Node2D
class_name GluePuddle
## The Colla Vinilica's glue on the floor: while the fighter stands in it she walks slowly and can't dash
## (`Fighter.glue_factor`, set by Dungeon each tick). Dries and fades away after a while.

const PLACEHOLDER_SLOW := 0.3              # walking speed in glue
const PLACEHOLDER_STAYS := 8.0             # s before it has dried
const PLACEHOLDER_RADIUS := 46.0           # px, half its width
const FLAT := 0.5                          # its height / its width (an oval on the floor)
const DRY_FADE := 0.6                      # s, fading out at the end
const ART_SIZE := Vector2(59, 20)          # px, the baked sprite

var left := PLACEHOLDER_STAYS

func _ready() -> void:
	add_to_group("glue_puddles")
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/mobs/glue_puddle/frame_00.png")
	sprite.scale = Vector2(PLACEHOLDER_RADIUS * 2.0 / ART_SIZE.x, PLACEHOLDER_RADIUS * 2.0 * FLAT / ART_SIZE.y)
	add_child(sprite)

## True if world point `p` is in the glue.
func holds(p: Vector2) -> bool:
	var d := p - global_position
	return left > 0.0 and pow(d.x / PLACEHOLDER_RADIUS, 2.0) + pow(d.y / (PLACEHOLDER_RADIUS * FLAT), 2.0) <= 1.0

func _physics_process(delta: float) -> void:
	left -= delta
	modulate.a = clampf(left / DRY_FADE, 0.0, 1.0)
	if left <= 0.0:
		queue_free()

## Walking speed multiplier at `p`: PLACEHOLDER_SLOW in any glue puddle, 1 elsewhere.
static func factor_at(tree: SceneTree, p: Vector2) -> float:
	for g in tree.get_nodes_in_group("glue_puddles"):
		if g.holds(p):
			return PLACEHOLDER_SLOW
	return 1.0
