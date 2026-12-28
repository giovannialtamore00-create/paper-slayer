extends CanvasLayer
class_name HurtEdge
## Fighter hurt cue: red pencil strokes scribbled in from the screen edges, fading out. Under the cards (layer 2),
## over the world. Bigger hits (share of her health) = longer, darker strokes. Shown by Feel.

const PLACEHOLDER_TIME := 0.55           # s until the strokes are gone
const PLACEHOLDER_DEPTH := 95.0          # px the strokes reach in on a big hit
const PLACEHOLDER_ALPHA := 0.8           # darkness of the strokes on a big hit
const PLACEHOLDER_WEAK := 0.55           # strength of the smallest hit (1 = big hit)
const PLACEHOLDER_BIG_HIT := 0.25        # share of max health that counts as a big hit
const STEP := 13.0                       # px between strokes
const RED := Color(0.85, 0.16, 0.14)

var left := 0.0                          # s left
var strength := 0.0                      # 0..1, how hard the hit was
var _canvas := Control.new()
var _rng := RandomNumberGenerator.new()  # own dice: the game's randf() must stay the same online
var _seed := 0

func _init() -> void:
	layer = 1
	visible = false
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_strokes)
	add_child(_canvas)

## `share` = health lost / max health.
func show_hit(share: float) -> void:
	var s := lerpf(PLACEHOLDER_WEAK, 1.0, clampf(share / PLACEHOLDER_BIG_HIT, 0.0, 1.0))
	strength = maxf(s, strength if left > 0.0 else 0.0)
	left = PLACEHOLDER_TIME
	_seed += 1                           # every hit is scribbled differently
	visible = true
	_canvas.queue_redraw()

func tick(real: float) -> void:
	if left <= 0.0:
		return
	left = maxf(left - real, 0.0)
	_canvas.modulate.a = left / PLACEHOLDER_TIME
	visible = left > 0.0

func _draw_strokes() -> void:
	_rng.seed = _seed
	var size := _canvas.size
	var color := Color(RED, PLACEHOLDER_ALPHA * strength)
	# Each side: start corner, direction along the side, direction into the screen, length.
	for side in [[Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, size.x], [Vector2(0, size.y), Vector2.RIGHT, Vector2.UP, size.x],
			[Vector2.ZERO, Vector2.DOWN, Vector2.RIGHT, size.y], [Vector2(size.x, 0), Vector2.DOWN, Vector2.LEFT, size.y]]:
		var at := 0.0
		while at < side[3]:
			var depth := PLACEHOLDER_DEPTH * strength * _rng.randf_range(0.35, 1.0)
			var from: Vector2 = side[0] + side[1] * at - side[2] * 4.0
			var to: Vector2 = from + side[2] * depth + side[1] * depth * 0.45
			_canvas.draw_line(from, to, color, _rng.randf_range(2.0, 4.5), true)
			at += STEP * _rng.randf_range(0.6, 1.3)
