extends Follower
class_name KinderFollower
## The 3 Act II followers (cards Orsetto, Dino di Pezza, Amico Immaginario). One at a time, like every follower.
## - orsetto: plush teddy; every PLACEHOLDER_HUG_EVERY s it hugs the nearest mob, which is held still.
## - dino_pezza: green rag dinosaur; every PLACEHOLDER_CHOMP_EVERY s it chomps the nearest mob.
## - amico_immaginario: a dotted-outline kid, literate (Incoraggiamento works on it); does nothing alone.
## PLACEHOLDER art: drawn here with the pen (no author sketch yet).

signal helped(mob: Node)                  # a hug or a chomp landed ("acted" is the mobs' signal: Sfx hooks it)

const LINES := {
	"orsetto": ["abbraccio?", "...", "ho sonno"],
	"dino_pezza": ["GRR", "rawr", "(squeak)"],
	"amico_immaginario": ["...", "lo vedo solo io", "giochiamo?"],
}
const PLACEHOLDER_HUG_EVERY := 8.0
const PLACEHOLDER_HUG_TIME := 2.0         # s the hugged mob is held still
const PLACEHOLDER_CHOMP_EVERY := 6.0
const PLACEHOLDER_CHOMP_DAMAGE := 1
const PLACEHOLDER_REACH := 260.0          # px: how far from itself it looks for a mob
const INK := Color(0.17, 0.29, 0.54)
const BROWN := Color(0.72, 0.5, 0.3)
const GREEN := Color(0.45, 0.72, 0.38)

var kind := "orsetto"
var act_left := 0.0
var hold_left := 0.0                      # s left of the hug (orsetto) or the bite (dino)
var held: Node2D                          # the mob being hugged
var _left := false
var _t := 0.0

func _init(k := "orsetto") -> void:
	kind = k
	lines = LINES[k].duplicate()
	literate = k == "amico_immaginario"
	act_left = every()
	bubble_height = 52.0

## Seconds between its actions (0 = it has none).
func every() -> float:
	return {"orsetto": PLACEHOLDER_HUG_EVERY, "dino_pezza": PLACEHOLDER_CHOMP_EVERY}.get(kind, 0.0)

func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if hold_left > 0.0:
		hold_left -= delta
		if held != null and is_instance_valid(held) and not held.is_queued_for_deletion():
			global_position = held.global_position + Vector2(-12.0 if _left else 12.0, 2.0)
			return                           # hugging: it stays on the mob
		held = null
	super(delta)
	if every() <= 0.0:
		return
	act_left -= delta
	if act_left <= 0.0:
		var m := nearest_mob()
		if m:
			act(m)

## The closest enemy it can reach (awake and hittable), or null.
func nearest_mob() -> Node2D:
	var best: Node2D = null
	var best_d := PLACEHOLDER_REACH
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Node2D and e.has_method("take_damage")) or e.is_queued_for_deletion():
			continue
		if e is Mob and (not e.active or not e.can_be_hit()):
			continue
		if kind == "orsetto" and not e.has_method("freeze"):
			continue
		var d: float = e.global_position.distance_to(global_position)
		if d <= best_d:
			best_d = d
			best = e
	return best

## Hugs (orsetto) or chomps (dino) this mob now.
func act(m: Node2D) -> void:
	act_left = every()
	_face(m.global_position.x < global_position.x)
	if kind == "orsetto":
		m.freeze(PLACEHOLDER_HUG_TIME)
		held = m
		hold_left = PLACEHOLDER_HUG_TIME
	else:
		global_position = m.global_position + Vector2(-12.0 if _left else 12.0, 2.0)
		hold_left = 0.25
		m.take_damage(PLACEHOLDER_CHOMP_DAMAGE)
	helped.emit(m)

func _face(left: bool) -> void:
	_left = left

func _draw() -> void:
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, 13.0, Color(0.35, 0.32, 0.27, 0.25))
	var bob := -absf(sin(_t * 9.0)) * 3.0 if moving else 0.0
	draw_set_transform(Vector2(0, bob), 0.0, Vector2(-1.0 if _left else 1.0, 1.0))
	match kind:
		"orsetto":
			_draw_teddy()
		"dino_pezza":
			_draw_dino()
		_:
			_draw_friend()
	draw_set_transform(Vector2.ZERO)

func _blob(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c, r, col)
	draw_arc(c, r, 0, TAU, 16, INK, 2.0, true)

## Plush teddy: round belly and head, ears, stubby arms (out when it hugs), a stitched seam.
func _draw_teddy() -> void:
	var hug := hold_left > 0.0
	for x in [-8.0, 8.0]:
		_blob(Vector2(x, -3), 5.0, BROWN)                                     # feet
	_blob(Vector2(-12, -18 if not hug else -22), 4.5, BROWN)                  # arms
	_blob(Vector2(12 if not hug else 16, -18 if not hug else -20), 4.5, BROWN)
	_blob(Vector2(0, -15), 11.0, BROWN)                                       # belly
	for x in [-8.0, 8.0]:
		_blob(Vector2(x, -40), 4.5, BROWN)                                    # ears
	_blob(Vector2(0, -32), 10.0, BROWN)                                       # head
	draw_circle(Vector2(3, -30), 4.0, Color(0.93, 0.82, 0.66))                # muzzle
	draw_circle(Vector2(4, -31), 1.4, INK)                                    # nose
	for k in 3:
		draw_line(Vector2(-2, -20 + k * 5), Vector2(2, -20 + k * 5), INK, 1.2)   # seam

## Rag dinosaur: green body, tail, a row of felt spikes, a snout that opens when it bites.
func _draw_dino() -> void:
	var bite := hold_left > 0.0
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -8), Vector2(-26, -4), Vector2(-8, -18)]), GREEN)   # tail
	draw_polyline(PackedVector2Array([Vector2(-8, -8), Vector2(-26, -4), Vector2(-8, -18)]), INK, 2.0)
	for x in [-6.0, 6.0]:
		_blob(Vector2(x, -3), 4.5, GREEN)                                     # feet
	_blob(Vector2(0, -15), 11.0, GREEN)                                       # body
	for k in 3:
		var p := Vector2(-9 + k * 6, -26 - k * 4)
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(3, -8), p + Vector2(7, -1)]), Color(0.95, 0.62, 0.2))
	_blob(Vector2(7, -31), 8.0, GREEN)                                        # head
	var jaw := 5.0 if bite else 1.0
	draw_colored_polygon(PackedVector2Array([Vector2(10, -34), Vector2(24, -32 - jaw), Vector2(12, -29)]), GREEN)   # snout, top
	draw_colored_polygon(PackedVector2Array([Vector2(10, -29), Vector2(23, -28 + jaw), Vector2(10, -25)]), GREEN)   # snout, bottom
	draw_polyline(PackedVector2Array([Vector2(12, -36), Vector2(24, -32 - jaw), Vector2(13, -30), Vector2(23, -28 + jaw), Vector2(10, -24)]), INK, 2.0)
	for k in 2:
		draw_line(Vector2(-4 + k * 6, -18), Vector2(0 + k * 6, -12), INK, 1.2)   # patches' stitches

## Imaginary friend: a kid drawn only as a dotted outline (nobody else sees it).
func _draw_friend() -> void:
	var c := Color(INK, 0.75)
	var n := 14
	for k in n:                                                               # dotted head
		if k % 2 == 0:
			draw_arc(Vector2(0, -38), 9.0, TAU * k / n, TAU * (k + 1) / n, 4, c, 2.0)
	for seg in [[Vector2(0, -29), Vector2(0, -12)], [Vector2(0, -24), Vector2(-10, -16)], [Vector2(0, -24), Vector2(10, -16)],
			[Vector2(0, -12), Vector2(-7, 0)], [Vector2(0, -12), Vector2(7, 0)]]:
		draw_dashed_line(seg[0], seg[1], c, 2.0, 4.0)
