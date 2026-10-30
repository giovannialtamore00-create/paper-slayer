extends Node
## Shared game state used by both players. Autoload name: Game.
## Mana is one pool shared by the fighter and the card player.

signal mana_changed(mana: int, max_mana: int)

const MAX_MANA := 10
const DEFAULT_VOLUME := 0.3   # 30% of the engine default; sound starts muted (game rule)

var mana: int = MAX_MANA

func _ready() -> void:
	var master := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(master, linear_to_db(DEFAULT_VOLUME))
	AudioServer.set_bus_mute(master, true)

func reset() -> void:
	mana = MAX_MANA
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
