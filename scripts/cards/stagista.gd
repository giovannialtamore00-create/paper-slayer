extends Follower
class_name Stagista
## Stagista (Intern) card: a literate follower. Hugs a wobbly stack of papers and now and then says one
## of its lines. Art: sketches/20-stagista.svg baked by tools/bake_stagista.sh (idle + walk).

const LINES := ["ok", "posso andare in bagno", "non ho capito"]
const PLACEHOLDER_ART_SCALE := 0.62       # baked frames are half size; this sizes her next to the hero

var sprite: Sprite2D
var _sets := {}                           # "idle" / "walk" -> {frames, fps}
var _t := 0.0

func _init() -> void:
	lines = LINES.duplicate()
	literate = true

func _ready() -> void:
	var anchor := Vector2.ZERO
	for set_id in ["idle", "walk"]:
		var path := "res://assets/mobs/stagista/%s/" % set_id
		var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path + "meta.json"))
		var frames: Array[Texture2D] = []
		for i in int(meta.frames):
			frames.append(load(path + "frame_%02d.png" % i))
		_sets[set_id] = {"frames": frames, "fps": float(meta.fps), "anchor": Vector2(meta.anchor[0], meta.anchor[1])}
	anchor = _sets.idle.anchor
	bubble_height = anchor.y * PLACEHOLDER_ART_SCALE + 6
	super()
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.scale = Vector2.ONE * PLACEHOLDER_ART_SCALE
	add_child(sprite)
	_show(0.0)

func _physics_process(delta: float) -> void:
	super(delta)
	_show(delta)

func _show(delta: float) -> void:
	_t += delta
	var s: Dictionary = _sets.walk if moving else _sets.idle
	var frames: Array[Texture2D] = s.frames
	sprite.texture = frames[int(_t * s.fps) % frames.size()]
	sprite.offset = -s.anchor

## Mirrored with a negative scale so the anchor (her feet) stays put.
func _face(left: bool) -> void:
	sprite.scale.x = absf(sprite.scale.x) * (-1.0 if left else 1.0)

## Ground shadow under her feet (the bake leaves the sketch's shadow out).
func _draw() -> void:
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.15))
	draw_circle(Vector2.ZERO, 20.0, Color(0.35, 0.32, 0.27, 0.25))
