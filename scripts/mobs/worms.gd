extends Mob
class_name Worms
## Kindergarten K08, Lombrichi: 3 holes in the ground and one worm. It pops out of a random hole, spits a dirt
## clod in an arc at where the fighter stands, dives and pops out of another hole. It can only be hit while it
## is out (whack-a-worm). When it is beaten every hole grows a flower. "CUCÙ!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 8
const PLACEHOLDER_HOLES := 3
const PLACEHOLDER_HOLE_SPREAD := 75.0      # px from the mob's spot to each hole
const PLACEHOLDER_CLOD_DAMAGE := Damage.SMALL
const PLACEHOLDER_CLOD_RADIUS := 34.0      # px around the landing spot that gets hit
const PLACEHOLDER_CLOD_RANGE := 330.0      # px the clod flies at most
## Loop times (sketch "popup" / "clod"): out from 0.2 s, spits at 0.44 s, the clod lands at 0.96 s, back under
## the ground at 1.24 s, then it waits below.
const POP_AT := 0.02
const UP_AT := 0.2
const SPIT_AT := 0.44
const LAND_AT := 0.96
const DOWN_AT := 1.24
const MOUTH := Vector2(8, -40)             # baked sketch px from the anchor

var hole_spots: Array[Vector2] = []        # floor positions of its holes
var holes: Array = []                      # the WormHole nodes
var hole_index := 0
var clods := 0
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	super()
	mob_id = "worms"
	max_health = act2_health(PLACEHOLDER_HEALTH)
	speed = 0.0
	idle_range = Vector2(0.0, 1.6)
	art_scale = 1.1
	bubble_text = "CUCÙ!"
	bubble_at = UP_AT                       # peekaboo: it says it as it pops out
	events = {"pop": POP_AT, "spit": SPIT_AT}
	windups = {0.36: PLACEHOLDER_WINDUP}       # out, before the spit

func _ready() -> void:
	super()
	_rng.seed = hash(Vector2i(position))    # the same holes and picks on both games online
	var view := _floor() as FloorView
	var turn := _rng.randf() * TAU
	for i in PLACEHOLDER_HOLES:
		var spot := position + Vector2.from_angle(turn + TAU * i / PLACEHOLDER_HOLES) * PLACEHOLDER_HOLE_SPREAD
		if view and not _free_spot(view, spot):
			spot = position + (spot - position) * 0.4
			if not _free_spot(view, spot):
				spot = position
		hole_spots.append(spot)
		var hole := WormHole.new()
		hole.position = spot
		holes.append(hole)
		_floor().add_child.call_deferred(hole)
	position = hole_spots[0]

func _free_spot(view: FloorView, spot: Vector2) -> bool:
	var t := FloorView.tile_at(spot)
	return view.walkable.has(t) and view.room_of.get(t, "") == view.room_of.get(FloorView.tile_at(position), "")

func is_out() -> bool:
	return loop_t >= UP_AT and loop_t < DOWN_AT

func can_be_hit() -> bool:
	return is_out()

func _velocity() -> Vector2:
	return Vector2.ZERO

func _on_event(e: String) -> void:
	if e == "pop":
		hole_index = (hole_index + 1 + _rng.randi() % (PLACEHOLDER_HOLES - 1)) % PLACEHOLDER_HOLES
		position = hole_spots[hole_index]
	elif e == "spit" and target and not target.dead:
		var from := art_point(MOUTH)
		var clod := DirtClod.new()
		clod.setup(target, from, global_position + (target.global_position - global_position).limit_length(PLACEHOLDER_CLOD_RANGE),
			LAND_AT - SPIT_AT, act2_damage(PLACEHOLDER_CLOD_DAMAGE), PLACEHOLDER_CLOD_RADIUS)
		_floor().add_child(clod)
		clods += 1

func _draw() -> void:
	if is_out():                            # no health bar over an empty hole
		super()

func _on_zero_health() -> void:
	for h in holes:
		if is_instance_valid(h):
			h.bloom()
	super()
