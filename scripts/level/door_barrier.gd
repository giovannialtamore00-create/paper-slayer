extends StaticBody2D
class_name DoorBarrier
## Taped-on paper strip closing a room's doorway tiles (solid, layer 1 like the walls).

const T := LevelData.TILE
const INK := Color(0.13, 0.23, 0.55)
const PAPER := Color(1, 0.99, 0.95)
const TAPE := Color(0.95, 0.85, 0.45, 0.8)

var tiles: Array[Vector2i] = []

func setup(door_tiles: Array[Vector2i]) -> void:
	tiles = door_tiles
	z_index = 2
	collision_layer = Fighter.LAYER_WALLS | Fighter.LAYER_TALL   # also stops shots and sight
	for t in tiles:
		var shape := CollisionShape2D.new()
		var b := RectangleShape2D.new()
		b.size = Vector2(T, T)
		shape.shape = b
		shape.position = FloorView.tile_center(t)
		add_child(shape)
	queue_redraw()

func _draw() -> void:
	for t in tiles:
		var r := Rect2(Vector2(t) * T, Vector2(T, T)).grow(-3)
		draw_rect(r, PAPER)
		draw_rect(r, INK, false, 2.5)
		# Crossed-out like a struck line in a notebook.
		draw_line(r.position + Vector2(6, 6), r.end - Vector2(6, 6), INK, 2.0, true)
		draw_line(Vector2(r.end.x - 6, r.position.y + 6), Vector2(r.position.x + 6, r.end.y - 6), INK, 2.0, true)
		draw_rect(Rect2(r.position + Vector2(r.size.x * 0.3, -4), Vector2(r.size.x * 0.4, 10)), TAPE)
		draw_rect(Rect2(Vector2(r.position.x + r.size.x * 0.3, r.end.y - 6), Vector2(r.size.x * 0.4, 10)), TAPE)
