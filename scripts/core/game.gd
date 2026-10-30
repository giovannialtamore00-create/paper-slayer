extends Node
## Shared game state used by both players. Autoload name: Game.
## Mana is one pool shared by the fighter and the card player.

signal mana_changed(mana: int, max_mana: int)

const MAX_MANA := 10
const DEFAULT_VOLUME := 0.3   # 30% of the engine default; sound starts muted (game rule)
const PLACEHOLDER_MANA_REGEN_SECONDS := 2.0   # +1 mana every this many seconds

var mana: int = MAX_MANA
var _regen_timer := 0.0

func _ready() -> void:
	var master := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(master, linear_to_db(DEFAULT_VOLUME))
	AudioServer.set_bus_mute(master, true)

func _physics_process(delta: float) -> void:
	if mana >= MAX_MANA:
		_regen_timer = 0.0
		return
	_regen_timer += delta
	if _regen_timer >= PLACEHOLDER_MANA_REGEN_SECONDS:
		_regen_timer -= PLACEHOLDER_MANA_REGEN_SECONDS
		add_mana(1)

func reset() -> void:
	mana = MAX_MANA
	_regen_timer = 0.0
	mana_changed.emit(mana, MAX_MANA)

func can_pay(cost: int) -> bool:
	return mana >= cost

## Spends mana only if there is enough. Returns false and spends nothing otherwise.
func spend_mana(cost: int) -> bool:
	if mana < cost:
		return false
	mana -= cost
	mana_changed.emit(mana, MAX_MANA)
	return true

## Adds mana (negative amounts remove it, e.g. the fighter losing mana), clamped to 0..MAX_MANA.
func add_mana(amount: int) -> void:
	var new_mana := clampi(mana + amount, 0, MAX_MANA)
	if new_mana == mana:
		return
	mana = new_mana
	mana_changed.emit(mana, MAX_MANA)
