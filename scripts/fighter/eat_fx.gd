extends Node2D
class_name EatFx
## Food cards (Panino, Merenda): her free hand brings the food to her mouth, two bites, crumbs, gone.
## Only a drawing: she keeps walking and fighting. The sound is Sfx.CARD_SOUNDS (played on both games online).

const PLACEHOLDER_EAT_TIME := 0.3                # s for the whole gesture (author: 0.3)
const LIFT_PART := 0.4                           # part of it spent bringing the food up; the rest is two bites
const PLACEHOLDER_FOOD_SIZE := 9.5               # px, half the width of the food
const FOODS := ["panino", "merenda"]
const MOUTHS := {"pigtails": Vector2(1, -33), "bimba": Vector2(-1, -26)}   # her mouth, from her feet, facing right
const HIP := Vector2(-17, -14)                   # the hand that holds no weapon
const INK := Color(0.13, 0.13, 0.2)
const SKIN := Color(0.97, 0.82, 0.68)
const SLEEVES := {"pigtails": Color(0.25, 0.25, 0.36), "bimba": Color(0.98, 0.7, 0.8)}

var food := "panino"
var _t := 0.0

## She eats `id`. Another food card right after starts the gesture again. Nothing for cards that aren't food.
static func start(f: Fighter, id: String) -> void:
	if id not in FOODS or f.dead:
		return
	var e: EatFx = f.get_node_or_null("EatFx")
	if e == null:
		e = EatFx.new()
		e.name = "EatFx"
		f.add_child(e)
	e.food = id
	e._t = 0.0

func _process(delta: float) -> void:
	_t += delta
	if _t >= PLACEHOLDER_EAT_TIME:
		queue_free()
	queue_redraw()

## 0 = food at her side, 1 = at her mouth.
func lift() -> float:
	return smoothstep(0.0, 1.0, _t / (PLACEHOLDER_EAT_TIME * LIFT_PART))

## Bites taken so far: 0, 1, 2.
func bites() -> int:
	var k := (_t / PLACEHOLDER_EAT_TIME - LIFT_PART) / (1.0 - LIFT_PART)
	return 0 if k < 0.0 else (1 if k < 0.5 else 2)

func _draw() -> void:
	var f := get_parent() as Fighter
	var side := signf(f.body.scale.x)
	draw_set_transform(Vector2(0, -Fighter.PLACEHOLDER_FLOAT_HEIGHT if f.floating else 0.0), 0.0, Vector2(side, 1.0))
	var mouth: Vector2 = MOUTHS.get(f.hero, MOUTHS.pigtails)
	var up := lift()
	var r := PLACEHOLDER_FOOD_SIZE
	var at := HIP.lerp(mouth + Vector2(-5, 6), up) + Vector2(-7.0 * sin(PI * up), 0)   # swings out a little on the way
	var hand := at + Vector2(-3, r * 0.55)
	var shoulder := Vector2(-11, mouth.y + 11)
	draw_line(shoulder, hand, INK, 7.0)
	draw_line(shoulder, hand, SLEEVES.get(f.hero, SLEEVES.pigtails), 4.2)
	if food == "panino":
		_sandwich(at, r)
	else:
		_apple(at, r * 0.8)
	draw_circle(hand, 4.2, INK)
	draw_circle(hand, 3.0, SKIN)
	# Crumbs fly off with every bite.
	var k := clampf((_t / PLACEHOLDER_EAT_TIME - LIFT_PART) / (1.0 - LIFT_PART), 0.0, 1.0)
	if k > 0.0:
		var crumb := Color(0.88, 0.65, 0.36) if food == "panino" else Color(0.55, 0.78, 0.5)
		for i in 7:
			var d := Vector2.from_angle(-0.4 + i * 0.62)
			var p := mouth + d * (8.0 + 20.0 * k) + Vector2(0, 16.0 * k * k)
			draw_circle(p, 2.4, INK)
			draw_circle(p, 1.5, crumb)

## What is left to eat along the food's width: it loses a third per bite, from the mouth side.
func _right_edge(r: float) -> float:
	return r - bites() * r * 0.6

func _sandwich(c: Vector2, r: float) -> void:
	var x1 := _right_edge(r)
	var top := PackedVector2Array([c + Vector2(-r, -r * 0.2)])
	for k in 9:
		var x := lerpf(-r, x1, k / 8.0)
		top.append(c + Vector2(x, -r * 0.25 - r * 0.6 * sqrt(maxf(1.0 - pow(x / r, 2.0), 0.0))))
	top.append(c + Vector2(x1, -r * 0.2))
	_part(top, Color(0.88, 0.65, 0.36))
	_part(_box(c, -r * 1.05, -r * 0.2, x1, r * 0.05), Color(0.56, 0.8, 0.55))
	_part(_box(c, -r * 1.05, r * 0.05, x1, r * 0.3), Color(0.96, 0.62, 0.7))
	_part(_box(c, -r * 0.95, r * 0.3, x1, r * 0.75), Color(0.88, 0.65, 0.36))

func _box(c: Vector2, x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(x0, y0), c + Vector2(x1, y0), c + Vector2(x1, y1), c + Vector2(x0, y1)])

func _part(pts: PackedVector2Array, fill: Color) -> void:
	draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	draw_polyline(pts, INK, 1.6)

func _apple(c: Vector2, r: float) -> void:
	draw_circle(c, r + 1.6, INK)
	draw_circle(c, r, Color(0.46, 0.74, 0.46))
	draw_line(c + Vector2(0, -r), c + Vector2(3, -r - 6), INK, 2.0)
	for i in bites():                            # bites: pale flesh
		draw_circle(c + Vector2(r * 0.85, -r * 0.45 + i * r * 0.9), r * 0.55, Color(0.97, 0.96, 0.85))
