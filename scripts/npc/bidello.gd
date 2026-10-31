extends CharacterBody2D
class_name Bidello
## NPC (History floor corridor): the old janitor, sketch 16 A (tools/bake_mobs.sh npc -> assets/mobs/bidello/).
## Walks back and forth between two x points sweeping (the sweep is baked into the loop), mirrored when going left.
## Solid like a wall (the corridor is wide enough to pass him); if the fighter is in his way he waits.
## Never hit: not in group "enemies".
## Fighter close + interact (E / pad Select) -> he stops and says LINES[0]; interact again -> LINES[1]; again -> quiet.

const PLACEHOLDER_ART_SCALE := 0.66
const PLACEHOLDER_TALK_RANGE := 96.0       # px from the fighter
const PLACEHOLDER_SPEED := 30.0            # px/s, a slow sweeping walk
const PLACEHOLDER_TALK_TIME := 5.0         # s each line stays up if nobody presses (he stands still meanwhile)
const LINES := ["ho lasciato la scuola in seconda media,", "ma sono sempre stato una persona molto curiosa."]

var fighter: Fighter                         # set by the Dungeon after the floor is built
var bubble: SpeechBubble
var sprite: Sprite2D
var min_x := 0.0                             # patrol ends (global x), set by the FloorView
var max_x := 0.0
var dir := 1.0                               # 1 = walking right (as drawn), -1 = left
var line_index := -1                         # line on show, -1 = quiet
var _frames: Array[Texture2D] = []
var _fps := 12.0
var _t := 0.0

func _init() -> void:
	collision_layer = 1                      # same layer as walls: the fighter and mobs bump into him
	collision_mask = 1                       # walls and the fighter stop him
	z_index = 1

func _ready() -> void:
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 24.0
	shape.shape = c
	shape.position = Vector2(0, -14)
	add_child(shape)
	var path := "res://assets/mobs/bidello/"
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path + "meta.json"))
	var anchor := Vector2(meta.anchor[0], meta.anchor[1])
	_fps = meta.fps
	for i in int(meta.frames):
		_frames.append(load(path + "frame_%02d.png" % i))
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.offset = -anchor
	sprite.texture = _frames[0]
	add_child(sprite)
	bubble = SpeechBubble.new()
	bubble.position = Vector2(0, -anchor.y * PLACEHOLDER_ART_SCALE + 10)
	add_child(bubble)
	_face()

func _physics_process(delta: float) -> void:
	_t += delta
	sprite.texture = _frames[int(_t * _fps) % _frames.size()]
	if not bubble.is_showing():
		line_index = -1
		move_and_collide(Vector2(dir * PLACEHOLDER_SPEED * delta, 0))   # blocked by the fighter = waits
		if (dir > 0.0 and position.x >= max_x) or (dir < 0.0 and position.x <= min_x):
			position.x = clampf(position.x, min_x, max_x)
			dir = -dir
			_face()
	if Input.is_action_just_pressed("fighter_interact") and can_talk():
		talk()

## Mirrored with a negative scale so the anchor (his feet) stays put.
func _face() -> void:
	sprite.scale = Vector2(dir, 1.0) * PLACEHOLDER_ART_SCALE

## Ground shadow under his feet (the bake leaves the sketch's shadow out).
func _draw() -> void:
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.15))
	draw_circle(Vector2.ZERO, 26.0, Color(0.35, 0.32, 0.27, 0.25))

func can_talk() -> bool:
	return fighter != null and not fighter.dead and global_position.distance_to(fighter.global_position) <= PLACEHOLDER_TALK_RANGE

## Next line of the dialogue; after the last one the bubble closes and he goes back to sweeping.
func talk() -> void:
	line_index += 1
	if line_index >= LINES.size():
		line_index = -1
		bubble.time_left = 0.0
		bubble.queue_redraw()
		return
	bubble.say(LINES[line_index], PLACEHOLDER_TALK_TIME)
