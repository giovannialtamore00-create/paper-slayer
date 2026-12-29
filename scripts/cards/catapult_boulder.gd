extends Node2D
class_name CatapultBoulder
## Catapulta: a crumpled paper boulder falls on a spot. Its shadow grows for FALL_TIME, then it lands:
## a QuakeRing (hurts and shoves every enemy in the ring once) and the boulder is gone.

const FALL_TIME := 0.8
const INK := Color(0.17, 0.29, 0.54)

signal landed(hits: int)

var damage := 4
var t := 0.0

static func drop(parent: Node, pos: Vector2, dmg: int) -> CatapultBoulder:
	var b := CatapultBoulder.new()
	b.position = pos
	b.damage = dmg
	parent.add_child(b)
	return b

func _ready() -> void:
	z_index = 6

func _physics_process(delta: float) -> void:   # game time, not drawing time: lands on the same tick on both games online
	t += delta
	if t >= FALL_TIME:
		var ring := QuakeRing.spawn(get_parent(), position, damage)
		landed.emit(ring.hits)
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var k := clampf(t / FALL_TIME, 0.0, 1.0)
	draw_circle(Vector2.ZERO, 10.0 + 22.0 * k, Color(INK, 0.18 + 0.2 * k))   # shadow on the floor
	var p := Vector2(0, -260.0 * (1.0 - k))                                     # the boulder coming down
	draw_circle(p, 26, Color(0.97, 0.96, 0.92))
	draw_arc(p, 26, 0, TAU, 24, INK, 3.0)
	for i in 4:                                                                   # crumple lines
		var a := TAU * i / 4.0 + 0.4
		draw_line(p + Vector2(8, 0).rotated(a), p + Vector2(22, 0).rotated(a + 0.5), INK, 2.0)
