extends RefCounted
class_name Deck
## Player B's deck and hand. Played cards go to the played pile (only Appello brings them back).
## Mana is checked at the moment of activation: if there isn't enough, the card stays in hand.
## Playing a card draws nothing: B buys draws with mana (buy_draw), hand max MAX_HAND.

## Fire hits set the whole hand burning (not played in time = lost); ice hits freeze one card (can't be
## played until it thaws). Each card's state sits in `hand_state`, parallel to `hand`.

signal changed
signal card_burned(id: String)
signal card_played(id: String)
signal card_found(id: String)             # an Act II card was found (toy pile, playground area)
signal card_thawed(id: String)

enum PlayResult { PLAYED, NOT_ENOUGH_MANA, INVALID, FROZEN }
enum DrawResult { DRAWN, HAND_FULL, DECK_EMPTY, NOT_ENOUGH_MANA }

const PLACEHOLDER_COPIES_PER_CARD := 2
const STARTING_HAND := 4
const PLACEHOLDER_WEAPON_OFFER_CHANCE := 0.2   # each card of a loot offer is a weapon card this often
const MAX_HAND := 5                       # no draw or return goes past this
const PLACEHOLDER_DRAW_COST := 3          # mana for B's paid draw (BALANCE §3)
const PLACEHOLDER_BURN_TIME := 5.0        # s a burning card can still be played
const PLACEHOLDER_FREEZE_TIME := 8.0      # s a frozen card stays frozen
const PLACEHOLDER_SOGGY_TIME := 6.0       # s a soggy card (Bagnata) stays wet
const PLACEHOLDER_SOGGY_COST := 1         # extra mana a soggy card costs
const SHRED_MIN := 3                      # B can shred the hand only with at least this many cards
const PLACEHOLDER_SHRED_HEAL_FRACTION := 0.2   # fighter heals this share of max health per shredded card

var draw_pile: Array[String] = []
var hand: Array[String] = []
var hand_state: Array = []                # per hand card: {"burn": s left (0 = not burning), "frozen": s left, "soggy": s left}
var burned: Array[String] = []            # cards lost to fire, gone for good
var shredded: Array[String] = []          # cards B shredded for health, gone for good
var played: Array[String] = []           # played cards, oldest first
var found: Array[String] = []             # Act II cards found so far (each is found once)
var free_cards := 0                       # Cavillo: the next card(s) cost 0 mana
var pending_rewards := 0                  # loot picks still to make (the shown offer included)
var offer: Array[String] = []             # the 2 cards of the current reward (empty = none)
var reward_pool: Array = []
var rng := RandomNumberGenerator.new()

func setup(card_ids: Array, copies: int = PLACEHOLDER_COPIES_PER_CARD, rng_seed: int = -1) -> void:
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	draw_pile.clear()
	hand.clear()
	hand_state.clear()
	played.clear()
	burned.clear()
	free_cards = 0
	for id in card_ids:
		for i in copies:
			draw_pile.append(id)
	_shuffle(draw_pile)
	draw(STARTING_HAND)

## Draws up to n cards from the deck into the hand (never past MAX_HAND). Returns how many were drawn.
func draw(n: int) -> int:
	var drawn := 0
	for i in n:
		if draw_pile.is_empty() or hand.size() >= MAX_HAND:
			break
		_sync_state()
		hand.append(draw_pile.pop_back())
		hand_state.append(_fresh_state())
		drawn += 1
	if drawn:
		changed.emit()
	return drawn

## A new card for the deck (e.g. the fighter found one). Goes in at a random spot.
func add_card(id: String) -> void:
	draw_pile.insert(rng.randi_range(0, draw_pile.size()), id)
	changed.emit()

## Every card owned right now (deck, hand, played; burned ones are gone).
func owned() -> Array:
	return Array(draw_pile) + Array(hand) + Array(played)

## Act II start: the cards in `forgotten` leave for good, except one copy of `keep` ("" = none). Every other card
## owned goes back in the deck, shuffled, and a new hand is drawn.
func forget(forgotten: Array, keep: String) -> void:
	var all := owned()
	var kept := all.filter(func(id): return id not in forgotten)
	if keep != "" and keep in all:
		kept.append(keep)
	draw_pile.assign(kept)
	hand.clear()
	hand_state.clear()
	played.clear()
	free_cards = 0
	_shuffle(draw_pile)
	draw(STARTING_HAND)
	changed.emit()

## Loot pile rewards: n more picks of "1 of 2 cards". Pool = card ids the offers come from.
func add_rewards(n: int, pool: Array) -> void:
	if n <= 0:
		return
	reward_pool = pool
	pending_rewards += n
	if offer.is_empty():
		_next_offer()
	changed.emit()

## Takes offer[k] into the deck, drops the other. After the last reward the draw pile is shuffled.
func choose_reward(k: int) -> bool:
	if k < 0 or k >= offer.size():
		return false
	add_card(offer[k])
	pending_rewards -= 1
	offer.clear()
	if pending_rewards > 0:
		_next_offer()
	else:
		_shuffle(draw_pile)
	changed.emit()
	return true

func _next_offer() -> void:
	var ids := reward_pool.filter(func(i): return Game.act < 2 or i not in CardLibrary.HAMMER_ONLY_CARDS)
	_shuffle(ids)
	# Each of the two cards is a weapon card PLACEHOLDER_WEAPON_OFFER_CHANCE of the time, when the pool has both kinds.
	var weapons := ids.filter(func(i): return i in CardLibrary.WEAPON_CARD_IDS)
	var others := ids.filter(func(i): return i not in CardLibrary.WEAPON_CARD_IDS)
	offer.clear()
	for k in mini(2, ids.size()):
		var from: Array = weapons if rng.randf() < PLACEHOLDER_WEAPON_OFFER_CHANCE else others
		if from.is_empty():
			from = others if from == weapons else weapons
		offer.append(from.pop_back())

## Appello: one copy of a played card goes back to the hand (the most recent one).
func return_played(id: String) -> void:
	var i := played.rfind(id)
	if i >= 0 and hand.size() < MAX_HAND:
		played.remove_at(i)
		_sync_state()
		hand.append(id)
		hand_state.append(_fresh_state())

## Plays hand[index]. ctx is passed to CardLibrary.apply (fighter, target...).
func play(index: int, ctx: Dictionary) -> PlayResult:
	if index < 0 or index >= hand.size():
		return PlayResult.INVALID
	var id := hand[index]
	if is_frozen(index):
		return PlayResult.FROZEN
	if CardLibrary.needs_target(id) and not ctx.has("target"):
		return PlayResult.INVALID
	ctx["deck"] = self
	if CardLibrary.refusal(id, ctx) != "":
		return PlayResult.INVALID
	var free := free_cards > 0
	if not free and not Game.spend_mana(CardLibrary.play_cost(id, ctx) + soggy_cost(index)):
		return PlayResult.NOT_ENOUGH_MANA
	if free:
		free_cards -= 1
	hand.remove_at(index)
	hand_state.remove_at(index)
	CardLibrary.apply(id, ctx)
	played.append(id)
	card_played.emit(id)
	changed.emit()
	return PlayResult.PLAYED

## B's paid draw: 10% of max mana (rounded up, at least 1) for one card.
static func draw_cost() -> int:
	return PLACEHOLDER_DRAW_COST

## Pays draw_cost() and draws one card. Nothing is paid when it is refused.
func buy_draw() -> DrawResult:
	if hand.size() >= MAX_HAND:
		return DrawResult.HAND_FULL
	if draw_pile.is_empty():
		return DrawResult.DECK_EMPTY
	if not Game.spend_mana(draw_cost()):
		return DrawResult.NOT_ENOUGH_MANA
	draw(1)
	return DrawResult.DRAWN

## Baule Mio-Mio: a random card leaves the hand (not played, not burned). Returns its id, "" if the hand is empty.
func take_random_from_hand() -> String:
	if hand.is_empty():
		return ""
	_sync_state()
	var i := rng.randi_range(0, hand.size() - 1)
	var id := hand[i]
	hand.remove_at(i)
	hand_state.remove_at(i)
	changed.emit()
	return id

## Act II: one Act II card not found yet (random) joins B's cards: the hand if there is room, else the deck.
## Returns its id, "" once all of them are found.
func find_kinder_card() -> String:
	var left := CardLibrary.kinder_ids().filter(func(id): return id not in found)
	if left.is_empty():
		return ""
	var id: String = left[rng.randi_range(0, left.size() - 1)]
	found.append(id)
	give_back(id)
	card_found.emit(id)
	return id

## Bacino sulla Bua: no card in hand is burning, frozen or soggy any more.
func clear_marks() -> void:
	hand_state.clear()
	_sync_state()
	changed.emit()

## A stolen card comes back: to the hand if there is room, else into the deck.
func give_back(id: String) -> void:
	if hand.size() < MAX_HAND:
		_sync_state()
		hand.append(id)
		hand_state.append(_fresh_state())
		changed.emit()
	else:
		add_card(id)
## B shreds the whole hand (at least SHRED_MIN cards, frozen and burning ones too): the cards are gone for good
## and the fighter heals PLACEHOLDER_SHRED_HEAL_FRACTION of max health per card. Returns the cards shredded (0 = refused).
func shred_hand(fighter) -> int:
	var n := hand.size()
	if n < SHRED_MIN:
		return 0
	shredded.append_array(hand)
	hand.clear()
	hand_state.clear()
	if fighter:
		fighter.heal(ceili(fighter.max_health * PLACEHOLDER_SHRED_HEAL_FRACTION * n))
	changed.emit()
	return n

# ---------- fire and ice ----------

## Fire hit: every card in hand starts burning. Cards already burning keep their timer.
func ignite_hand() -> void:
	_sync_state()
	for s in hand_state:
		if s.burn <= 0.0:
			s.burn = PLACEHOLDER_BURN_TIME
	changed.emit()

## Ice hit: one random card that isn't frozen yet freezes on its own timer. Returns its index, or -1.
func freeze_random_card() -> int:
	_sync_state()
	var options := []
	for i in hand.size():
		if not is_frozen(i):
			options.append(i)
	if options.is_empty():
		return -1
	var i: int = options[rng.randi_range(0, options.size() - 1)]
	hand_state[i].frozen = PLACEHOLDER_FREEZE_TIME
	changed.emit()
	return i

## Water hit (Paperella): one random card that isn't soggy yet gets soggy (Bagnata): it costs more mana until it
## dries. Returns its index, or -1.
func soak_random_card() -> int:
	_sync_state()
	var options := []
	for i in hand.size():
		if not is_soggy(i):
			options.append(i)
	if options.is_empty():
		return -1
	var i: int = options[rng.randi_range(0, options.size() - 1)]
	hand_state[i].soggy = PLACEHOLDER_SOGGY_TIME
	changed.emit()
	return i

func is_soggy(i: int) -> bool:
	return soggy_left(i) > 0.0

func soggy_left(i: int) -> float:
	_sync_state()
	return hand_state[i].get("soggy", 0.0) if i >= 0 and i < hand_state.size() else 0.0

## Extra mana hand[i] costs right now (soggy).
func soggy_cost(i: int) -> int:
	return PLACEHOLDER_SOGGY_COST if is_soggy(i) else 0

## Runs the timers: frozen cards thaw, soggy cards dry, burning cards burn away when their time is up.
func tick(delta: float) -> void:
	_sync_state()
	var any := false
	for i in range(hand.size() - 1, -1, -1):
		var s: Dictionary = hand_state[i]
		if s.get("soggy", 0.0) > 0.0:
			s.soggy = maxf(s.soggy - delta, 0.0)
			any = true
		if s.frozen > 0.0:
			s.frozen = maxf(s.frozen - delta, 0.0)
			any = true
			if s.frozen <= 0.0:
				card_thawed.emit(hand[i])
		if s.burn > 0.0:
			s.burn -= delta
			any = true
			if s.burn <= 0.0:
				var id := hand[i]
				hand.remove_at(i)
				hand_state.remove_at(i)
				burned.append(id)
				card_burned.emit(id)
	if any:
		changed.emit()

func is_frozen(i: int) -> bool:
	_sync_state()
	return i >= 0 and i < hand_state.size() and hand_state[i].frozen > 0.0

func frozen_left(i: int) -> float:
	_sync_state()
	return hand_state[i].frozen if i >= 0 and i < hand_state.size() else 0.0

## Seconds left before hand[i] burns away; 0 = not burning.
func burn_left(i: int) -> float:
	_sync_state()
	return maxf(hand_state[i].burn, 0.0) if i >= 0 and i < hand_state.size() else 0.0

func _fresh_state() -> Dictionary:
	return {"burn": 0.0, "frozen": 0.0, "soggy": 0.0}

## The hand was replaced from outside (hand.assign in showcases/tests): start every card clean.
func _sync_state() -> void:
	if hand_state.size() != hand.size():
		hand_state.clear()
		for i in hand.size():
			hand_state.append(_fresh_state())

func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
