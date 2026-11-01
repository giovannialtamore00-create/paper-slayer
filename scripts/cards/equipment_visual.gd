extends Node2D
class_name EquipmentVisual
## Equipment given by cards, drawn on the fighter (art: sketch 22, tools/bake_sprites.sh):
## Gummy Sword held at her side pointing where she faces, Fast Boots at her feet.

const PLACEHOLDER_SWORD_LENGTH := 40.0   # px on the map
const PLACEHOLDER_BOOTS_WIDTH := 30.0

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var f := get_parent() as Fighter
	if f == null:
		return
	if f.equipment.get("boots") == "fast_boots":
		_draw_set("boots", Vector2(0, 2), 0.0, PLACEHOLDER_BOOTS_WIDTH, true, f.facing.x < 0.0)   # origin = her feet
	if f.equipment.get("weapon") == "gummy_sword":
		var side := Vector2(-12.0 if f.facing.x < 0.0 else 12.0, -20.0)                        # her hand
		# the art points up; turn it to point where she faces
		_draw_set("sword", side, f.facing.angle() + PI * 0.5, PLACEHOLDER_SWORD_LENGTH, false, false)

## Draws a baked still with its anchor at `at`. `size` = target width (or height when by_width is false).
func _draw_set(set_name: String, at: Vector2, angle: float, size: float, by_width: bool, mirror: bool) -> void:
	var art := BakedSprite.load_set(set_name)
	var tex: Texture2D = art.frames[0]
	var s := size / float(tex.get_width() if by_width else tex.get_height())
	draw_set_transform(at, angle, Vector2(-s if mirror else s, s))
	draw_texture(tex, -art.anchor)
	draw_set_transform(Vector2.ZERO)
