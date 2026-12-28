extends Node2D
class_name BoostFx
## What the boosts from cards look like on the fighter (pen drawings, nothing here changes the game).
## While a boost is on, its own drawing moves around her; when a boost card is played there is also a short burst with
## the card's picture over her head (`burst(id)`). It only reads the fighter's state, so it is right after a rejoin too.
## Two of these live on the fighter: one drawn behind her and one in front, so things can circle around her.
## The wobble comes from the clock, never from randi / randf: online both games must draw the same random numbers.

const PLACEHOLDER_BURST_TIME := 0.6              # s the burst of a played boost card lasts
const PICTURE := Rect2(116, 76, 246, 168)        # where the drawing is inside assets/cards/<id>.png
const INK := Color(0.17, 0.29, 0.54)
const PAPER := Color(0.98, 0.97, 0.93)
const MID := Vector2(0, -Fighter.HERO_PIVOT)
## Every card that boosts her for a while (or until used) -> the colour of its effect.
const COLORS := {
	"shield": Color(0.25, 0.52, 0.85), "rage": Color(0.86, 0.22, 0.16), "fast_boost": Color(0.91, 0.62, 0.15),
	"obiezione": Color(0.85, 0.28, 0.23), "prova_schiacciante": Color(0.91, 0.45, 0.12),
	"cavillo": Color(0.45, 0.35, 0.75), "richiamo": Color(0.2, 0.55, 0.62), "terremoto": Color(0.5, 0.36, 0.22),
	"devastazione": Color(0.75, 0.2, 0.2), "rilassamento": Color(0.2, 0.55, 0.3),
	"risarcimento": Color(0.29, 0.56, 0.85), "peste_nera": Color(0.35, 0.5, 0.2),
	"rinascimento": Color(0.13, 0.62, 0.25), "testuggine": Color(0.75, 0.2, 0.2),
	"panem_circenses": Color(0.85, 0.6, 0.2), "polvere_da_sparo": Color(0.2, 0.2, 0.25),
	"nascondino": Color(0.45, 0.45, 0.5), "capriccio": Color(0.88, 0.3, 0.55), "pisolino": Color(0.4, 0.42, 0.8),
	"greed": Color(0.9, 0.71, 0.13),
}

var front := true
var bursts: Array = []                           # {id, t, art}: boost cards just played
var _t := 0.0
var _shield_seen := 0
var _shield_flash := 0.0                         # 1 -> 0 after the shield softened a hit

static func attach(f: Fighter) -> void:
	for is_front in [false, true]:
		var fx := BoostFx.new()
		fx.front = is_front
		fx.name = "BoostFx" if is_front else "BoostFxBack"
		fx.show_behind_parent = not is_front
		f.add_child(fx)
		if not is_front:
			f.move_child(fx, 0)                  # under her body

## A card was played: shows its burst if it is a boost.
func burst(id: String) -> void:
	if COLORS.has(id):
		bursts.append({"id": id, "t": 0.0, "art": load("res://assets/cards/%s.png" % id)})

## The boosts on her right now (card ids).
func active() -> Array[String]:
	var on: Array[String] = []
	var f := get_parent() as Fighter
	if f == null or f.dead:
		return on
	var hammer := f.get_node_or_null("Hammer")
	var main := f.get_parent()
	for id: String in COLORS:
		var is_on := false
		match id:
			"shield": is_on = f.shield > 0
			"rage": is_on = f.rage_bonus > 0
			"fast_boost": is_on = f.equipment.get("boots") == "fast_boots"
			"obiezione": is_on = f.block_hits > 0
			"prova_schiacciante": is_on = f.next_hit_multiplier > 1 and not f.hiding   # Nascondino has its own x2
			"cavillo": is_on = "deck" in main and main.deck.free_cards > 0
			"richiamo": is_on = "richiamo" in f.passives
			"terremoto": is_on = hammer != null and hammer.quake
			_: is_on = f.has_node("Effect_" + id)
		if is_on:
			on.append(id)
	return on

func _process(delta: float) -> void:
	_t += delta
	var f := get_parent() as Fighter
	if f.shield < _shield_seen:
		_shield_flash = 1.0
	_shield_seen = f.shield
	_shield_flash = maxf(_shield_flash - delta * 4.0, 0.0)
	for b in bursts:
		b.t += delta
	bursts = bursts.filter(func(b): return b.t < PLACEHOLDER_BURST_TIME)
	queue_redraw()

func _draw() -> void:
	var f := get_parent() as Fighter
	var lift := Vector2(0, -Fighter.PLACEHOLDER_FLOAT_HEIGHT if f.floating else 0.0)
	draw_set_transform(lift)
	for id in active():
		_draw_boost(id, f, COLORS[id])
	draw_set_transform(lift)
	for b in bursts:
		_draw_burst(b)

# --- one drawing per boost ---

func _draw_boost(id: String, f: Fighter, col: Color) -> void:
	match id:
		"greed":                                 # gold coins circling her, one per level; faded while on cooldown
			var fade := 0.35 if f.get_node("Effect_greed").cooldown_left > 0.0 else 1.0
			var n := f.card_level("greed")
			for k in n:
				var p := _orbit(k, n, Vector2(36, 12), 1.6)
				if _on_this_side(p):
					var c := Vector2(0, -12) + p
					draw_circle(c, 6.0, Color(col, fade))
					draw_arc(c, 6.0, 0, TAU, 16, Color(INK, fade), 1.6)
					draw_line(c + Vector2(0, -3), c + Vector2(0, 3), Color(INK, fade), 1.6)
		"shield":                                # little shields circling her; fewer as it wears out
			var n := clampi(ceili(f.shield / 3.0), 1, 4)
			for k in n:
				var p := _orbit(k, n, Vector2(34, 11), 2.2)
				if _on_this_side(p):
					_shield_shape(MID + p, 8.0 + 4.0 * _shield_flash, col.lerp(Color.WHITE, _shield_flash * 0.7))
			if front and _shield_flash > 0.0:
				draw_arc(MID, 38, 0, TAU, 32, Color(col, _shield_flash), 3.0)
		"rage":                                  # red flames burning behind her, an anger mark by her head
			if front:
				var c := Vector2(20, -58)
				var r := 5.0 + 1.5 * sin(_t * 14.0)
				for k in 4:
					var a := TAU * k / 4.0 + PI / 4.0
					draw_arc(c + Vector2.from_angle(a) * r, r * 0.7, a + PI * 0.6, a + PI * 1.4, 6, col, 2.5)
				return
			for k in 7:
				var x := (k - 3) * 9.0
				var h := 34.0 + 18.0 * (1.0 - absf(k - 3) / 3.0) + 9.0 * _wob(k)
				var base := Vector2(x, -4.0 - 3.0 * absf(k - 3))
				var tip := Vector2(x + 5.0 * _wob(k + 20), -14.0 - h)
				_flame(base, tip, 8.0, Color(col, 0.75))
				_flame(base, base.lerp(tip, 0.6), 4.5, Color(1.0, 0.68, 0.2, 0.85))
		"fast_boost":                            # speed strokes behind her while she runs, sparks at the boots
			if front:
				for k in 2:
					var s := fposmod(_t * 3.0 + k * 0.5, 1.0)
					draw_line(Vector2((k * 2 - 1) * (12 + 8 * s), 2 - 5 * s), Vector2((k * 2 - 1) * (17 + 10 * s), -1 - 8 * s), Color(col, 1.0 - s), 2.5)
				return
			if f.velocity.length() > 20.0:
				var back := -f.velocity.normalized()
				for k in 6:
					var s := fposmod(_t * 4.0 + k * 0.37, 1.0)
					var from := Vector2(0, -6.0 - k * 9.0) + back * (12 + 26 * s)
					draw_line(from, from + back * (24 - 10 * s), Color(col, 1.0 - s), 3.0)
		"obiezione":                             # a "stop" palm in front of her (the red ring is the fighter's own)
			if front:
				var c := MID + Vector2(-34, -20 + 2.0 * sin(_t * 4.0))
				for k in 4:
					draw_line(c + Vector2(-4.5 + k * 3.0, 0), c + Vector2(-5.5 + k * 3.7, -9.0 - (1.5 if k in [1, 2] else 0.0)), col, 2.6)
				draw_line(c + Vector2(4, 3), c + Vector2(9, -2), col, 2.6)
				draw_circle(c + Vector2(0, 2), 5.5, col)
		"prova_schiacciante":                    # a spinning star around the orange spark: the next hit is big
			if front:
				_star(MID + f.facing * (Fighter.RADIUS + 12), 12.0 + 2.0 * sin(_t * 9.0), 5.0, 8, _t * 3.0, col)
		"cavillo":                               # a price tag with a 0: the next card is free
			if front:
				var c := MID + Vector2(-32, 8 + 2.5 * sin(_t * 3.0))
				var tag := PackedVector2Array([c + Vector2(-8, -7), c + Vector2(5, -7), c + Vector2(10, 0), c + Vector2(5, 7), c + Vector2(-8, 7)])
				_shape(tag, PAPER, col)
				draw_string(ThemeDB.fallback_font, c + Vector2(-4, 5), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
		"richiamo":                              # a curved arrow running back to her
			var pts := PackedVector2Array()
			for k in 19:
				var a := _t * 2.5 + k * 0.18
				pts.append(Vector2(0, -14) + Vector2(cos(a) * 38.0, sin(a) * 14.0))
			for k in 18:
				if (pts[k].y >= -14.0) == front:
					draw_line(pts[k], pts[k + 1], col, 3.5)
			if (pts[18].y >= -14.0) == front:
				var dir := (pts[18] - pts[17]).normalized()
				for side: float in [-0.6, 0.6]:
					draw_line(pts[18], pts[18] - dir.rotated(side) * 11.0, col, 3.5)
		"terremoto":                             # cracks in the paper under her feet
			if not front:
				for k in 6:
					var d := Vector2(cos(TAU * k / 6.0 + 0.3), sin(TAU * k / 6.0 + 0.3) * 0.5)
					var bend := d.orthogonal() * (4.0 if k % 2 == 0 else -4.0)
					var len := 30.0 + 3.0 * sin(_t * 5.0 + k)
					draw_polyline(PackedVector2Array([d * 10.0, d * 17.0 + bend, d * 23.0 - bend * 0.5, d * len]), col, 2.0)
		"devastazione":                          # two big cut strokes sweeping around her: her reach is longer
			for k in 2:
				var a := _t * 4.0 + PI * k
				for s in 10:
					var a0 := a + s * 0.12
					var p0 := Vector2(cos(a0) * 48.0, sin(a0) * 20.0)
					var p1 := Vector2(cos(a0 + 0.12) * 48.0, sin(a0 + 0.12) * 20.0)
					if _on_this_side(p0):
						draw_line(MID + p0, MID + p1, Color(col, 0.35 + 0.06 * s), 1.0 + s * 0.45)
		"rilassamento":                          # leaves drifting down; calm ripples while she stands still
			if not front:
				if f.velocity.length() < TimedEffect.STILL_SPEED:
					for k in 2:
						var s := fposmod(_t * 0.6 + k * 0.5, 1.0)
						_ellipse(Vector2.ZERO, Vector2(14 + 30 * s, 6 + 12 * s), Color(col, 0.9 * (1.0 - s)), 2.0)
				return
			for k in 4:
				var s := fposmod(_t * 0.35 + k * 0.25, 1.0)
				var p := Vector2((k - 1.5) * 19.0 + 7.0 * sin(_t * 2.0 + k * 2.0), -66.0 + 62.0 * s)
				_leaf(p, 0.7 * sin(_t * 2.0 + k * 2.0), 7.0, Color(col, sin(PI * s)))
		"risarcimento":                          # mana drops flowing into her
			if front:
				for k in 5:
					var s := fposmod(_t * 0.8 + k * 0.2, 1.0)
					var p := Vector2.from_angle(TAU * k / 5.0 + s) * lerpf(44.0, 12.0, s)
					_drop(MID + p, 5.0, Color(col, sin(PI * s)))
		"peste_nera":                            # sickly bubbles and buzzing flies
			for k in 6:
				var s := fposmod(_t * 0.6 + k / 6.0, 1.0)
				var p := Vector2((k - 2.5) * 12.0 + 4.0 * sin(_t * 3.0 + k), 2.0 - 58.0 * s)
				if (k % 2 == 0) == front:
					draw_arc(p, 3.0 + 3.0 * s, 0, TAU, 12, Color(col, 1.0 - s), 2.0)
			for k in 3:
				var p := Vector2(cos(_t * 3.1 + k * 2.1) * 30.0, sin(_t * 4.3 + k * 1.7) * 14.0)
				if front:
					draw_circle(MID + Vector2(0, -14) + p, 2.0, Color(0.15, 0.2, 0.1))
		"rinascimento":                          # green plus signs rising
			for k in 5:
				var s := fposmod(_t * 0.7 + k * 0.2, 1.0)
				if (k % 2 == 0) == front:
					_plus(Vector2((k - 2) * 14.0, 0.0 - 62.0 * s), 5.0, Color(col, sin(PI * s)))
		"testuggine":                            # Roman shields locked over her
			if front:
				for k in 5:
					var a := PI + PI * (k + 0.5) / 5.0
					draw_set_transform(MID + Vector2.from_angle(a) * 42.0, a + PI / 2.0)
					var box := PackedVector2Array([Vector2(-11, -7), Vector2(11, -7), Vector2(11, 7), Vector2(-11, 7)])
					_shape(box, col, Color(0.4, 0.1, 0.1))
					draw_circle(Vector2.ZERO, 3.0, Color(0.95, 0.75, 0.25))
				draw_set_transform(Vector2.ZERO)
		"panem_circenses":                       # a golden laurel crown
			if front:
				var c := Vector2(0, -62 + sin(_t * 3.0))
				for side: float in [-1.0, 1.0]:
					for k in 5:
						var a := PI / 2.0 - side * (0.35 + k * 0.42)
						var p := c + Vector2(cos(a) * 20.0, sin(a) * 9.0)
						_leaf(p, a - side * 1.1, 6.0, col)
		"polvere_da_sparo":                      # a sputtering fuse in front of her
			if front:
				var hand := MID + f.facing * 22.0 + Vector2(0, 6)
				draw_circle(hand, 6.0, col)
				var tip := hand + Vector2(6, -13)
				draw_polyline(PackedVector2Array([hand + Vector2(2, -5), hand + Vector2(3, -10), tip]), Color(0.5, 0.4, 0.25), 2.0)
				for k in 6:
					var d := Vector2.from_angle(TAU * k / 6.0 + _wob(k))
					draw_line(tip + d * 2.0, tip + d * (6.0 + 3.0 * _wob(k + 9)), Color(0.98, 0.6, 0.1), 2.0)
		"nascondino":                            # a dashed cut-out line around her
			if front:
				for k in 14:
					var a := TAU * k / 14.0 + _t * 0.5
					var b := a + 0.25
					draw_line(MID + Vector2(cos(a) * 28, sin(a) * 40), MID + Vector2(cos(b) * 28, sin(b) * 40), col, 2.5)
		"capriccio":                             # an angry scribble over her head, steam from her ears
			if front:
				var pts := PackedVector2Array()
				for k in 22:
					pts.append(Vector2(-20 + k * 1.9 + 3.0 * _wob(k), -70 + (6.0 if k % 2 == 0 else -6.0) + 2.0 * _wob(k + 40)))
				draw_polyline(pts, col, 2.0)
				for side in [-1.0, 1.0]:
					var s := fposmod(_t * 2.0 + side * 0.25, 1.0)
					draw_arc(Vector2(side * (24 + 14 * s), -40 - 5 * s), 3.0 + 4.0 * s, 0, TAU, 12, Color(col, 1.0 - s), 2.0)
		"pisolino":                              # a moon and two stars watching over her nap
			if front:
				var c := Vector2(-40, -46 + 2.0 * sin(_t * 2.0))
				var moon := PackedVector2Array()
				for k in 13:
					moon.append(c + Vector2.from_angle(PI * 0.5 + PI * k / 12.0) * 10.0)
				for k in range(1, 12):
					moon.append(c + Vector2(-5.0 * sin(PI * k / 12.0), -10.0 * cos(PI * k / 12.0)))
				_shape(moon, Color(0.98, 0.85, 0.4), col)
				_star(c + Vector2(12, -7), 4.0 + sin(_t * 5.0), 1.5, 4, 0.0, col)
				_star(c + Vector2(17, 6), 3.0 - sin(_t * 5.0), 1.2, 4, 0.0, col)

## Card just played: a ring of pen strokes bursts out of her and the card's picture pops up over her head.
func _draw_burst(b: Dictionary) -> void:
	var k: float = b.t / PLACEHOLDER_BURST_TIME
	var col: Color = COLORS[b.id]
	var out := 1.0 - pow(1.0 - k, 3.0)
	draw_arc(MID, 14.0 + 44.0 * out, 0, TAU, 40, Color(col, 1.0 - k), 5.0 * (1.0 - k) + 1.0)
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12.0)
		draw_line(MID + d * (22.0 + 40.0 * out), MID + d * (30.0 + 48.0 * out), Color(col, 1.0 - k), 3.0)
	var pop := minf(k / 0.15, 1.0)
	var w := 58.0 * pop
	var size := Vector2(w, w * PICTURE.size.y / PICTURE.size.x)
	var r := Rect2(Vector2(0, -100.0 - 14.0 * out) - size * 0.5, size)
	var a := clampf((1.0 - k) * 3.0, 0.0, 1.0)
	draw_texture_rect_region(b.art, r, PICTURE, Color(1, 1, 1, a))
	draw_rect(r, Color(col, a), false, 2.5)

# --- small pen shapes ---

## Steady wobble -1..1 for thing number `k`, changing 9 times a second like the pencil sketches.
func _wob(k: int) -> float:
	var n := sin(k * 12.9898 + floorf(_t * 9.0) * 78.233) * 43758.5453
	return (n - floorf(n)) * 2.0 - 1.0

func _orbit(k: int, n: int, size: Vector2, speed: float) -> Vector2:
	var a := _t * speed + TAU * k / n
	return Vector2(cos(a) * size.x, sin(a) * size.y)

## Lower half of a circle around her = in front of her, upper half = behind.
func _on_this_side(p: Vector2) -> bool:
	return (p.y >= 0.0) == front

func _shape(pts: PackedVector2Array, fill: Color, line: Color) -> void:
	draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	draw_polyline(pts, line, 1.8)

func _shield_shape(c: Vector2, r: float, col: Color) -> void:
	_shape(PackedVector2Array([c + Vector2(-r, -r), c + Vector2(0, -r * 1.25), c + Vector2(r, -r),
		c + Vector2(r * 0.85, r * 0.3), c + Vector2(0, r * 1.3), c + Vector2(-r * 0.85, r * 0.3)]), col, INK)
	draw_line(c + Vector2(0, -r * 0.8), c + Vector2(0, r * 0.8), PAPER, 1.8)
	draw_line(c + Vector2(-r * 0.6, -r * 0.2), c + Vector2(r * 0.6, -r * 0.2), PAPER, 1.8)

func _flame(base: Vector2, tip: Vector2, half: float, col: Color) -> void:
	var belly := base.lerp(tip, 0.35)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-half * 0.7, 0), belly + Vector2(-half, 0), tip,
		belly + Vector2(half, 0), base + Vector2(half * 0.7, 0)]), col)

func _star(c: Vector2, outer: float, inner: float, points: int, turn: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in points * 2:
		pts.append(c + Vector2.from_angle(turn + PI * k / points) * (outer if k % 2 == 0 else inner))
	draw_colored_polygon(pts, col)

func _leaf(c: Vector2, angle: float, r: float, col: Color) -> void:
	var along := Vector2.from_angle(angle)
	var side := along.orthogonal()
	draw_colored_polygon(PackedVector2Array([c - along * r, c - along * r * 0.2 + side * r * 0.45, c + along * r,
		c - along * r * 0.2 - side * r * 0.45]), col)

func _drop(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c, r * 0.75, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.7, -r * 0.2), c + Vector2(0, -r * 1.8), c + Vector2(r * 0.7, -r * 0.2)]), col)

func _plus(c: Vector2, r: float, col: Color) -> void:
	draw_line(c - Vector2(r, 0), c + Vector2(r, 0), col, 3.5)
	draw_line(c - Vector2(0, r), c + Vector2(0, r), col, 3.5)

func _ellipse(c: Vector2, size: Vector2, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for k in 33:
		pts.append(c + Vector2(cos(TAU * k / 32.0) * size.x, sin(TAU * k / 32.0) * size.y))
	draw_polyline(pts, col, width)
