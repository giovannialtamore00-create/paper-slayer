class_name CardBot
extends Node
## Solo play: the computer is Player B (the card player) while a person plays the fighter.
## It looks at the fight a few times a second, gives every card in hand a score (0 = keep it) and plays the best
## one through CardHandUI.try_play, the same way a person's click does. Mana is shared, so it leaves some for
## the fighter's swings and rolls unless the card is urgent. Values are PLACEHOLDER_*.

const PLACEHOLDER_THINK_EVERY := 0.25      # s between looks
const PLACEHOLDER_PLAY_GAP := 1.1          # s between two plays (a person is not instant)
const PLACEHOLDER_URGENT_GAP := 0.35       # s between two plays when she is in danger
const PLACEHOLDER_URGENT := 80             # score from which a card ignores the mana reserve
const PLACEHOLDER_RESERVE_CALM := 2.0      # mana left for the fighter when no enemy is around
const PLACEHOLDER_RESERVE_FIGHT := 4.0     # in a fight
const PLACEHOLDER_RESERVE_PER_SWING := 0.5 # more for each swing in the last few seconds
const PLACEHOLDER_RESERVE_MAX := 8.0
const PLACEHOLDER_SWING_MEMORY := 4.0      # s
const PLACEHOLDER_HURT_MEMORY := 3.0       # s: health lost this recently counts as "being hit"
const PLACEHOLDER_DANGER_HEALTH := 0.35    # share of max health
const PLACEHOLDER_SIGHT := 620.0           # px: enemies it cares about
const PLACEHOLDER_CLOSE := 240.0           # px: "around her"
const PLACEHOLDER_SOON := 1.1              # s: an attack this near is about to land
const PLACEHOLDER_WEAPON_GAP := 15.0       # s between two weapon cards
const PLACEHOLDER_DRAW_GAP := 2.0          # s between two bought cards
const PLACEHOLDER_REWARD_DELAY := 1.5      # s the offered cards stay up before it picks
const PLACEHOLDER_FORGET_DELAY := 2.0      # s before it picks the card to remember

## How much it wants to own a card (loot rewards, the card to remember at the act break). Others are 5.
const PLACEHOLDER_WORTH := {
	"panino": 10, "obiezione": 9, "campanella": 9, "vesuvio": 9, "shield": 8, "sciopero": 8, "testuggine": 8,
	"peste_nera": 8, "sentenza": 7, "ordine": 7, "martellone": 7, "rinascimento": 7, "devastazione": 7,
	"pioggia_graffette": 7, "stagista": 6, "ruggito": 6, "rage": 6, "palla_ombra": 6, "rotolata": 6,
	"risarcimento": 6, "annibale": 6, "panem_circenses": 6, "lancio_martello": 6, "terremoto": 6,
	"catapulta": 5, "damnatio_memoriae": 5, "cavillo": 4, "appello": 4, "condono": 2, "corsi_ricorsi": 3,
	"incoraggiamento": 3, "richiamo": 4, "anatrasportele": 0,
}

var main: Node                             # main.gd
var enabled := true
var last_played := ""                      # last card it played (tests look)

var _think := 0.0
var _gap := 0.0
var _draw_gap := 0.0
var _reward_wait := 0.0
var _forget_wait := 0.0
var _clock := 0.0
var _weapon_at := -100.0                   # clock time of the last weapon card
var _swings: Array[float] = []             # clock times of the fighter's swings
var _hurts: Array = []                     # [clock, amount]
var _last_health := -1
var _was_attacking := false

func setup(main_node: Node) -> void:
	main = main_node

func _physics_process(delta: float) -> void:
	if not enabled or main == null:
		return
	_clock += delta
	_gap -= delta
	_draw_gap -= delta
	_watch_fighter()
	_think -= delta
	if _think > 0.0:
		return
	_think = PLACEHOLDER_THINK_EVERY
	var forget := main.get_node_or_null("ForgetCards")
	if forget:
		_pick_memory(forget)
		return
	var hand_ui = main.get("hand_ui")
	if hand_ui == null or not hand_ui.can_process():     # act break, pop-up: the cards are stopped
		return
	step()

## One look at the game: at most one thing done (a reward, a card, a bought card, a shred).
func step() -> void:
	var f: Fighter = main.fighter
	var hand_ui = main.hand_ui
	var deck = main.deck
	if f == null or f.dead:
		return
	if not deck.offer.is_empty():
		_reward_wait += PLACEHOLDER_THINK_EVERY
		if _reward_wait >= PLACEHOLDER_REWARD_DELAY:
			_reward_wait = 0.0
			hand_ui.choose_reward(best_of(deck.offer))
			return
	var s := look()
	var pick := choose(s)
	if not pick.is_empty():
		if _gap <= 0.0 or (pick.score >= PLACEHOLDER_URGENT and _gap <= PLACEHOLDER_PLAY_GAP - PLACEHOLDER_URGENT_GAP):
			var id: String = deck.hand[pick.index]
			if hand_ui.try_play(pick.index, pick.ctx) == Deck.PlayResult.PLAYED:
				last_played = id
				_gap = PLACEHOLDER_PLAY_GAP
				if id in CardLibrary.WEAPON_CARD_IDS or id in ["paletta", "pistola_acqua", "spada_gomma"]:
					_weapon_at = _clock
		return
	_maybe_shred(s)
	_maybe_draw(s)

# --- reading the fight ---------------------------------------------------------------------

func _watch_fighter() -> void:
	var f = main.get("fighter")
	if f == null:
		return
	var attacking: bool = f.is_attacking()
	if attacking and not _was_attacking:
		_swings.append(_clock)
	_was_attacking = attacking
	if _last_health >= 0 and f.health < _last_health:
		_hurts.append([_clock, _last_health - f.health])
	_last_health = f.health
	_swings = _swings.filter(func(t): return _clock - t < PLACEHOLDER_SWING_MEMORY)
	_hurts = _hurts.filter(func(h): return _clock - h[0] < PLACEHOLDER_HURT_MEMORY)

## Enemies worth a card: awake, alive, near enough. Shots and clods are in the group too and are left out.
func enemies() -> Array:
	var f: Fighter = main.fighter
	var out: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Node2D) or e.is_queued_for_deletion() or not ("health" in e) or e.health <= 0:
			continue
		if e is Mob and not (e.active or e.is_alerted()):
			continue
		if e.global_position.distance_to(f.global_position) <= PLACEHOLDER_SIGHT:
			out.append(e)
	return out

## Seconds until this mob's next attack lands; INF if it can't attack now.
static func time_to_attack(e) -> float:
	if not (e is Mob) or e.frozen_left > 0.0 or e.strike_left > 0.0 or e.is_scared():
		return INF
	var best := INF
	for t in e.events.values():
		best = minf(best, fposmod(float(t) - e.loop_t, Mob.LOOP))
	return best

## The snapshot the card scores read.
func look() -> Dictionary:
	var f: Fighter = main.fighter
	var deck = main.deck
	var all := enemies()
	var close: Array = []
	var soon: Array = []                   # about to hit her, most urgent first
	var total := 0
	var boss = null
	for e in all:
		var d: float = e.global_position.distance_to(f.global_position)
		total += e.health
		if d <= PLACEHOLDER_CLOSE:
			close.append(e)
		if e is Mob and e.is_boss:
			boss = e
		if d <= PLACEHOLDER_SIGHT * 0.5 and time_to_attack(e) <= PLACEHOLDER_SOON:
			soon.append(e)
	soon.sort_custom(func(a, b): return time_to_attack(a) < time_to_attack(b))
	var hurt := 0
	for h in _hurts:
		hurt += h[1]
	var hp := float(f.health) / float(maxi(1, f.max_health))
	var marks := 0
	for i in deck.hand.size():
		if deck.burn_left(i) > 0.0 or deck.is_frozen(i) or deck.soggy_cost(i) > 0:
			marks += 1
	var reserve := PLACEHOLDER_RESERVE_CALM
	if not all.is_empty():
		reserve = minf(PLACEHOLDER_RESERVE_MAX, PLACEHOLDER_RESERVE_FIGHT + PLACEHOLDER_RESERVE_PER_SWING * _swings.size())
	var hugged := f.rooted and all.any(func(e): return e.get("holding") == true)
	return {
		"all": all, "close": close, "soon": soon, "n": all.size(), "total": total, "boss": boss, "hp": hp,
		"missing": f.max_health - f.health, "marks": marks, "reserve": reserve, "hugged": hugged,
		"danger": hp <= PLACEHOLDER_DANGER_HEALTH or hurt >= ceili(f.max_health * 0.3),
		# the fight is nearly won: nothing big left, no point spending on it
		"mopping": boss == null and all.size() <= 1 and total <= 3,
		"mana": float(main.get_node("/root/Game").mana),
	}

# --- choosing ------------------------------------------------------------------------------

## The card to play now as {"index", "score", "ctx"}; empty = keep everything.
func choose(s: Dictionary) -> Dictionary:
	var deck = main.deck
	var best := {}
	for i in deck.hand.size():
		if deck.is_frozen(i):
			continue
		var id: String = deck.hand[i]
		var burning: bool = deck.burn_left(i) > 0.0
		var ctx := {"fighter": main.fighter, "deck": deck}
		var score := rate(id, s, ctx)
		if burning:                              # play it or lose it: anything that does no harm
			if score > 0:
				score = maxi(score, 45) + 20
			elif id != "anatrasportele" and not CardLibrary.needs_target(id) and CardLibrary.target_kind(id) != "played":
				score = 5
		if s.hugged:                             # any card makes the teddy let go
			score = maxi(score, 1) + 100
		if score <= 0:
			continue
		if CardLibrary.needs_target(id) and not ctx.has("target"):
			continue
		if CardLibrary.refusal(id, ctx) != "":
			continue
		var cost := 0.0 if deck.free_cards > 0 else float(CardLibrary.play_cost(id, ctx) + deck.soggy_cost(i))
		var keep: float = 0.0 if score >= PLACEHOLDER_URGENT else s.reserve
		if burning:
			keep = minf(keep, 1.0)
		if cost > 0.0 and s.mana - cost < keep:
			continue
		# among equals the cheaper card goes first
		if best.is_empty() or score - cost * 0.5 > best.value:
			best = {"index": i, "score": score, "value": score - cost * 0.5, "ctx": ctx}
	return best

## How much playing `id` now is worth (0 = not now). Target cards write ctx["target"] (and Appello ctx["pick"]).
func rate(id: String, s: Dictionary, ctx: Dictionary) -> int:
	var f: Fighter = main.fighter
	var deck = main.deck
	var hp: float = s.hp
	var fight: bool = s.n > 0 and not s.mopping
	var soon: int = s.soon.size()
	var small: Array = s.all.filter(func(e): return not (e is Mob and e.is_boss))
	var close_small: int = s.close.filter(func(e): return not (e is Mob and e.is_boss)).size()
	var on := func(card: String) -> bool: return f.has_node("Effect_" + card)

	# cards that need a particular enemy or spot
	match id:
		"ordine", "damnatio_memoriae":
			var victim = _first_small(s.soon)
			if victim == null or not fight:
				return 0
			ctx["target"] = victim.global_position
			return 60 if s.n >= 2 or s.danger else 35
		"sentenza":
			var weak: Array = small.filter(func(e): return e.health <= e.max_health * 0.3 and e.max_health >= 6 and e.health >= 2)
			if weak.is_empty():
				return 0
			weak.sort_custom(func(a, b): return a.health > b.health)
			ctx["target"] = weak[0].global_position
			return 65
		"catapulta":
			var spot = _cluster(s.all, 110.0)
			if spot == null or not fight:
				return 0
			ctx["target"] = spot
			return 55
		"appello":
			var best_id := ""
			var best_score := 0
			for p in deck.played:
				if p == "appello" or CardLibrary.needs_target(p):
					continue
				var v := rate(p, s, {"fighter": f, "deck": deck})
				if v > best_score:
					best_score = v
					best_id = p
			if best_score < 55:
				return 0
			ctx["pick"] = best_id
			return best_score - 10

	match id:
		# health
		"panino":
			if hp <= PLACEHOLDER_DANGER_HEALTH: return 100
			if hp <= 0.55: return 55 if s.n > 0 else 40
			return 0
		"merenda":
			if s.missing < 2: return 0
			return 95 if hp <= PLACEHOLDER_DANGER_HEALTH else 40
		"bacino":
			if s.marks > 0: return 85
			if f.glue_factor < 1.0 and s.n > 0: return 50
			return 82 if hp <= 0.25 and s.missing > 0 else 0
		"pisolino":
			return 45 if s.n == 0 and hp <= 0.6 else 0
		"rinascimento":
			if on.call(id): return 0
			return 60 if hp <= 0.6 else 0
		# protection
		"obiezione":
			if f.block_hits > 0 or soon == 0: return 0
			return 98 if hp <= PLACEHOLDER_DANGER_HEALTH else (45 if s.boss else 35)
		"shield":
			if f.shield > 0 or s.n == 0 or s.mopping: return 0
			return 50 + (30 if s.danger else 0)
		"testuggine":
			if on.call(id) or soon == 0: return 0
			return 90 if s.danger else 0
		"nascondino":
			if on.call(id) or s.n == 0: return 0
			return 88 if s.danger else 0
		"risarcimento":
			return 35 if fight and hp <= 0.7 and not on.call(id) else 0
		"capriccio":
			return 35 if close_small >= 2 and hp > 0.5 and not on.call(id) else 0
		# stopping them
		"campanella", "sciopero":
			if not fight or small.all(func(e): return time_to_attack(e) == INF): return 0
			if s.danger and soon >= 1: return 92
			if soon >= 2 or small.size() >= 4: return 70
			return 45 if small.size() >= 3 else 0
		"vesuvio", "tutti_giu", "annibale":
			if not fight or close_small == 0: return 0
			if s.danger: return 90
			return 72 if close_small >= 2 else 0
		"peste_nera":
			return 60 if small.size() >= 3 and not on.call(id) else 0
		"pioggia_graffette":
			if s.all.size() >= 3: return 65
			return 45 if s.boss else 0
		# hitting harder
		"rage":
			return 45 if fight and f.rage_bonus == 0 and s.total >= 8 else 0
		"prova_schiacciante":
			return 35 if fight and f.next_hit_multiplier <= 1 and s.total >= 8 else 0
		"devastazione":
			return 50 if (s.n >= 2 or s.boss) and not on.call(id) else 0
		"polvere_da_sparo":
			return 40 if s.close.size() >= 3 and not on.call(id) else 0
		"panem_circenses":
			return 45 if small.size() >= 3 and not on.call(id) else 0
		"fast_boost":
			return 20 if fight and not on.call(id) else 0
		"rilassamento":
			return 15 if s.n == 0 and s.mana < 12.0 and not on.call(id) else 0
		# weapons, abilities, passives: hand them out, level them up when there is nothing better.
		# A weapon card changes what is in her hand, so not too often: she has to get used to it.
		"martellone", "palline_carta", "paletta", "pistola_acqua", "spada_gomma":
			if _clock - _weapon_at < PLACEHOLDER_WEAPON_GAP: return 0
			if f.weapon == f.basic_weapon(): return 35 if fight else 22
			return 12 if fight and f.card_levels.has(id) else 0
		"lancio_martello", "rotolata", "palla_ombra", "palloncino":
			if CardLibrary.ABILITY_OF.has(id) and CardLibrary.ABILITY_OF[id] not in f.abilities:
				return 35 if fight else 22
			return 18 if fight else 0
		"slancio", "colpo_fresco", "copertina", "resto":   # worth it only with weapons to switch to
			return 24 if fight and not on.call(id) and not f.backpack.is_empty() else 0
		"richiamo", "terremoto":
			if not f.card_levels.has(id): return 30
			return 12 if fight else 0
		"forbici":                               # level up only: it never takes a card weapon out of her hand
			return 12 if fight and f.weapon == f.basic_weapon() else 0
		"cambio_arma":                           # a random one: only when she is stuck with the basic weapon
			return 14 if fight and f.weapon == f.basic_weapon() and _clock - _weapon_at >= PLACEHOLDER_WEAPON_GAP else 0
		# weapon upgrades: only for the weapon in her hand, one duration at a time
		"filo_affilato", "filo_fuoco":
			return 25 if fight and f.weapon == f.basic_weapon() and f.weapon != "" and not on.call(id) else 0
		"trapassanti", "infuocate", "oliate":
			return 25 if fight and f.weapon == "palline" and not on.call(id) else 0
		# followers and their powers
		"stagista", "orsetto", "dino_pezza", "amico_immaginario":
			return 40
		"ruggito":
			return 50 if s.n > 0 else 30
		"incoraggiamento":
			return 22
		# cards and mana
		"greed":
			return 35 if deck.hand.size() <= 4 else 0
		"nota_pie_pagina":
			return 25 if deck.hand.size() <= 4 else 0
		"condono":
			return 0
		"cavillo":
			if deck.free_cards > 0: return 0
			for other in deck.hand:
				if other != id and CardLibrary.cost(other) >= 5 and s.mana < CardLibrary.cost(other) + s.reserve:
					return 30
			return 0
		"corsi_ricorsi":
			return 10 if deck.played.size() >= 2 and s.n == 0 else 0
	return 0                                     # anatrasportele: it doesn't know where she wants to be

func _first_small(list: Array):
	for e in list:
		if not (e is Mob and e.is_boss):
			return e
	return null

## A point with at least 2 enemies within `radius`, or null.
func _cluster(list: Array, radius: float):
	var best = null
	var best_n := 1
	for a in list:
		var n: int = list.filter(func(b): return b.global_position.distance_to(a.global_position) <= radius).size()
		if n > best_n:
			best_n = n
			best = a.global_position
	return best

# --- cards to get or give up ---------------------------------------------------------------

## Low on health with nothing to help her: trade the whole hand for health.
func _maybe_shred(s: Dictionary) -> void:
	var deck = main.deck
	if _gap > 0.0 or deck.hand.size() < Deck.SHRED_MIN or s.hp > 0.25:
		return
	for i in deck.hand.size():
		if deck.hand[i] in ["panino", "merenda", "obiezione", "shield", "campanella", "sciopero"]:
			return                               # one of these is worth waiting a little for
	if main.hand_ui.shred_hand():
		_gap = PLACEHOLDER_PLAY_GAP

## Buy a card when the hand is thin, or when it holds nothing useful and mana is piling up.
func _maybe_draw(s: Dictionary) -> void:
	var deck = main.deck
	if _draw_gap > 0.0 or deck.hand.size() >= Deck.MAX_HAND:
		return
	var spare: float = s.mana - Deck.PLACEHOLDER_DRAW_COST - s.reserve
	if (deck.hand.size() <= 2 and spare >= 0.0) or (deck.hand.size() <= 4 and spare >= 6.0) or spare >= 12.0:
		_draw_gap = PLACEHOLDER_DRAW_GAP
		main.hand_ui.buy_draw()

## Index of the card it would rather have.
func best_of(ids: Array) -> int:
	var best := 0
	for i in ids.size():
		if worth(ids[i]) > worth(ids[best]):
			best = i
	return best

func worth(id: String) -> int:
	var w: int = PLACEHOLDER_WORTH.get(id, 5)
	# a second copy is less useful than something new
	if main != null and main.get("deck") != null and id in main.deck.owned():
		w -= 1
	return w

## The act break: keep the best Act I card.
func _pick_memory(forget: Node) -> void:
	if forget.phase != forget.Phase.PICK:
		_forget_wait = 0.0
		return
	_forget_wait += PLACEHOLDER_THINK_EVERY
	if _forget_wait >= PLACEHOLDER_FORGET_DELAY:
		_forget_wait = 0.0
		var best := 0
		for i in forget.choices.size():
			if PLACEHOLDER_WORTH.get(forget.choices[i], 5) > PLACEHOLDER_WORTH.get(forget.choices[best], 5):
				best = i
		forget.confirm(best)
