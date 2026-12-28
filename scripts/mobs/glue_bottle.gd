extends Mob
class_name GlueBottle
## Kindergarten K06, Colla Vinilica: tips forward and squirts an arc of glue onto where the fighter stood (a
## shadow on the floor warns first). The glue does not hurt: it leaves a GluePuddle (slow walk, no dash) that
## dries after a while. "NON TI STACCHI PIÙ!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 10
const PLACEHOLDER_SPEED := 55.0
const PLACEHOLDER_KEEP_DISTANCE := 200.0
const PLACEHOLDER_RANGE := 330.0           # px the arc reaches at most
## Loop times (sketch "tip" / "arc" / "puddle"): wobbles, tips forward from 1.04 s, squirts 1.52-1.84 s, the
## puddle is down at 1.84 s.
const AIM_AT := 1.04
const SQUIRT_AT := 1.52
const LAND_AT := 1.84
const NOZZLE := Vector2(34, -56)           # nozzle when tipped, baked sketch px from the anchor
const ARC_HEIGHT := 70.0                   # px
const GLUE := Color(0.97, 0.97, 0.93)

var puddles := 0
var _spot := Vector2.INF                   # where the glue will land (INF = not aiming)

func _init() -> void:
	super()
	mob_id = "glue_bottle"
	max_health = act2_health(PLACEHOLDER_HEALTH)
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 0.8
	idle_range = Vector2(0.0, 0.9)
	art_scale = 0.8
	bubble_text = "NON TI STACCHI PIÙ!"
	bubble_at = 1.76                        # sketch: bubble pops at 44 %
	events = {"aim": AIM_AT, "land": LAND_AT}
	windups = {1.48: PLACEHOLDER_WINDUP}       # tipped forward

func _on_event(e: String) -> void:
	if e == "aim" and target and not target.dead:
		_spot = global_position + (target.global_position - global_position).limit_length(PLACEHOLDER_RANGE)
	elif e == "land" and _spot != Vector2.INF:
		var p := GluePuddle.new()
		p.position = _spot
		_floor().add_child(p)
		puddles += 1
		_spot = Vector2.INF

func _draw() -> void:
	if active and _spot != Vector2.INF:
		var to := _spot - global_position
		# the shadow tell on the floor
		draw_set_transform(to, 0.0, Vector2(1.0, GluePuddle.FLAT))
		draw_circle(Vector2.ZERO, GluePuddle.PLACEHOLDER_RADIUS, Color(0.35, 0.32, 0.27, 0.25))
		draw_arc(Vector2.ZERO, GluePuddle.PLACEHOLDER_RADIUS, 0, TAU, 32, Color(0.35, 0.32, 0.27, 0.6), 2.0)
		draw_set_transform(Vector2.ZERO)
		if loop_t >= SQUIRT_AT:               # the glue arc, growing from the nozzle to the spot
			var from := art_point(NOZZLE) - global_position
			var done := clampf((loop_t - SQUIRT_AT) / (LAND_AT - SQUIRT_AT), 0.0, 1.0)
			var pts := PackedVector2Array()
			for k in 13:
				var u := done * k / 12.0
				pts.append(from.lerp(to, u) + Vector2(0, -ARC_HEIGHT * 4.0 * u * (1.0 - u)))
			if pts.size() >= 2:
				draw_polyline(pts, INK, 9.0)
				draw_polyline(pts, GLUE, 6.0)
	super()
