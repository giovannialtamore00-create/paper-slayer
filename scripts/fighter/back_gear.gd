extends Node2D
## Her backpack: the weapons she owns but is not holding (Fighter.backpack), poking out behind her. Hidden when empty.

const INK := Color(0.145, 0.255, 0.54)
const BAG := Color(0.80, 0.55, 0.30)

var _seen := ""

func _process(_delta: float) -> void:
	var f: Fighter = get_parent()
	var side := -1.0 if f.facing.x >= 0.0 else 1.0       # on her back: behind where she faces
	position = Vector2(side * 14.0, f.body.position.y + 9.0)
	scale.x = side
	visible = not f.backpack.is_empty()
	var now := ",".join(f.backpack)
	if now != _seen:
		_seen = now
		queue_redraw()

func _draw() -> void:
	var f: Fighter = get_parent()
	if f.backpack.is_empty():
		return
	for i in f.backpack.size():
		# Each weapon sticks out of the top, fanned outwards.
		draw_set_transform(Vector2(1.0 + i * 3.0, -10.0), -0.25 + i * 0.32)
		_weapon(f.backpack[i])
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-7, -12, 17, 24), BAG)
	draw_rect(Rect2(-7, -12, 17, 24), INK, false, 2.0)
	draw_rect(Rect2(-4, 1, 11, 8), INK, false, 1.5)

## A weapon seen handle down, its end at y = -22.
func _weapon(id: String) -> void:
	match id:
		"scissors":
			draw_line(Vector2(-4, -22), Vector2(3, -2), INK, 2.0)
			draw_line(Vector2(4, -22), Vector2(-3, -2), INK, 2.0)
			draw_arc(Vector2(-4, -23), 3.5, 0, TAU, 12, INK, 1.5)
			draw_arc(Vector2(4, -23), 3.5, 0, TAU, 12, INK, 1.5)
		"pastellone":
			_handle(Color(0.86, 0.3, 0.25), 7.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-3.5, -22), Vector2(0, -29), Vector2(3.5, -22)]), Color(0.95, 0.62, 0.5))
		"martellone":
			_handle(Color(0.85, 0.64, 0.37), 4.0)
			_block(Rect2(-8, -29, 16, 9), Color(0.54, 0.58, 0.65))
		"palline":
			draw_circle(Vector2(0, -18), 6.0, Color.WHITE)
			draw_arc(Vector2(0, -18), 6.0, 0, TAU, 8, INK, 1.5)
		"paletta":
			_handle(Color(0.85, 0.64, 0.37), 4.0)
			_block(Rect2(-6, -31, 12, 11), Color(0.92, 0.35, 0.28))
		"pistola_acqua":
			_block(Rect2(-3, -28, 7, 22), Color(0.25, 0.65, 0.85))
			_block(Rect2(-7, -20, 5, 9), Color(0.95, 0.55, 0.15))
		"spada_gomma":
			_handle(Color(0.94, 0.44, 0.63), 7.0)
			draw_line(Vector2(-6, -12), Vector2(6, -12), INK, 2.5)

func _handle(color: Color, width: float) -> void:
	_block(Rect2(-width * 0.5, -22, width, 20), color)

func _block(rect: Rect2, color: Color) -> void:
	draw_rect(rect, color)
	draw_rect(rect, INK, false, 1.5)
