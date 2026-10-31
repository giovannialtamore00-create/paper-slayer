extends StaticBody2D
class_name HeadsetChick
## NPC (Law floor, end of the corridor): a big sad chick lost in its music. Plays the sketch's idle loop
## (tools/bake_mobs.sh npc -> assets/mobs/headset_chick/). Solid (a wall to the fighter), never hit:
## not in group "enemies". Fighter close + interact (E / pad Select) -> bubble "ascolto la musica".

const PLACEHOLDER_ART_SCALE := 0.66
const PLACEHOLDER_TALK_RANGE := 96.0       # px from the fighter
const LINE := "ascolto la musica"
const PLACEHOLDER_BEAT := 1.0               # s per bob (the bake freezes the sketch's own sway and squash)
const PLACEHOLDER_BOB_HEIGHT := 6.0          # px it bobs up on every beat
const PLACEHOLDER_SQUASH := 0.04             # squashed at the bottom of a bob, stretched at the top

var fighter: Fighter                         # set by the Dungeon after the floor is built
var bubble: SpeechBubble
var sprite: Sprite2D
var _frames: Array[Texture2D] = []
var _fps := 12.0
var _t := 0.0

func _init() -> void:
	collision_layer = 1                      # same layer as walls: the fighter and mobs bump into it
	z_index = 1

func _ready() -> void:
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 24.0
	shape.shape = c
	shape.position = Vector2(0, -14)
	add_child(shape)
	var dir := "res://assets/mobs/headset_chick/"
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "meta.json"))
	var anchor := Vector2(meta.anchor[0], meta.anchor[1])
	_fps = meta.fps
	for i in int(meta.frames):
		_frames.append(load(dir + "frame_%02d.png" % i))
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.offset = -anchor
	sprite.scale = Vector2.ONE * PLACEHOLDER_ART_SCALE
	sprite.texture = _frames[0]
	add_child(sprite)
	bubble = SpeechBubble.new()
	bubble.position = Vector2(0, -anchor.y * PLACEHOLDER_ART_SCALE + 10)
	add_child(bubble)

func _physics_process(delta: float) -> void:
	_t += delta
	sprite.texture = _frames[int(_t * _fps) % _frames.size()]
	# bobs straight up and down to the music: squashed at the bottom, stretched at the top
	var up := absf(sin(_t * PI / PLACEHOLDER_BEAT))
	sprite.position.y = -PLACEHOLDER_BOB_HEIGHT * up
	var s := PLACEHOLDER_SQUASH * (2.0 * up - 1.0)
	sprite.scale = PLACEHOLDER_ART_SCALE * Vector2(1.0 - s, 1.0 + s)
	if Input.is_action_just_pressed("fighter_interact") and can_talk():
		talk()

## Ground shadow stays put while the art bobs (the bake leaves the sketch's shadow out).
func _draw() -> void:
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.15))
	draw_circle(Vector2.ZERO, 21.0, Color(0.35, 0.32, 0.27, 0.25))

func can_talk() -> bool:
	return fighter != null and not fighter.dead and global_position.distance_to(fighter.global_position) <= PLACEHOLDER_TALK_RANGE

func talk() -> void:
	bubble.say(LINE)
