extends StaticBody2D
class_name ProudMom
## NPC (outside the university, by the gate): a mother seen from behind, looking at the street.
## Plays the sketch's idle loop (sketch 19, tools/bake_mobs.sh npc -> assets/mobs/proud_mom/). Solid (a wall to the
## fighter), never hit: not in group "enemies". Fighter close + interact (E / pad Select) -> LINES[0];
## interact again -> next line; interact after the last -> `story_told` (the act break starts). Each line stays up
## PLACEHOLDER_TALK_TIME if nobody presses; left alone, the dialogue starts over.

signal story_told

const PLACEHOLDER_ART_SCALE := 0.66
const PLACEHOLDER_TALK_RANGE := 96.0       # px from the fighter
const PLACEHOLDER_TALK_TIME := 5.0         # s each bubble stays up
const LINES := [
	"Mia figlia non c'è più.",
	"A me non è mai importato dei voti.",
	"Volevo solo che fosse felice.",
]

var fighter: Fighter                         # set by the Dungeon after the floor is built
var bubble: SpeechBubble
var sprite: Sprite2D
var line_index := -1                         # line on screen (-1 = none)
var _frames: Array[Texture2D] = []
var _fps := 12.0
var _t := 0.0

func _init() -> void:
	collision_layer = 1                      # same layer as walls: the fighter and mobs bump into it
	z_index = 1

func _ready() -> void:
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 16.0
	shape.shape = c
	shape.position = Vector2(0, -10)
	add_child(shape)
	var dir := "res://assets/mobs/proud_mom/"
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
	if not bubble.is_showing():
		line_index = -1                      # left alone: the dialogue starts over next time
	if FighterInput.pressed("fighter_interact") and can_talk():
		talk()

## Ground shadow under her feet (the bake leaves the sketch's shadow out).
func _draw() -> void:
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.15))
	draw_circle(Vector2.ZERO, 18.0, Color(0.35, 0.32, 0.27, 0.25))

func can_talk() -> bool:
	return fighter != null and not fighter.dead and global_position.distance_to(fighter.global_position) <= PLACEHOLDER_TALK_RANGE

## Next line of the dialogue; after the last one the bubble closes (like the Bidello).
func talk() -> void:
	line_index += 1
	if line_index >= LINES.size():
		line_index = -1
		bubble.time_left = 0.0
		bubble.queue_redraw()
		story_told.emit()                    # main.gd starts the act break
		return
	bubble.say(LINES[line_index], PLACEHOLDER_TALK_TIME)
