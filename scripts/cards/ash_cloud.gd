extends Node2D
class_name AshCloud
## Vesuvio: grey ash puffs out from the fighter over `radius` and settles. Only a look; the card does the
## damage and the freeze (CardLibrary.apply).

const LIFE := 1.2
const ASH := Color(0.42, 0.42, 0.45)

var radius := 300.0
var t := 0.0
var _flakes: Array[Vector2] = []

static func spawn(parent: Node, pos: Vector2, r: float) -> AshCloud:
	var a := AshCloud.new()
	a.position = pos
	a.radius = r
	parent.add_child(a)
	return a

func _ready() -> void:
	z_index = 6
	for i in 40:
		_flakes.append(Vector2(randf_range(0.2, 1.0), randf() * TAU))

func _process(delta: float) -> void:
	t += delta
	if t >= LIFE:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var k := clampf(t / LIFE, 0.0, 1.0)
	var spread := radius * minf(k * 2.5, 1.0)
	var col := Color(ASH, 0.7 * (1.0 - k))
	draw_arc(Vector2.ZERO, spread, 0, TAU, 64, col, 3.0)
	for f in _flakes:
		draw_circle(Vector2(f.x * spread, 0).rotated(f.y) + Vector2(0, 30.0 * k), 4.0, col)
