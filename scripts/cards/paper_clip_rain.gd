extends Node2D
class_name PaperClipRain
## Pioggia graffette: a paper clip falls from the sky onto every enemy on screen and impales it
## (one hit of PLACEHOLDER_DAMAGE each). One-shot. Enemies off screen are not hit.

const PLACEHOLDER_DAMAGE := 50
const FALL_TIME := 0.35                   # s from the sky to the enemy
const FALL_HEIGHT := 420.0                # px
const STAY_TIME := 0.5                    # s the clip stays stuck before vanishing
const INK := Color(0.35, 0.37, 0.42)

var target: Node2D
var t := 0.0
var landed := false

## Drops one clip on each enemy visible on screen. Returns how many clips fell.
static func drop_on_screen(f: Fighter) -> int:
	var view := f.get_viewport().get_visible_rect()
	var to_world := f.get_canvas_transform().affine_inverse()
	var screen := Rect2(to_world * view.position, to_world.basis_xform(view.size)).abs()
	var n := 0
	for e in f.get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and e.has_method("take_damage") and screen.has_point(e.global_position):
			var clip := PaperClipRain.new()
			clip.target = e
			clip.global_position = e.global_position
			f.get_parent().add_child(clip)
			n += 1
	return n

func _ready() -> void:
	z_index = 6

func _physics_process(delta: float) -> void:
	t += delta
	if not landed and is_instance_valid(target):
		global_position = target.global_position
	if not landed and t >= FALL_TIME:
		landed = true
		if is_instance_valid(target):
			if "card_kill" in target:
				target.card_kill = true          # a card's own effect: not the fighter's kill (DESIGN "Killer")
			target.take_damage(PLACEHOLDER_DAMAGE)
			if is_instance_valid(target) and "card_kill" in target:
				target.card_kill = false
	if t >= FALL_TIME + STAY_TIME:
		queue_free()
	queue_redraw()

func _draw() -> void:
	# A paper clip: two nested rounded loops, falling point-first.
	var y := -FALL_HEIGHT * maxf(1.0 - t / FALL_TIME, 0.0) - 18.0
	modulate.a = 1.0 if t < FALL_TIME + STAY_TIME * 0.6 else 0.4
	var p := PackedVector2Array([Vector2(-5, y - 26), Vector2(-5, y + 10), Vector2(0, y + 16), Vector2(5, y + 10),
		Vector2(5, y - 20), Vector2(1, y - 24), Vector2(-2, y - 20), Vector2(-2, y + 4)])
	draw_polyline(p, INK, 2.5, true)
