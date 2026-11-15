extends StaticBody2D
class_name FrontDoor
## The university's big double door (floor "doors" in level_data). Shut: solid; the fighter walking into it
## (or interacting next to it) gets the bubble REFUSE_LINE and is pushed back. Open: no collision, leaves swung
## aside. A door with "needs" (a room id) opens once that room is cleared (the Book Golem's auditorium).

signal opened
signal refused

const T := LevelData.TILE
const INK := Color(0.13, 0.23, 0.55)
const INK_SOFT := Color(0.13, 0.23, 0.55, 0.35)
const WOOD := Color(0.80, 0.60, 0.38, 0.55)
const WOOD_DARK := Color(0.52, 0.34, 0.19, 0.6)
const REFUSE_LINE := "Non sei pronta per uscire."   # EN "You're not ready to leave."
const PLACEHOLDER_BUBBLE_TIME := 2.0       # s
const PLACEHOLDER_PUSH_BACK := 420.0       # px/s knockback away from the door
const PLACEHOLDER_TOUCH_MARGIN := 6.0      # px beyond touching that still counts as walking into it
const PLACEHOLDER_TALK_RANGE := 110.0      # px from the door's middle for interact

var rect: Rect2i                             # door tiles
var needs := ""                              # room id that must be cleared ("" = always open)
var swing := -1.0                            # the open leaves fold up (-1) or down (+1) the page
var line := REFUSE_LINE                      # what the shut door says (door "line" in the level data)
var is_open := false
var fighter: Fighter                         # set by the Dungeon after the floor is built
var bubble: SpeechBubble
var _shape: CollisionShape2D

func setup(door: Dictionary, open_now: bool) -> void:
	rect = door.rect
	needs = door.get("needs", "")
	swing = door.get("swing", -1.0)
	line = door.get("line", REFUSE_LINE)
	is_open = open_now
	position = FloorView.px(rect).get_center()
	z_index = 2
	_shape = CollisionShape2D.new()
	var b := RectangleShape2D.new()
	b.size = FloorView.px(rect).size
	_shape.shape = b
	_shape.disabled = is_open
	add_child(_shape)
	bubble = SpeechBubble.new()
	bubble.position = Vector2(0, swing * (T * 0.5 + 8.0))
	add_child(bubble)
	queue_redraw()

func open() -> void:
	if is_open:
		return
	is_open = true
	_shape.set_deferred("disabled", true)
	bubble.time_left = 0.0
	bubble.queue_redraw()
	queue_redraw()
	opened.emit()

func _physics_process(_delta: float) -> void:
	if is_open or fighter == null or fighter.dead:
		return
	var half := FloorView.px(rect).size * 0.5 + Vector2.ONE * (Fighter.RADIUS + PLACEHOLDER_TOUCH_MARGIN)
	var to := fighter.global_position - global_position
	if absf(to.x) <= half.x and absf(to.y) <= half.y:
		refuse(true)
	elif FighterInput.pressed("fighter_interact") and to.length() <= PLACEHOLDER_TALK_RANGE:
		refuse(false)

## The door says no; `shove` pushes the fighter away from it.
func refuse(shove: bool) -> void:
	if not bubble.is_showing():
		bubble.say(line, PLACEHOLDER_BUBBLE_TIME)
	if shove and fighter:
		fighter.knockback(Vector2(0, swing) * PLACEHOLDER_PUSH_BACK)
	refused.emit()

func _draw() -> void:
	var size := FloorView.px(rect).size
	var r := Rect2(-size * 0.5, size)
	if is_open:
		# each leaf folded back along its jamb, a quarter-circle swing mark on the floor
		var leaf := size.x * 0.5
		for side in [-1.0, 1.0]:
			var hinge := Vector2(side * size.x * 0.5, swing * size.y * 0.5)
			var tip := hinge + Vector2(0, swing * leaf)
			draw_line(hinge, tip, WOOD_DARK, 9.0)
			draw_line(hinge, tip, INK, 2.0, true)
			draw_circle(hinge, 4.0, INK)
			var from: float = PI * 0.5 * swing
			var to: float = from - side * swing * PI * 0.5
			draw_arc(hinge, leaf, from, to, 14, INK_SOFT, 1.2, true)
		return
	draw_rect(r, WOOD)
	draw_rect(Rect2(r.position.x, r.end.y - 9, r.size.x, 9), WOOD_DARK)
	draw_rect(r, INK, false, 3.0)
	draw_line(Vector2(0, r.position.y), Vector2(0, r.end.y), INK, 2.5, true)   # where the two leaves meet
	for side in [-1.0, 1.0]:
		var panel := Rect2(Vector2(minf(side * 10.0, side * (size.x * 0.5 - 10.0)), r.position.y + 7), Vector2(size.x * 0.5 - 20.0, size.y - 21))
		draw_rect(panel, INK_SOFT, false, 1.5)
		draw_circle(Vector2(side * 9.0, 2.0), 3.5, INK)                          # knobs
