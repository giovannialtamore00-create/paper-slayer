extends Node2D
class_name MobShot
## A mob's projectile (OBJECTION word, legal paper): flies straight, hits the fighter (damage + push),
## vanishes on a wall or after its range. Flies over furniture.

const PLACEHOLDER_RANGE := 520.0          # px
const HIT_RADIUS := 24.0                  # px from the fighter's centre

var velocity := Vector2.ZERO
var damage := 1
var push := 0.0
var spin := 0.0                           # rad/s
var target: Fighter
var travelled := 0.0
var sprite: Sprite2D
var element := ""                         # "fire" / "ice": the hit also burns the hand / freezes a card

func setup(art_id: String, vel: Vector2, dmg: int, push_speed: float, fighter: Fighter, spin_speed := 0.0, art_scale := 1.0) -> void:
	velocity = vel
	damage = dmg
	push = push_speed
	target = fighter
	spin = spin_speed
	z_index = 5
	sprite = Sprite2D.new()
	if art_id == "":                      # placeholder shot: drawn in _draw, no art file
		add_child(sprite)
		return
	sprite.texture = load("res://assets/mobs/%s/frame_00.png" % art_id)
	sprite.scale = Vector2.ONE * art_scale
	sprite.flip_h = vel.x < 0.0 and spin == 0.0
	add_child(sprite)

func _physics_process(delta: float) -> void:
	if is_inside_tree() and blocked(self, global_position, global_position + velocity * delta):
		queue_free()                      # a wall or something tall (shelf, column...) is in the way
		return
	position += velocity * delta
	travelled += velocity.length() * delta
	sprite.rotation += spin * delta
	if target and not target.dead and global_position.distance_to(target.global_position) <= HIT_RADIUS:
		if element != "":
			target.take_element_hit(damage, element)
		else:
			target.take_damage(damage)
		if push > 0.0:
			target.knockback(velocity.normalized() * push)
		queue_free()
		return
	for fo in Follower.all(get_tree()):     # a follower in the way takes the shot
		if global_position.distance_to(fo.global_position) <= HIT_RADIUS:
			fo.take_damage(damage)
			queue_free()
			return
	var view := get_parent() as FloorView
	if travelled >= PLACEHOLDER_RANGE or (view and not view.floor_tiles.has(FloorView.tile_at(position))):
		queue_free()
	if sprite.texture == null:
		queue_redraw()

## True when a wall or tall furniture stands between `from` and `to`. Low furniture (desks, benches) does not.
static func blocked(from_node: Node2D, from: Vector2, to: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(from, to, Fighter.LAYER_TALL)
	return not from_node.get_world_2d().direct_space_state.intersect_ray(q).is_empty()

## Placeholder fire / ice shot (no art yet): a pen-outlined fireball or ice shard.
func _draw() -> void:
	if sprite.texture != null:
		return
	var dir := velocity.normalized()
	if element == "fire":
		var flick := sin(travelled * 0.08) * 3.0
		draw_colored_polygon(PackedVector2Array([dir * 12, dir.rotated(PI * 0.5) * 10, -dir * (26 + flick), dir.rotated(-PI * 0.5) * 10]), Color(0.98, 0.55, 0.12))
		draw_circle(Vector2.ZERO, 9, Color(0.92, 0.25, 0.1))
		draw_circle(dir * 2, 4, Color(1, 0.88, 0.35))
	else:
		var pts := PackedVector2Array([dir * 18, dir.rotated(PI * 0.5) * 6, -dir * 14, dir.rotated(-PI * 0.5) * 6, dir * 18])
		draw_colored_polygon(pts, Color(0.72, 0.9, 1.0))
		draw_polyline(pts, Color(0.25, 0.5, 0.85), 2.0)
