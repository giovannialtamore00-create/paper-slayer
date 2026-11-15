extends Node2D
class_name SlimeBlob
## A blob of the Lumaca's slime trail: slippery like a puddle (the fighter slides on after she stops walking;
## `Fighter.slippery`, set by Dungeon each tick). Dries and fades away after a while. Drawn here, no art file.

const PLACEHOLDER_STAYS := 6.0             # s before it has dried
const PLACEHOLDER_RADIUS := 24.0           # px
const DRY_FADE := 0.8                      # s, fading out at the end
const SLIME := Color(0.72, 0.88, 0.55, 0.5)
const SHINE := Color(1, 1, 1, 0.6)

var left := PLACEHOLDER_STAYS

func _ready() -> void:
	add_to_group("slime")
	z_index = 0

func holds(p: Vector2) -> bool:
	return left > 0.0 and p.distance_to(global_position) <= PLACEHOLDER_RADIUS

func _physics_process(delta: float) -> void:
	left -= delta
	modulate.a = clampf(left / DRY_FADE, 0.0, 1.0)
	if left <= 0.0:
		queue_free()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, PLACEHOLDER_RADIUS, SLIME)
	draw_arc(Vector2.ZERO, PLACEHOLDER_RADIUS * 0.6, PI * 1.1, PI * 1.6, 8, SHINE, 2.0)
	draw_set_transform(Vector2.ZERO)

## True if floor point `p` is on any slime.
static func at(tree: SceneTree, p: Vector2) -> bool:
	for s in tree.get_nodes_in_group("slime"):
		if s.holds(p):
			return true
	return false
