extends Node
## Shared game state used by both players. Autoload name: Game.
## Mana is one pool shared by the fighter and the card player.

signal mana_changed(mana: float, max_mana: int)
signal confidence_changed(confidence: int)

const MAX_MANA := 25          # BALANCE §3
const DEFAULT_VOLUME := 0.3   # 30% of the engine default; sound starts muted (game rule)
const PLACEHOLDER_MANA_REGEN_PER_SECOND := 1.2   # B5: 20% faster than B1's 1 per second
const PLACEHOLDER_MANA_REGEN_SECONDS := 1.0 / PLACEHOLDER_MANA_REGEN_PER_SECOND   # +1 mana every this many seconds

## A decimal number since B5: attacks cost half a mana.
var mana: float = MAX_MANA
var confidence := 0
var act := 1                  # 1 = university, 2 = kindergarten; set by the level scene when it loads (main.gd)
var party_ready := false      # Act II: all 4 playground areas cleared -> the Ingresso throws the party (in progress())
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
	confidence = 0
	confidence_changed.emit(confidence)
	party_ready = false

## 0..1: how far the next +1 mana has refilled (0 when full).
func regen_progress() -> float:
	return 0.0 if mana >= MAX_MANA else _regen_timer / PLACEHOLDER_MANA_REGEN_SECONDS

func can_pay(cost: float) -> bool:
	return mana >= cost

## Spends mana only if there is enough. Returns false and spends nothing otherwise.
func spend_mana(cost: float) -> bool:
	if mana < cost:
		return false
	mana -= cost
	mana_changed.emit(mana, MAX_MANA)
	return true

## Confidence (DESIGN "Stats and resources"): no cap, can be lost or consumed; benefits not designed yet.
func add_confidence(amount: int) -> void:
	confidence = maxi(confidence + amount, 0)
	confidence_changed.emit(confidence)

## Adds mana (negative amounts remove it, e.g. the fighter losing mana), clamped to 0..MAX_MANA.
func add_mana(amount: float) -> void:
	var new_mana := clampf(mana + amount, 0.0, MAX_MANA)
	if new_mana == mana:
		return
	mana = new_mana
	mana_changed.emit(mana, MAX_MANA)
