extends Node2D
class_name ShadowBall
## Palla ombra projectile. Hits the first node in group "enemies" it touches
## (enemies need take_damage(amount)), then disappears.

const RADIUS := 12.0
const HIT_RADIUS := 30.0

var velocity := Vector2.ZERO
var damage := 1
var life := 1.0

func _physics_process(delta: float) -> void:
	position += velocity * delta
	life -= delta
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and e.global_position.distance_to(global_position) < HIT_RADIUS + RADIUS + Mob.pad_of(e):
			if e.has_method("take_damage"):
				e.take_damage(damage)
			queue_free()
			return
	if life <= 0.0:
		queue_free()
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, RADIUS, Color(0.18, 0.06, 0.26))
	draw_arc(Vector2.ZERO, RADIUS + 3, 0, TAU, 20, Color(0.45, 0.2, 0.6, 0.6), 2.0)
