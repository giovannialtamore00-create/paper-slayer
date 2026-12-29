class_name KinderProps
## Kindergarten props, grounds and wall decorations (Act II), drawn onto a FloorView in its pen + coloured-pencil
## style. Data keys are described in level2_data.gd.

const T := LevelData.TILE
const INK := FloorView.INK
const INK_SOFT := FloorView.INK_SOFT
const WOOD := FloorView.WOOD
const WOOD_DARK := FloorView.WOOD_DARK
const METAL := FloorView.METAL
const STONE := FloorView.STONE
const WHITE := Color(1, 1, 1, 0.95)
const CRAYONS := [Color(0.86, 0.27, 0.24, 0.7), Color(0.96, 0.78, 0.22, 0.75), Color(0.33, 0.62, 0.36, 0.7),
	Color(0.27, 0.47, 0.8, 0.7), Color(0.9, 0.5, 0.7, 0.7), Color(0.95, 0.55, 0.2, 0.75)]
const GRASS := Color(0.5, 0.76, 0.4, 0.2)
const HEDGE := Color(0.3, 0.58, 0.28, 0.5)
const HEDGE_INK := Color(0.16, 0.38, 0.2)
const ASPHALT := Color(0.5, 0.5, 0.56, 0.14)
const ROAD := Color(0.42, 0.42, 0.48, 0.42)
const SAND := Color(0.94, 0.82, 0.48, 0.5)
const WATER := Color(0.45, 0.7, 0.92, 0.5)
const JUICE := Color(0.96, 0.62, 0.2, 0.45)
const SOIL := Color(0.5, 0.34, 0.2, 0.5)
const DIM := Color(0.16, 0.18, 0.34, 0.24)

const KINDS := ["easel", "kid_table", "paint", "loo", "sink", "hatch", "long_table", "cart", "cubby", "cot",
	"toy_shelf", "ball_pit", "trike", "cone", "slide", "swing", "seesaw", "tree", "mould", "lettuce", "can",
	"scarecrow", "fountain"]
const LOW := ["kid_table", "long_table", "cot", "seesaw"]            # the Rotolata roll passes under
const SHOTS_PASS := ["kid_table", "long_table", "cot", "seesaw", "trike", "cone", "lettuce", "mould", "ball_pit",
	"fountain", "can", "paint"]                                      # short: shots fly over (FloorView.is_tall)
const ROUND :=["tree", "fountain", "cone", "scarecrow"]             # round collision

static func crayon(v: FloorView, r: Rect2, i: int) -> Color:
	return CRAYONS[int(v._rand(r, i) * CRAYONS.size()) % CRAYONS.size()]

## A wobbly filled blob (puddles, canopies).
static func blob(v: FloorView, r: Rect2, col: Color, outline := true) -> void:
	var pts := PackedVector2Array()
	var c := r.get_center()
	for j in 20:
		var a := TAU * j / 20.0
		var k := 0.82 + 0.18 * sin(a * 3.0 + r.position.x)
		pts.append(c + Vector2(cos(a) * r.size.x * 0.5 * k, sin(a) * r.size.y * 0.5 * k))
	v.pen.draw_colored_polygon(pts, col)
	if outline:
		pts.append(pts[0])
		v.pen.draw_polyline(pts, Color(col, 0.9), 1.5, true)

# ---------- ground, under the walls and props ----------

static func draw_hedge(v: FloorView, r: Rect2) -> void:
	v.pen.draw_rect(r, HEDGE)
	for k in 3:
		var p := r.position + Vector2(v._rand(r, k) * T, v._rand(r, k + 5) * T)
		v.pen.draw_arc(p, 7.0, PI, TAU, 6, HEDGE_INK, 1.2, true)

static func draw_ground(v: FloorView, room: Dictionary) -> void:
	var r := FloorView.px(room.rect)
	match room.get("ground", ""):
		"grass":
			v.pen.draw_rect(r, GRASS)
			for k in int(r.get_area() / 9000.0):
				var p := r.position + Vector2(v._rand(r, k) * r.size.x, v._rand(r, k + 99) * r.size.y)
				v.pen.draw_line(p, p + Vector2(-3, -8), HEDGE_INK * Color(1, 1, 1, 0.45), 1.2)
				v.pen.draw_line(p, p + Vector2(3, -7), HEDGE_INK * Color(1, 1, 1, 0.45), 1.2)
		"asphalt":
			v.pen.draw_rect(r, ASPHALT)
		"paving":
			v.pen.draw_rect(r, STONE)
			var x := r.position.x + T
			while x < r.end.x:
				v.pen.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), INK_SOFT, 1.0)
				x += T
			var y := r.position.y + T
			while y < r.end.y:
				v.pen.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), INK_SOFT, 1.0)
				y += T
	if room.has("rug"):
		var rug := FloorView.px(room.rug)
		v.pen.draw_rect(rug, Color(0.5, 0.74, 0.5, 0.3))
		v._ink_rect(rug, INK, 2.0)
		var fx := rug.position.x + 5.0
		while fx < rug.end.x:                                  # fringe on the two short sides
			v.pen.draw_line(Vector2(fx, rug.position.y), Vector2(fx, rug.position.y - 6), INK_SOFT, 1.0)
			v.pen.draw_line(Vector2(fx, rug.end.y), Vector2(fx, rug.end.y + 6), INK_SOFT, 1.0)
			fx += 8.0
	for road in room.get("roads", []):
		v.pen.draw_rect(FloorView.px(road), ROAD)
	for road in room.get("roads", []):                        # dashed middle line along the long side
		var rr := FloorView.px(road)
		var along := Vector2.RIGHT if rr.size.x >= rr.size.y else Vector2.DOWN
		var a := rr.get_center() - along * (maxf(rr.size.x, rr.size.y) * 0.5 - 12.0)
		var d := 0.0
		while d < maxf(rr.size.x, rr.size.y) - 36.0:
			v.pen.draw_line(a + along * d, a + along * (d + 18.0), WHITE, 2.5)
			d += 40.0
	for z in room.get("zebras", []):
		var zr := FloorView.px(z)
		v.pen.draw_rect(zr, Color(0.42, 0.42, 0.48, 0.5))
		var zy := zr.position.y + 6.0
		while zy < zr.end.y - 6.0:
			v.pen.draw_rect(Rect2(zr.position.x + 4, zy, zr.size.x - 8, 8), WHITE)
			zy += 16.0
	for s in room.get("sand", []):
		var sr := FloorView.px(s)
		v.pen.draw_rect(sr, SAND)
		for k in int(sr.get_area() / 2500.0):
			v.pen.draw_circle(sr.position + Vector2(v._rand(sr, k) * sr.size.x, v._rand(sr, k + 77) * sr.size.y), 1.3, Color(0.6, 0.45, 0.2, 0.6))
		v.pen.draw_rect(sr.grow(3), WOOD_DARK, false, 7.0)          # wooden rim
		v._ink_rect(sr.grow(7), INK, 2.0)
		v._ink_rect(sr, INK_SOFT, 1.2)
	for p in room.get("puddles", []):
		var pr := FloorView.px(p).grow(-3)
		blob(v, pr, JUICE if room.id == "mensa" else WATER)
		v.pen.draw_arc(pr.get_center() + Vector2(-pr.size.x * 0.15, -pr.size.y * 0.1), pr.size.y * 0.2, PI, PI * 1.6, 6, WHITE, 2.0, true)
	if room.has("slide"):                                     # footprints on the tile that starts the slide
		var f := FloorView.tile_center(room.slide.from)
		for k in 3:
			v.pen.draw_line(f + Vector2(-14 + k * 10, 8), f + Vector2(-8 + k * 10, 8), INK_SOFT, 3.0)
		v.pen.draw_string(v._font, f + Vector2(-16, -2), ">>", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK_SOFT)

## Things on a wall line or on the floor that are only drawn. `tile` = the tile whose top edge is the wall line.
static func draw_decor(v: FloorView, kind: String, tile: Vector2i) -> void:
	var at := Vector2(tile) * T
	var seed_rect := Rect2(at, Vector2(T, T))
	match kind:
		"drawing":                                            # a kid's drawing taped on the wall above a corridor
			for k in 2:
				var c := at + Vector2(22 + k * 46, -17)
				v.pen.draw_set_transform(c, (v._rand(seed_rect, k) - 0.5) * 0.3)
				var sheet := Rect2(-17, -13, 34, 26)
				v.pen.draw_rect(sheet, WHITE)
				v.pen.draw_rect(sheet, INK, false, 1.5)
				v.pen.draw_circle(Vector2(-8, -5), 4.0, CRAYONS[1])                      # sun
				v.pen.draw_rect(Rect2(1, -2, 10, 9), crayon(v, seed_rect, k + 3))         # house
				v.pen.draw_line(Vector2(-1, -2), Vector2(6, -9), INK, 1.2)
				v.pen.draw_line(Vector2(6, -9), Vector2(13, -2), INK, 1.2)
				v.pen.draw_line(Vector2(-15, 9), Vector2(15, 9), CRAYONS[2], 2.5)        # grass
				v.pen.draw_rect(Rect2(-5, -16, 10, 5), Color(0.9, 0.85, 0.6, 0.9))       # tape
				v.pen.draw_set_transform(Vector2.ZERO)
		"hooks":                                              # coat hooks under a corridor: a rail, 5 coats
			var strip := Rect2(at + Vector2(4, 3), Vector2(T * 3 - 8, 30))
			v.pen.draw_rect(strip, FloorView.PAPER)
			v._ink_line(strip.position + Vector2(0, 3), Vector2(strip.end.x, strip.position.y + 3), INK, 2.5)
			for k in 5:
				var p := strip.position + Vector2(14 + k * 27, 3)
				v.pen.draw_circle(p, 2.5, INK)
				if v._rand(seed_rect, k) < 0.8:
					var coat := Rect2(p + Vector2(-8, 3), Vector2(16, 21))
					v.pen.draw_rect(coat, crayon(v, seed_rect, k + 11))
					v.pen.draw_rect(coat, INK, false, 1.2)
		"mobile":                                             # the nap room's ceiling mobile, seen from below
			var c := FloorView.tile_center(tile)
			v._ink_circle(c, 34.0, INK_SOFT, 1.2)
			for k in 5:
				var p := c + Vector2.from_angle(TAU * k / 5.0 - 0.4) * 34.0
				v.pen.draw_line(c, p, INK_SOFT, 1.0)
				if k % 2 == 0:
					v.pen.draw_circle(p, 7.0, CRAYONS[(k + 1) % CRAYONS.size()])
				else:
					v.pen.draw_colored_polygon(_star(p, 9.0), CRAYONS[1])
			v.pen.draw_circle(c, 3.0, INK)

static func _star(c: Vector2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 10:
		pts.append(c + Vector2.from_angle(TAU * k / 10.0 - PI * 0.5) * (rad if k % 2 == 0 else rad * 0.45))
	return pts

# ---------- props (obstacles) ----------

static func draw(v: FloorView, kind: String, r: Rect2) -> void:
	var inner := r.grow(-4)
	var c := r.get_center()
	match kind:
		"easel":
			v.pen.draw_line(c + Vector2(-11, 10), c + Vector2(-16, 22), WOOD_DARK, 3.0)
			v.pen.draw_line(c + Vector2(11, 10), c + Vector2(16, 22), WOOD_DARK, 3.0)
			var board := Rect2(c - Vector2(15, 20), Vector2(30, 32))
			v._prop_shadow(board)
			v.pen.draw_rect(board, WHITE)
			v._ink_rect(board, INK, 2.0)
			for k in 3:
				v.pen.draw_circle(board.position + Vector2(8 + k * 7, 9 + v._rand(r, k) * 14), 4.5, crayon(v, r, k + 2))
		"kid_table":
			v._prop_shadow(inner)
			v.pen.draw_rect(inner, crayon(v, r, 0))
			v._ink_rect(inner, INK, 2.2)
			var n := maxi(1, int(inner.size.x / 44.0))
			for k in n:                                          # little stools on both long sides
				var x := inner.position.x + (k + 0.5) * inner.size.x / n
				for y in [inner.position.y - 5.0, inner.end.y + 5.0]:
					v.pen.draw_circle(Vector2(x, y), 7.0, WOOD)
					v._ink_circle(Vector2(x, y), 7.0, INK, 1.4)
			v.pen.draw_set_transform(c, (v._rand(r, 3) - 0.5) * 0.7)
			v.pen.draw_rect(Rect2(-10, -7, 20, 14), WHITE)
			v.pen.draw_rect(Rect2(-10, -7, 20, 14), INK_SOFT, false, 1.0)
			v.pen.draw_line(Vector2(-6, 2), Vector2(5, -3), crayon(v, r, 4), 2.5)
			v.pen.draw_set_transform(Vector2.ZERO)
		"paint":
			for k in 3:
				var p := c + Vector2.from_angle(TAU * k / 3.0 + 0.5) * 9.0
				v.pen.draw_circle(p, 7.5, crayon(v, r, k))
				v._ink_circle(p, 7.5, INK, 1.5)
			v.pen.draw_line(c + Vector2(-2, 4), c + Vector2(14, -14), WOOD_DARK, 2.5)       # brush
		"loo":
			var tank := Rect2(c + Vector2(-13, -20), Vector2(26, 11))
			v.pen.draw_rect(tank, WHITE)
			v._ink_rect(tank, INK, 1.8)
			v.pen.draw_circle(c + Vector2(0, 5), 13.0, WHITE)
			v._ink_circle(c + Vector2(0, 5), 13.0, INK, 2.0)
			v._ink_circle(c + Vector2(0, 6), 7.0, INK_SOFT, 1.2)
		"sink":
			v.pen.draw_rect(inner, WHITE)
			v._ink_rect(inner, INK, 2.2)
			var basins := maxi(1, int(inner.size.x / T))
			for k in basins:
				var bc := Vector2(inner.position.x + (k + 0.5) * inner.size.x / basins, c.y + 3)
				v.pen.draw_circle(bc, 11.0, WATER)
				v._ink_circle(bc, 11.0, INK, 1.5)
				v.pen.draw_line(bc + Vector2(0, -17), bc + Vector2(0, -8), INK, 3.0)       # tap
		"hatch":
			v.pen.draw_rect(Rect2(inner.position, Vector2(inner.size.x, 14)), Color(0.86, 0.93, 0.98))   # the kitchen behind
			v.pen.draw_rect(Rect2(inner.position.x, inner.position.y + 14, inner.size.x, inner.size.y - 14), WOOD)
			v._ink_rect(inner, INK, 2.5)
			v._ink_line(inner.position + Vector2(0, 14), Vector2(inner.end.x, inner.position.y + 14), INK, 1.5)
			var tx := inner.position.x + 20.0
			while tx < inner.end.x - 30.0:
				_tray(v, Vector2(tx + 12, inner.end.y - 12), r, int(tx))
				tx += 62.0
		"long_table":
			var top := inner.grow_individual(0, -11, 0, -11)
			for by in [inner.position.y, inner.end.y - 8.0]:    # a bench on each side
				var bench := Rect2(inner.position.x + 6, by, inner.size.x - 12, 8)
				v.pen.draw_rect(bench, WOOD_DARK)
				v._ink_rect(bench, INK, 1.5)
			v._prop_shadow(top)
			v.pen.draw_rect(top, WOOD)
			v._ink_rect(top, INK, 2.2)
			var places := maxi(1, int(top.size.x / 66.0))
			for k in places:
				if v._rand(r, k) < 0.75:
					_tray(v, Vector2(top.position.x + (k + 0.5) * top.size.x / places, top.get_center().y), r, k)
		"cart":
			v._prop_shadow(inner)
			v.pen.draw_rect(inner, METAL)
			v._ink_rect(inner, INK, 2.0)
			var cy := inner.position.y + 10.0
			while cy < inner.end.y - 4.0:
				v._ink_line(Vector2(inner.position.x + 4, cy), Vector2(inner.end.x - 4, cy), INK_SOFT, 1.5)
				cy += 9.0
		"cubby":
			v.pen.draw_rect(inner, WOOD)
			v._ink_rect(inner, INK, 2.2)
			var boxes := maxi(1, int(inner.size.x / 24.0))
			for k in boxes:
				var bx := inner.position.x + k * inner.size.x / boxes
				v._ink_line(Vector2(bx, inner.position.y), Vector2(bx, inner.end.y), INK, 1.5)
				if v._rand(r, k) < 0.7:                           # a backpack in the box
					var bag := Vector2(bx + inner.size.x / boxes * 0.5, c.y + 4)
					v.pen.draw_circle(bag, 8.0, crayon(v, r, k + 3))
					v._ink_circle(bag, 8.0, INK, 1.2)
		"cot":
			v._prop_shadow(inner)
			v.pen.draw_rect(inner, WHITE)
			var blanket := Rect2(inner.position.x, inner.position.y + inner.size.y * 0.38, inner.size.x, inner.size.y * 0.62)
			v.pen.draw_rect(blanket, crayon(v, r, 0))
			v._ink_rect(inner, INK, 2.0)
			v._ink_line(blanket.position, Vector2(blanket.end.x, blanket.position.y), INK, 1.5)
			var pillow := Rect2(inner.position + Vector2(6, 5), Vector2(inner.size.x - 12, 14))
			v._ink_rect(pillow, INK_SOFT, 1.5)
		"toy_shelf":
			v._prop_shadow(inner)
			v.pen.draw_rect(inner, WOOD_DARK)
			v._ink_rect(inner, INK, 2.5)
			var sx := inner.position.x + 12.0
			var i := 0
			while sx < inner.end.x - 8.0:
				var col := crayon(v, r, i)
				if i % 2 == 0:
					v.pen.draw_rect(Rect2(sx - 7, c.y - 7, 14, 14), col)
					v.pen.draw_rect(Rect2(sx - 7, c.y - 7, 14, 14), INK, false, 1.2)
				else:
					v.pen.draw_circle(Vector2(sx, c.y), 7.5, col)
					v._ink_circle(Vector2(sx, c.y), 7.5, INK, 1.2)
				sx += 20.0
				i += 1
		"ball_pit":
			v._prop_shadow(inner)
			v.pen.draw_rect(inner, Color(0.45, 0.6, 0.9, 0.3))
			for k in int(inner.get_area() / 420.0):
				var p := inner.position + Vector2(8 + v._rand(r, k) * (inner.size.x - 16), 8 + v._rand(r, k + 50) * (inner.size.y - 16))
				v.pen.draw_circle(p, 8.0, Color(crayon(v, r, k + 100), 0.9))
				v.pen.draw_arc(p, 8.0, 0, TAU, 10, INK_SOFT, 1.0, true)
			v.pen.draw_rect(inner, Color(0.27, 0.47, 0.8, 0.8), false, 7.0)                # padded rim
			v._ink_rect(inner.grow(3), INK, 2.2)
		"trike":
			v.pen.draw_circle(c + Vector2(14, 0), 6.0, INK)                                 # front wheel
			v.pen.draw_line(c + Vector2(12, -12), c + Vector2(12, 12), INK, 2.5)             # handlebar
			v.pen.draw_line(c + Vector2(12, 0), c + Vector2(-8, 0), CRAYONS[0], 5.0)         # frame
			v.pen.draw_rect(Rect2(c + Vector2(-10, -7), Vector2(13, 14)), CRAYONS[0])        # seat
			v.pen.draw_rect(Rect2(c + Vector2(-10, -7), Vector2(13, 14)), INK, false, 1.5)
			for side in [-1.0, 1.0]:
				v.pen.draw_rect(Rect2(c + Vector2(-17, side * 13 - 3), Vector2(11, 6)), INK)    # back wheels
		"cone":
			v.pen.draw_rect(Rect2(c - Vector2(13, 13), Vector2(26, 26)), CRAYONS[5])
			v.pen.draw_rect(Rect2(c - Vector2(13, 13), Vector2(26, 26)), INK, false, 1.5)
			v.pen.draw_circle(c, 10.0, WHITE)
			v.pen.draw_circle(c, 6.5, CRAYONS[5])
			v._ink_circle(c, 10.0, INK, 1.5)
		"slide":
			# ladder on the left, platform, then the chute running right; the fighter rides it left to right
			var h := inner.size.y
			var ladder := Rect2(inner.position.x, c.y - h * 0.3, T, h * 0.6)
			for side in [0.0, ladder.size.y]:
				v._ink_line(ladder.position + Vector2(0, side), ladder.position + Vector2(ladder.size.x, side), INK, 3.0)
			for k in 4:
				var lx := ladder.position.x + 8 + k * 11.0
				v._ink_line(Vector2(lx, ladder.position.y), Vector2(lx, ladder.end.y), INK, 2.0)
			var deck := Rect2(ladder.end.x, inner.position.y + 2, T * 1.1, h - 4)
			v._prop_shadow(deck)
			v.pen.draw_rect(deck, CRAYONS[0])
			v._ink_rect(deck, INK, 2.5)
			var chute := Rect2(deck.end.x, c.y - h * 0.32, inner.end.x - deck.end.x - 6, h * 0.64)
			v._prop_shadow(chute)
			v.pen.draw_rect(chute, Color(0.96, 0.8, 0.25, 0.8))
			for sy in [chute.position.y + 9.0, chute.end.y - 9.0]:    # raised sides
				v._ink_line(Vector2(chute.position.x, sy), Vector2(chute.end.x, sy), INK_SOFT, 1.5)
			v.pen.draw_line(Vector2(chute.position.x + 10, c.y), Vector2(chute.end.x - 12, c.y), WHITE, 6.0)   # shine
			v._ink_rect(chute, INK, 2.5)
		"swing":
			var bar_y := inner.position.y + 8.0
			for ex in [inner.position.x + 4.0, inner.end.x - 4.0]:   # A-frame legs
				v._ink_line(Vector2(ex, bar_y), Vector2(ex - 8, inner.end.y), INK, 2.5)
				v._ink_line(Vector2(ex, bar_y), Vector2(ex + 8, inner.end.y), INK, 2.5)
			v.pen.draw_line(Vector2(inner.position.x, bar_y), Vector2(inner.end.x, bar_y), CRAYONS[3], 6.0)
			v._ink_line(Vector2(inner.position.x, bar_y), Vector2(inner.end.x, bar_y), INK, 2.0)
			for k in 2:
				var sx := inner.position.x + inner.size.x * (0.3 + 0.4 * k)
				var seat := Rect2(sx - 15, bar_y + 36 + k * 8, 30, 10)
				v.pen.draw_line(Vector2(sx - 12, bar_y), seat.position + Vector2(3, 0), INK_SOFT, 1.5)
				v.pen.draw_line(Vector2(sx + 12, bar_y), seat.position + Vector2(27, 0), INK_SOFT, 1.5)
				v.pen.draw_rect(seat, CRAYONS[k])
				v.pen.draw_rect(seat, INK, false, 1.5)
		"seesaw":
			var plank := Rect2(inner.position.x, c.y - 8, inner.size.x, 16)
			v._prop_shadow(plank)
			v.pen.draw_rect(plank, CRAYONS[2])
			v._ink_rect(plank, INK, 2.2)
			v.pen.draw_circle(c, 9.0, CRAYONS[0])
			v._ink_circle(c, 9.0, INK, 2.0)
			for ex in [plank.position.x + 22.0, plank.end.x - 22.0]:
				v.pen.draw_line(Vector2(ex, c.y - 12), Vector2(ex, c.y + 12), INK, 3.0)     # handles
		"tree":
			var rad := r.size.x * 0.46
			v.pen.draw_circle(c + Vector2(6, 8), rad, FloorView.SHADOW)
			v.pen.draw_circle(c, rad, Color(0.3, 0.6, 0.3, 0.55))
			for k in 6:
				var p := c + Vector2.from_angle(TAU * k / 6.0 + v._rand(r, k)) * rad * 0.55
				v.pen.draw_circle(p, rad * 0.42, Color(0.36, 0.68, 0.34, 0.45))
				v.pen.draw_arc(p, rad * 0.42, PI * 1.1, PI * 1.9, 8, HEDGE_INK, 1.5, true)
			v._ink_circle(c, rad, HEDGE_INK, 2.5)
			v.pen.draw_circle(c, rad * 0.14, WOOD_DARK)
		"mould":
			v.pen.draw_circle(c + Vector2(-7, 4), 10.0, CRAYONS[3])                          # bucket
			v._ink_circle(c + Vector2(-7, 4), 10.0, INK, 1.5)
			v.pen.draw_colored_polygon(_star(c + Vector2(10, -8), 10.0), CRAYONS[int(v._rand(r, 0) * 3)])
			v.pen.draw_line(c + Vector2(4, 14), c + Vector2(18, 6), CRAYONS[0], 4.0)         # spade
		"lettuce":
			v.pen.draw_rect(inner, SOIL)
			v._ink_rect(inner, INK, 1.8)
			var lx := inner.position.x + 20.0
			var li := 0
			while lx < inner.end.x - 10.0:
				var p := Vector2(lx, c.y + (v._rand(r, li) - 0.5) * 6.0)
				v.pen.draw_circle(p, 13.0, Color(0.42, 0.72, 0.34, 0.85))
				v._ink_circle(p, 13.0, HEDGE_INK, 1.5)
				v.pen.draw_arc(p, 6.0, 0.5, 4.5, 8, HEDGE_INK, 1.2, true)
				lx += 34.0
				li += 1
		"can":
			v.pen.draw_circle(c, 13.0, CRAYONS[2])
			v._ink_circle(c, 13.0, INK, 2.0)
			v.pen.draw_line(c + Vector2(10, -6), c + Vector2(24, -18), INK, 3.0)             # spout
			v.pen.draw_arc(c + Vector2(-12, 0), 9.0, PI * 0.5, PI * 1.5, 8, INK, 2.5, true)  # handle
		"scarecrow":
			v.pen.draw_line(c + Vector2(-22, 0), c + Vector2(22, 0), WOOD_DARK, 5.0)         # broom-stick arms
			v._ink_line(c + Vector2(-22, 0), c + Vector2(22, 0), INK, 1.5)
			for k in 4:
				v.pen.draw_line(c + Vector2(22, 0), c + Vector2(30, -9 + k * 6), CRAYONS[1], 2.0)   # bristles
			v.pen.draw_circle(c, 13.0, Color(0.92, 0.8, 0.4, 0.95))                           # straw hat
			v._ink_circle(c, 13.0, INK, 2.0)
			v._ink_circle(c, 6.0, INK_SOFT, 1.5)
		"fountain":
			var rad := r.size.x * 0.46
			v.pen.draw_circle(c + Vector2(5, 6), rad, FloorView.SHADOW)
			v.pen.draw_circle(c, rad, STONE)
			v.pen.draw_circle(c, rad * 0.78, WATER)
			v._ink_circle(c, rad, INK, 2.5)
			v._ink_circle(c, rad * 0.78, INK, 1.5)
			v._ink_circle(c, rad * 0.4, WHITE, 1.5)
			v.pen.draw_circle(c, 5.0, INK)

static func _tray(v: FloorView, c: Vector2, r: Rect2, i: int) -> void:
	var tray := Rect2(c - Vector2(15, 9), Vector2(30, 18))
	v.pen.draw_rect(tray, Color(0.75, 0.78, 0.84, 0.9))
	v.pen.draw_rect(tray, INK, false, 1.2)
	v.pen.draw_circle(c + Vector2(-5, 0), 6.0, WHITE)
	v.pen.draw_circle(c + Vector2(-5, 0), 3.0, crayon(v, r, i + 20))
	v.pen.draw_rect(Rect2(c + Vector2(5, -5), Vector2(7, 9)), crayon(v, r, i + 30))        # juice carton
