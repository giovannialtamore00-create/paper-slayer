extends Node2D
class_name HitScraps
## Hit effect where a blow lands: a blue ink splat and a few torn paper scraps flying out (mostly
## away from the hitter), spinning and fading. Spawned by whatever takes the hit (mobs, dummies; the fighter in red).

const PLACEHOLDER_LIFE := 0.4            # s the effect lasts
const PLACEHOLDER_SCRAPS := 6            # paper scraps per hit
const PLACEHOLDER_SCRAP_SPEED := 260.0   # px/s, start speed of a scrap (slows down)
const PLACEHOLDER_SPLAT_SIZE := 13.0     # px, ink splat radius
const INK := Color(0.17, 0.29, 0.54)
const PAPER := Color(0.98, 0.97, 0.93)

var _t := 0.0
var _ink := INK
var _scraps: Array = []   # {pos, vel, rot, spin, size}
var _blots: Array = []    # {pos, r}: the ink splat (a big blot and drops around it)

## Adds the effect at `at` (world). `away` = direction the hit pushes (zero = all around).
static func spawn(parent: Node, at: Vector2, away := Vector2.ZERO, ink_color := INK) -> HitScraps:
	var s := HitScraps.new()
	s._ink = ink_color
	s._setup(away)
	parent.add_child(s)
	s.global_position = at
	return s

func _setup(away: Vector2) -> void:
	z_index = 5
	var base := away.angle() if away.length() > 0.01 else randf() * TAU
	var spread := PI * 0.6 if away.length() > 0.01 else PI
	for i in PLACEHOLDER_SCRAPS:
		var a := base + randf_range(-spread, spread)
		_scraps.append({"pos": Vector2.ZERO, "vel": Vector2.from_angle(a) * PLACEHOLDER_SCRAP_SPEED * randf_range(0.5, 1.1),
			"rot": randf() * TAU, "spin": randf_range(-14.0, 14.0), "size": randf_range(4.0, 7.0)})
	_blots.append({"pos": Vector2.ZERO, "r": PLACEHOLDER_SPLAT_SIZE * 0.6})
	for i in 5:
		var a := base + randf_range(-PI * 0.7, PI * 0.7)
		_blots.append({"pos": Vector2.from_angle(a) * PLACEHOLDER_SPLAT_SIZE * randf_range(0.5, 1.2),
			"r": PLACEHOLDER_SPLAT_SIZE * randf_range(0.15, 0.35)})

func _process(delta: float) -> void:
	_t += delta
	if _t >= PLACEHOLDER_LIFE:
		queue_free()
		return
	for s in _scraps:
		s.pos += s.vel * delta
		s.vel *= exp(-7.0 * delta)
		s.rot += s.spin * delta
	queue_redraw()

func _draw() -> void:
	var k := _t / PLACEHOLDER_LIFE
	# Ink splat: pops to full size fast, then fades.
	var grow := minf(k / 0.15, 1.0)
	var ink := Color(_ink, 0.75 * _ink.a * (1.0 - k))
	for b in _blots:
		draw_circle(b.pos * grow, b.r * grow, ink)
	# Paper scraps: small torn quads with a pen outline.
	var a := 1.0 - k * k
	for s in _scraps:
		var r: float = s.size
		var pts := PackedVector2Array([Vector2(-r, -r * 0.6), Vector2(r * 0.8, -r * 0.8), Vector2(r, r * 0.5), Vector2(-r * 0.6, r * 0.7)])
		var tr := Transform2D(s.rot, s.pos)
		pts = tr * pts
		draw_colored_polygon(pts, Color(PAPER, a))
		pts.append(pts[0])
		draw_polyline(pts, Color(_ink, a), 1.5)
