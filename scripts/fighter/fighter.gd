extends CharacterBody2D
class_name Fighter
## Player A. STUB from the base setup: movement and the stat API only.
## The fighter branch owns movement feel, attacks and art; the card branch calls the
## public API below (stats, heal, equip, abilities, teleport). Keep these names stable.

signal health_changed(health: int, max_health: int)
signal died
signal equipped(slot: String, item_id: String)
signal ability_added(ability_id: String)

const PLACEHOLDER_MAX_HEALTH := 10
const PLACEHOLDER_MOVE_SPEED := 260.0
const PLACEHOLDER_ATTACK_DAMAGE := 1
const RADIUS := 18.0

var max_health: int = PLACEHOLDER_MAX_HEALTH
var health: int = PLACEHOLDER_MAX_HEALTH
var move_speed: float = PLACEHOLDER_MOVE_SPEED
var attack_damage: int = PLACEHOLDER_ATTACK_DAMAGE
var damage_reduction: int = 0            # subtracted from every hit taken
var equipment: Dictionary = {}           # slot -> item_id, e.g. "weapon" -> "gummy_sword"
var abilities: Array[String] = []
var facing := Vector2.RIGHT
var dead := false

func _physics_process(_delta: float) -> void:
	if dead:
		velocity = Vector2.ZERO
		return
	var dir := Input.get_vector("fighter_left", "fighter_right", "fighter_up", "fighter_down")
	if dir != Vector2.ZERO:
		facing = dir.normalized()
	velocity = dir * move_speed
	move_and_slide()
	queue_redraw()

func _draw() -> void:
	# Placeholder doodle: ink circle with a facing tick.
	draw_circle(Vector2.ZERO, RADIUS, Color(1, 1, 1))
	draw_arc(Vector2.ZERO, RADIUS, 0, TAU, 32, Color(0.17, 0.29, 0.54), 3.0)
	draw_line(Vector2.ZERO, facing * (RADIUS + 8), Color(0.17, 0.29, 0.54), 3.0)

func take_damage(amount: int) -> void:
	if dead:
		return
	var final_amount := maxi(amount - damage_reduction, 0)
	health = maxi(health - final_amount, 0)
	health_changed.emit(health, max_health)
	if health == 0:
		dead = true
		died.emit()

func heal_full() -> void:
	health = max_health
	health_changed.emit(health, max_health)

func equip(slot: String, item_id: String) -> void:
	equipment[slot] = item_id
	equipped.emit(slot, item_id)

func add_ability(ability_id: String) -> void:
	if ability_id not in abilities:
		abilities.append(ability_id)
		ability_added.emit(ability_id)

func teleport_to(world_pos: Vector2) -> void:
	global_position = world_pos
	velocity = Vector2.ZERO
