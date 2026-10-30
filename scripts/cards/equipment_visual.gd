extends Node2D
class_name EquipmentVisual
## Placeholder doodles for equipment given by cards, drawn on the fighter.

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var f := get_parent() as Fighter
	if f == null:
		return
	if f.equipment.get("weapon") == "gummy_sword":
		var side := f.facing.orthogonal() * 16
		var tip := side + f.facing * 30
		draw_line(side, tip, Color(0.95, 0.35, 0.6), 7.0)
		draw_circle(tip, 3.5, Color(0.95, 0.35, 0.6))
		draw_line(side - f.facing.orthogonal() * 6, side + f.facing.orthogonal() * 6, Color(0.17, 0.29, 0.54), 3.0)
	if f.equipment.get("boots") == "fast_boots":
		for x in [-8.0, 8.0]:
			draw_rect(Rect2(Vector2(x - 5, 14), Vector2(10, 7)), Color(0.85, 0.5, 0.1))
