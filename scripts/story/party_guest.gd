extends StaticBody2D
class_name PartyGuest
## A guest at the Act II birthday party (PAPER_SLAYER_ACT2.md section 6): one Act II mob, friendly. Plays the idle
## part of its baked loop (no attacks), wears a party hat drawn game-side over the sprite (no re-bake).
## Not in group "enemies" (can't be hit), solid like the NPCs. BirthdayParty makes it talk on interact.
## No autoload names in here: the test script compiles this before the autoloads exist.

const PLACEHOLDER_RADIUS := 20.0           # px, its solid body
const HAT_COLORS := [Color(0.84, 0.27, 0.23), Color(0.2, 0.55, 0.85), Color(0.95, 0.75, 0.15), Color(0.35, 0.7, 0.35),
	Color(0.7, 0.4, 0.8)]
const INK := Color(0.13, 0.23, 0.55)
## Hat kind per mob and a nudge (px, at art scale 1) from the top-centre of its drawing. Tuned by eye.
const HATS := {
	"glue_bottle": ["cone", Vector2(0, 6)], "play_dough": ["crown", Vector2(0, 8)], "block_tower": ["cone", Vector2(0, 6)],
	"rubber_duck": ["cone", Vector2(-4, 8)], "bubble_bottle": ["crown", Vector2(0, 6)], "torn_teddy": ["cone", Vector2(0, 10)],
	"wind_up_car": ["blower", Vector2(0, 10)], "worms": ["cone", Vector2(0, 8)], "dandelion": ["crown", Vector2(0, 10)],
	"big_worm": ["cone", Vector2(0, 8)], "sand_bucket": ["crown", Vector2(0, 8)], "snail": ["cone", Vector2(0, 10)],
	"toy_chest": ["crown", Vector2(0, 10)],
}

var mob_id := ""
var line := ""                             # its friendly bubble (placeholder: its normal line)
var hat := "cone"
var hat_color := Color.RED
var bubble: SpeechBubble
var sprite: Sprite2D
var art_scale := 0.8
var idle_range := Vector2(0, 1)
var _frames: Array[Texture2D] = []
var _fps := 12.0
var _t := 0.0
var _hat_spot := Vector2.ZERO              # local, where the hat's brim sits (mirrored with the art)
var _hat_base := Vector2.ZERO
var _hat_node: Node2D

## `mob_id`: an Act II mob; `index` picks the hat colour and staggers the loops.
func setup(id: String, friendly_line: String, index: int) -> void:
	mob_id = id
	line = friendly_line
	hat = HATS.get(id, ["cone"])[0]
	hat_color = HAT_COLORS[index % HAT_COLORS.size()]
	_t = 0.37 * index
	var stats := FloorView.make_mob(id)    # read its art scale and idle loop part, then drop it (never enters the tree)
	art_scale = stats.art_scale
	idle_range = stats.idle_range
	stats.free()

func _init() -> void:
	collision_layer = 1                    # like the NPCs: the fighter bumps into it
	z_index = 1

func _ready() -> void:
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = PLACEHOLDER_RADIUS
	shape.shape = c
	add_child(shape)
	var dir := "res://assets/mobs/%s/" % mob_id
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "meta.json"))
	var anchor := Vector2(meta.anchor[0], meta.anchor[1])
	_fps = meta.fps
	for i in int(meta.frames):
		_frames.append(load(dir + "frame_%02d.png" % i))
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.offset = -anchor
	sprite.scale = Vector2.ONE * art_scale
	_hat_node = Node2D.new()                 # over the sprite
	_hat_node.draw.connect(func(): paint_hat(_hat_node, hat, _hat_spot, hat_color))
	add_child(sprite)
	add_child(_hat_node)
	var top := Vector2(0, -anchor.y)       # top-centre of the drawing; the real ink top when the image can be read
	var img := _frames[0].get_image() if not _frames.is_empty() else null
	if img:
		var used := img.get_used_rect()
		top = Vector2(used.get_center().x, used.position.y) - anchor
	_hat_base = (top + HATS.get(mob_id, ["cone", Vector2.ZERO])[1]) * art_scale
	bubble = SpeechBubble.new()
	_hat_spot = _hat_base
	bubble.position = Vector2(0, _hat_base.y - 40)
	add_child(bubble)
	_show_frame()

## Looks towards `p` (the sketches face right).
func face(p: Vector2) -> void:
	var left := p.x < global_position.x
	sprite.scale.x = -art_scale if left else art_scale
	_hat_spot = Vector2(-_hat_base.x if left else _hat_base.x, _hat_base.y)
	_hat_node.queue_redraw()

func _physics_process(delta: float) -> void:
	_t += delta
	_show_frame()

func _show_frame() -> void:
	if _frames.is_empty() or sprite == null:
		return
	var span := maxf(idle_range.y - idle_range.x, 0.1)
	var at := idle_range.x + fmod(_t, span)
	sprite.texture = _frames[clampi(int(at * _fps), 0, _frames.size() - 1)]

func talk() -> void:
	bubble.say(line)

func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.25))      # ground shadow
	draw_circle(Vector2.ZERO, PLACEHOLDER_RADIUS + 4.0, Color(0.35, 0.32, 0.27, 0.22))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## A party hat with its brim centred on `at`: "cone" (striped cone + pompom), "crown" (paper crown) or "blower"
## (a party blower sticking out sideways).
static func paint_hat(ci: CanvasItem, kind: String, at: Vector2, color: Color) -> void:
	match kind:
		"crown":
			var pts := PackedVector2Array([at + Vector2(-16, 0), at + Vector2(-16, -16), at + Vector2(-8, -8),
				at + Vector2(0, -20), at + Vector2(8, -8), at + Vector2(16, -16), at + Vector2(16, 0)])
			ci.draw_colored_polygon(pts, Color(0.98, 0.82, 0.25))
			pts.append(pts[0])
			ci.draw_polyline(pts, INK, 2.0, true)
			ci.draw_circle(at + Vector2(0, -7), 3.0, color)
		"blower":
			ci.draw_line(at + Vector2(0, 4), at + Vector2(26, 0), color, 6.0)
			ci.draw_arc(at + Vector2(30, -6), 7.0, PI * 0.5, PI * 2.0, 12, color, 5.0)
			ci.draw_line(at + Vector2(0, 4), at + Vector2(26, 0), INK, 1.4)
			_cone(ci, at, Color(0.98, 0.82, 0.25))
		_:
			_cone(ci, at, color)

static func _cone(ci: CanvasItem, at: Vector2, color: Color) -> void:
	var tri := PackedVector2Array([at + Vector2(-13, 0), at + Vector2(0, -32), at + Vector2(13, 0)])
	ci.draw_colored_polygon(tri, color)
	ci.draw_line(at + Vector2(-8, -12), at + Vector2(6, -14), Color(1, 1, 1, 0.8), 2.5)   # stripes
	ci.draw_line(at + Vector2(-4, -22), at + Vector2(3, -23), Color(1, 1, 1, 0.8), 2.5)
	tri.append(tri[0])
	ci.draw_polyline(tri, INK, 2.0, true)
	ci.draw_circle(at + Vector2(0, -33), 4.5, Color(1, 1, 1))
	ci.draw_arc(at + Vector2(0, -33), 4.5, 0, TAU, 12, INK, 1.4)
