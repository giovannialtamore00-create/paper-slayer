extends Node2D
class_name PageStorm
## Book Golem spell: his body comes apart into a ring of sharp pages that spreads out, then flies back to him like
## a boomerang (he rebuilds when it arrives). Hurts the fighter once on the way out and once on the way back;
## a dash or roll goes through it unharmed.

signal finished

const PLACEHOLDER_SPEED := 230.0              # px/s the ring grows (and shrinks back)
const PLACEHOLDER_START_RADIUS := 40.0
const PLACEHOLDER_MAX_RADIUS := 360.0
const PLACEHOLDER_BAND := 22.0                # px half-thickness that hurts
const PLACEHOLDER_DAMAGE := Damage.SMALL
const PAGES := 28
const INK := Color(0.13, 0.23, 0.55)
const SCRIBBLE := Color(0.43, 0.48, 0.6)
const RUNE := Color(0.23, 0.56, 0.88)

var target: Fighter
var radius := PLACEHOLDER_START_RADIUS
var returning := false
var hit := false                              # hit the fighter on the current pass
var _followers_hit := {}                      # followers hit on the current pass
var hits := 0
var _spin := 0.0

func _ready() -> void:
	z_index = 4

func _physics_process(delta: float) -> void:
	_spin += delta * (2.2 if not returning else -2.6)
	radius += PLACEHOLDER_SPEED * delta * (-1.0 if returning else 1.0)
	for fo in Follower.all(get_tree()):
		if not _followers_hit.has(fo) and absf(fo.global_position.distance_to(global_position) - radius) <= PLACEHOLDER_BAND:
			_followers_hit[fo] = true
			fo.take_damage(PLACEHOLDER_DAMAGE)
	if not hit and is_instance_valid(target) and not target.dead and not target.is_dashing() and not target.is_rolling():
		if absf(target.global_position.distance_to(global_position) - radius) <= PLACEHOLDER_BAND:
			hit = true
			hits += 1
			target.take_damage(PLACEHOLDER_DAMAGE)
	if not returning and radius >= PLACEHOLDER_MAX_RADIUS:
		returning = true
		hit = false
		_followers_hit.clear()
	elif returning and radius <= PLACEHOLDER_START_RADIUS:
		finished.emit()
		queue_free()
	queue_redraw()

func _draw() -> void:
	# A faint blue whirl under the pages, then the golem's pages: paper, pen outline, scribbles, a few blue runes.
	draw_arc(Vector2.ZERO, radius, 0, TAU, 72, Color(0.42, 0.75, 1.0, 0.3), 10.0)
	for i in PAGES:
		var a := TAU * i / PAGES + _spin
		var wob := sin(a * 3.0 + _spin * 2.0) * 6.0
		var p := Vector2.from_angle(a) * (radius + wob)
		var x := Transform2D(a + _spin * 1.7 + i, p)
		var pts := PackedVector2Array([x * Vector2(-13, -9), x * Vector2(13, -9), x * Vector2(13, 9), x * Vector2(-13, 9), x * Vector2(-13, -9)])
		draw_colored_polygon(pts, Color(1, 0.99, 0.96))
		draw_polyline(pts, INK, 2.0)
		if i % 4 == 0:
			draw_arc(x * Vector2(-4, 0), 4.5, 0, TAU, 12, RUNE, 1.4)
			draw_line(x * Vector2(4, -3), x * Vector2(9, -3), SCRIBBLE, 1.2)
			draw_line(x * Vector2(4, 2), x * Vector2(9, 2), SCRIBBLE, 1.2)
		else:
			for row in [-4.0, 0.0, 4.0]:
				draw_line(x * Vector2(-8, row), x * Vector2(8 - absf(row), row), SCRIBBLE, 1.2)
