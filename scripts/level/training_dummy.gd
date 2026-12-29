extends Node2D
class_name TrainingDummy
## Paper training dummy on a post (ground floor hall), to try the fighter's snips before the mobs exist.
## In group "enemies"; never dies, wobbles when hit and shows the total damage taken. Not solid.

signal hit   # sounds hook here

const INK := Color(0.13, 0.23, 0.55)
const WOBBLE_TIME := 0.25
const PLACEHOLDER_HEIGHT := 60.0   # px on the map

var hits := 0
var damage_taken := 0.0
var _wobble := 0.0
var _font: Font = ThemeDB.fallback_font

func _ready() -> void:
	add_to_group("enemies")

func take_damage(amount: float) -> void:
	hits += 1
	damage_taken += amount
	_wobble = WOBBLE_TIME
	hit.emit()
	if get_parent():
		HitScraps.spawn(get_parent(), global_position + Vector2(0, -24))
	queue_redraw()

func _process(delta: float) -> void:
	if _wobble > 0.0:
		_wobble = maxf(_wobble - delta, 0.0)
		queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(0, 14), sin(_wobble * 60.0) * _wobble * 1.2)
	# paper-sack dummy on a post (sketch 22), wobbling from the post's foot when hit
	var art := BakedSprite.load_set("dummy")
	var tex: Texture2D = art.frames[0]
	var s := PLACEHOLDER_HEIGHT / float(tex.get_height())
	draw_set_transform(Vector2(0, 14), sin(_wobble * 60.0) * _wobble * 1.2, Vector2(s, s))
	draw_texture(tex, -art.anchor)
	draw_set_transform(Vector2.ZERO)
	if damage_taken > 0:
		draw_string(_font, Vector2(-20, -PLACEHOLDER_HEIGHT + 4), String.num(damage_taken, 1).trim_suffix(".0"), HORIZONTAL_ALIGNMENT_CENTER, 40, 16, INK)
