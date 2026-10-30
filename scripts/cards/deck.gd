extends RefCounted
class_name Deck
## Player B's deck and hand. Played cards go to the played pile (only Appello brings them back).
## Mana is checked at the moment of activation: if there isn't enough, the card stays in hand.

signal changed

enum PlayResult { PLAYED, NOT_ENOUGH_MANA, INVALID }

const PLACEHOLDER_COPIES_PER_CARD := 2
const STARTING_HAND := 4
const DRAW_AFTER_PLAY := 1

var draw_pile: Array[String] = []
var hand: Array[String] = []
var played: Array[String] = []           # played cards, oldest first
var free_cards := 0                       # Cavillo: the next card(s) cost 0 mana
var rng := RandomNumberGenerator.new()

func setup(card_ids: Array, copies: int = PLACEHOLDER_COPIES_PER_CARD, rng_seed: int = -1) -> void:
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	draw_pile.clear()
	hand.clear()
	played.clear()
	free_cards = 0
	for id in card_ids:
		for i in copies:
			draw_pile.append(id)
	_shuffle(draw_pile)
	draw(STARTING_HAND)

## Draws up to n cards from the deck into the hand. Returns how many were drawn.
func draw(n: int) -> int:
	var drawn := 0
	for i in n:
		if draw_pile.is_empty():
			break
		hand.append(draw_pile.pop_back())
		drawn += 1
	if drawn:
		changed.emit()
	return drawn

## A new card for the deck (e.g. the fighter found one). Goes in at a random spot.
func add_card(id: String) -> void:
	draw_pile.insert(rng.randi_range(0, draw_pile.size()), id)
	changed.emit()

## Appello: one copy of a played card goes back to the hand (the most recent one).
func return_played(id: String) -> void:
	var i := played.rfind(id)
	if i >= 0:
		played.remove_at(i)
		hand.append(id)

## Plays hand[index]. ctx is passed to CardLibrary.apply (fighter, target...).
func play(index: int, ctx: Dictionary) -> PlayResult:
	if index < 0 or index >= hand.size():
		return PlayResult.INVALID
	var id := hand[index]
	if CardLibrary.needs_target(id) and not ctx.has("target"):
		return PlayResult.INVALID
	ctx["deck"] = self
	if CardLibrary.refusal(id, ctx) != "":
		return PlayResult.INVALID
	var free := free_cards > 0
	if not free and not Game.spend_mana(CardLibrary.play_cost(id, ctx)):
		return PlayResult.NOT_ENOUGH_MANA
	if free:
		free_cards -= 1
	hand.remove_at(index)
	CardLibrary.apply(id, ctx)
	played.append(id)
	draw(DRAW_AFTER_PLAY)
	changed.emit()
	return PlayResult.PLAYED

func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
