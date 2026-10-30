extends Node2D
## Placeholder test room: a lined paper sheet with ink walls around the edge.

const SIZE := Vector2(1280, 720)
const WALL := 24.0
const PAPER := Color(0.96, 0.94, 0.87)
const LINE := Color(0.62, 0.74, 0.9, 0.6)
const MARGIN := Color(0.9, 0.45, 0.45, 0.6)
const INK := Color(0.17, 0.29, 0.54)

func _ready() -> void:
	_wall(Rect2(0, 0, SIZE.x, WALL))
	_wall(Rect2(0, SIZE.y - WALL, SIZE.x, WALL))
	_wall(Rect2(0, 0, WALL, SIZE.y))
	_wall(Rect2(SIZE.x - WALL, 0, WALL, SIZE.y))

func _wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	body.add_child(shape)
	add_child(body)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), PAPER)
	var y := 60.0
	while y < SIZE.y:
		draw_line(Vector2(0, y), Vector2(SIZE.x, y), LINE, 1.0)
		y += 32.0
	draw_line(Vector2(110, 0), Vector2(110, SIZE.y), MARGIN, 2.0)
	draw_rect(Rect2(Vector2(WALL, WALL) * 0.5, SIZE - Vector2(WALL, WALL)), INK, false, 4.0)
