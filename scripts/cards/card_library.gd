extends RefCounted
class_name CardLibrary
## Every card: data (name, cost, text, colors) and what each one does when played.

const PLACEHOLDER_COST_RAGE := 3
const PLACEHOLDER_COST_SHIELD := 3
const PLACEHOLDER_COST_GREED := 3
const PLACEHOLDER_COST_FAST_BOOST := 3
const PLACEHOLDER_COST_PALLA_OMBRA := 5
const PLACEHOLDER_COST_ANATRASPORTELE := 3

const PLACEHOLDER_RAGE_DAMAGE := 1
const PLACEHOLDER_BOOTS_SPEED := 60.0     # "+1 speed" = this many px/s
# Limits on lasting cards (BALANCE §2). Shield and Rage live in Fighter; Fast Boost in TimedEffect. Weapons never break.
const PLACEHOLDER_COST_FORBICI := 3
const PLACEHOLDER_COST_CAMBIO_ARMA := 3
const PLACEHOLDER_PALLA_OMBRA_USES := 5
const PLACEHOLDER_ROTOLATA_USES := 10
const PLACEHOLDER_HAMMER_UPGRADE_HITS := 20   # swings + throws Lancio / Terremoto / Richiamo last

const INK := Color(0.17, 0.29, 0.54)
const GREEN := Color(0.13, 0.62, 0.25)

## target: "none" = plays at once; "map" = needs a spot on the map (drag or aim); "spot" = any spot (no
## teleport checks); "enemy" = drag/aim onto an enemy; "played" = Player B picks one of the played cards.
const CARDS := {
	"forbici": {"name": "Forbici", "cost": PLACEHOLDER_COST_FORBICI, "text": "Weapon: back to the scissors. Again: level up", "text_color": INK, "target": "none"},
	"cambio_arma": {"name": "Cambio arma", "cost": PLACEHOLDER_COST_CAMBIO_ARMA, "text": "Equip a random weapon from her back", "text_color": INK, "target": "none"},
	"rage": {"name": "Rage", "cost": PLACEHOLDER_COST_RAGE, "text": "+1 damage until 5 s without fighting (max 20 s)", "text_color": INK, "target": "none"},
	"shield": {"name": "Shield", "cost": PLACEHOLDER_COST_SHIELD, "text": "-1 damage from the next 10 hits", "text_color": INK, "target": "none"},
	"greed": {"name": "Greed", "cost": PLACEHOLDER_COST_GREED, "text": "Your kills draw a card (max 1 every 10 s)", "text_color": INK, "target": "none"},
	"fast_boost": {"name": "Fast Boost", "cost": PLACEHOLDER_COST_FAST_BOOST, "text": "Equip boots: +1 speed for 30 s", "text_color": INK, "target": "none"},
	"palla_ombra": {"name": "Palla ombra", "cost": PLACEHOLDER_COST_PALLA_OMBRA, "text": "Ability: fighter shoots it, every 10s (5 shots)", "text_color": INK, "target": "none"},
	"anatrasportele": {"name": "Anatrasportele", "cost": PLACEHOLDER_COST_ANATRASPORTELE, "text": "Drag onto the map: the fighter teleports there", "text_color": INK, "target": "map"},
}

## Author's cards (PAPER_SLAYER_CARDS.md), in the deck with the test cards. F4 / --showcase puts them in hand.
const PLACEHOLDER_COST_MUDINO := 4
const PLACEHOLDER_COST_DEVASTAZIONE := 5
const PLACEHOLDER_COST_RILASSAMENTO := 3
const PLACEHOLDER_COST_PIOGGIA_GRAFFETTE := 6
const PLACEHOLDER_COST_ROTOLATA := 3

const NEW_CARDS := {
	"mudino": {"name": "Mudino", "cost": PLACEHOLDER_COST_MUDINO, "text": "Summons a pet that follows the fighter", "text_color": INK, "target": "none"},
	"devastazione": {"name": "Devastazione", "cost": PLACEHOLDER_COST_DEVASTAZIONE, "text": "15 s: hits pierce the area and cost no mana", "text_color": INK, "target": "none"},
	"rilassamento": {"name": "Rilassamento", "cost": PLACEHOLDER_COST_RILASSAMENTO, "text": "Fighter standing still: +1 mana per second", "text_color": INK, "target": "none"},
	"pioggia_graffette": {"name": "Pioggia graffette", "cost": PLACEHOLDER_COST_PIOGGIA_GRAFFETTE, "text": "Paper clips impale all enemies: 50 damage each", "text_color": INK, "target": "none"},
	"rotolata": {"name": "Rotolata", "cost": PLACEHOLDER_COST_ROTOLATA, "text": "Fighter can roll: dash under obstacles, hurts enemies (10 rolls)", "text_color": INK, "target": "none"},
}

## Law cards (PAPER_SLAYER_CARDS.md). target "enemy" = drag/aim onto an enemy; "played" = pick a played card.
const PLACEHOLDER_COST_RISARCIMENTO := 3
const PLACEHOLDER_COST_CAVILLO := 3
const PLACEHOLDER_COST_OBIEZIONE := 3
const PLACEHOLDER_COST_APPELLO := 3          # + the cost of the card brought back
const PLACEHOLDER_COST_ORDINE := 3
const PLACEHOLDER_COST_SENTENZA := 4
const PLACEHOLDER_COST_PROVA := 3
const PLACEHOLDER_COST_CONDONO := 3
const PLACEHOLDER_COST_PANINO := 4
const PLACEHOLDER_COST_CAMPANELLA := 4
const PLACEHOLDER_COST_SCIOPERO := 3
const PLACEHOLDER_ORDINE_TIME := 3.0
const PLACEHOLDER_SENTENZA_HEALTH := 0.3     # enemy health fraction at or under which Sentenza works
const PLACEHOLDER_CONDONO_MANA := 2
const PLACEHOLDER_CAMPANELLA_TIME := 3.0
const PLACEHOLDER_SCIOPERO_TIME := 5.0
const PICK_RADIUS := 70.0                    # px around the aim point to find the enemy

const LAW_CARDS := {
	"risarcimento": {"name": "Risarcimento", "cost": PLACEHOLDER_COST_RISARCIMENTO, "text": "10 s: gain mana equal to damage taken", "text_color": INK, "target": "none"},
	"cavillo": {"name": "Cavillo", "cost": PLACEHOLDER_COST_CAVILLO, "text": "Next card costs 0 mana", "text_color": INK, "target": "none"},
	"obiezione": {"name": "Obiezione", "cost": PLACEHOLDER_COST_OBIEZIONE, "text": "Cancel the next hit on the fighter", "text_color": INK, "target": "none"},
	"appello": {"name": "Appello", "cost": PLACEHOLDER_COST_APPELLO, "text": "A played card returns to the hand (+ its cost)", "text_color": INK, "target": "played"},
	"ordine": {"name": "Ordine", "cost": PLACEHOLDER_COST_ORDINE, "text": "Drag onto an enemy: it freezes 3 s", "text_color": INK, "target": "enemy"},
	"sentenza": {"name": "Sentenza", "cost": PLACEHOLDER_COST_SENTENZA, "text": "Drag onto an enemy under 30% health: it dies", "text_color": INK, "target": "enemy"},
	"prova_schiacciante": {"name": "Prova schiacciante", "cost": PLACEHOLDER_COST_PROVA, "text": "Next hit on an enemy deals x2", "text_color": INK, "target": "none"},
	"condono": {"name": "Condono", "cost": PLACEHOLDER_COST_CONDONO, "text": "Remove bad effects, +2 mana", "text_color": INK, "target": "none"},
	"panino": {"name": "Panino al Prosciutto", "cost": PLACEHOLDER_COST_PANINO, "text": "Refill health", "text_color": GREEN, "target": "none"},
	"campanella": {"name": "Campanella", "cost": PLACEHOLDER_COST_CAMPANELLA, "text": "All enemies stop for 3 s", "text_color": INK, "target": "none"},
	"sciopero": {"name": "Sciopero", "cost": PLACEHOLDER_COST_SCIOPERO, "text": "Small enemies stop attacking 5 s", "text_color": INK, "target": "none"},
}
## History cards (Act I, History floor theme). Designed by Claude as placeholders (2026-11-18), author to review.
## Rewards only (BALANCE §4: no themed cards in the starting deck); Act II forgets them like the Law cards.
const PLACEHOLDER_COST_CATAPULTA := 5
const PLACEHOLDER_COST_DAMNATIO := 4
const PLACEHOLDER_COST_ANNIBALE := 4
const PLACEHOLDER_COST_PESTE := 6
const PLACEHOLDER_COST_RINASCIMENTO := 5
const PLACEHOLDER_COST_TESTUGGINE := 4
const PLACEHOLDER_COST_PANEM := 4
const PLACEHOLDER_COST_VESUVIO := 7
const PLACEHOLDER_COST_CORSI := 3
const PLACEHOLDER_COST_NOTA := 3
const PLACEHOLDER_COST_POLVERE := 3
const PLACEHOLDER_CATAPULTA_DAMAGE := 4          # Hard hit, ring where the boulder lands
const PLACEHOLDER_DAMNATIO_TIME := 6.0           # s the enemy can't see her (Mob.blind)
const PLACEHOLDER_ANNIBALE_TIME := 4.0           # s enemies near her run away (Mob.scare)
const PLACEHOLDER_ANNIBALE_RADIUS := 300.0       # px around the fighter
const PLACEHOLDER_VESUVIO_TIME := 3.0            # s enemies near her stand still, covered in ash
const PLACEHOLDER_VESUVIO_DAMAGE := 2
const PLACEHOLDER_VESUVIO_RADIUS := 300.0
const PLACEHOLDER_CORSI_CARDS := 2               # last played cards put back on top of the deck
const PLACEHOLDER_NOTA_DRAW := 1
const PLACEHOLDER_NOTA_MANA := 2

const HISTORY_CARDS := {
	"catapulta": {"name": "Catapulta", "cost": PLACEHOLDER_COST_CATAPULTA, "text": "Drag onto a spot: a paper boulder lands there", "text_color": INK, "target": "spot"},
	"damnatio_memoriae": {"name": "Damnatio Memoriae", "cost": PLACEHOLDER_COST_DAMNATIO, "text": "Drag onto an enemy: it forgets her for 6 s", "text_color": INK, "target": "enemy"},
	"annibale": {"name": "Annibale alle Porte", "cost": PLACEHOLDER_COST_ANNIBALE, "text": "Enemies near her panic and run for 4 s", "text_color": INK, "target": "none"},
	"peste_nera": {"name": "Peste Nera", "cost": PLACEHOLDER_COST_PESTE, "text": "8 s: enemies near her lose 2 health every 2 s", "text_color": INK, "target": "none"},
	"rinascimento": {"name": "Rinascimento", "cost": PLACEHOLDER_COST_RINASCIMENTO, "text": "12 s: she heals 1 every 2 s", "text_color": GREEN, "target": "none"},
	"testuggine": {"name": "Testuggine", "cost": PLACEHOLDER_COST_TESTUGGINE, "text": "4 s: hits do nothing to her, but she can't attack", "text_color": INK, "target": "none"},
	"panem_circenses": {"name": "Panem et Circenses", "cost": PLACEHOLDER_COST_PANEM, "text": "15 s: each kill gives +1 health and +2 mana", "text_color": INK, "target": "none"},
	"vesuvio": {"name": "Vesuvio", "cost": PLACEHOLDER_COST_VESUVIO, "text": "Ash on enemies near her: 2 damage, still for 3 s", "text_color": INK, "target": "none"},
	"corsi_ricorsi": {"name": "Corsi e Ricorsi", "cost": PLACEHOLDER_COST_CORSI, "text": "The last 2 played cards go back on top of the deck", "text_color": INK, "target": "none"},
	"nota_pie_pagina": {"name": "Nota a piè di Pagina", "cost": PLACEHOLDER_COST_NOTA, "text": "Draw 1 card, +2 mana", "text_color": INK, "target": "none"},
	"polvere_da_sparo": {"name": "Polvere da Sparo", "cost": PLACEHOLDER_COST_POLVERE, "text": "Her next scissor hit (20 s) explodes around her", "text_color": INK, "target": "none"},
}

static func history_ids() -> Array:
	return HISTORY_CARDS.keys()

## Hammer + paper ball cards (PAPER_SLAYER_CARDS.md). Weapons fill the next free attack slot (Square / Triangle /
## Circle), abilities the next free ability button (L2 / R2 / L1 / R1), passives the passive slot.
const PLACEHOLDER_COST_MARTELLONE := 4
const PLACEHOLDER_COST_LANCIO := 3
const PLACEHOLDER_COST_RICHIAMO := 3
const PLACEHOLDER_COST_TERREMOTO := 4
const PLACEHOLDER_COST_PALLINE := 3

const HAMMER_CARDS := {
	"martellone": {"name": "Martellone", "cost": PLACEHOLDER_COST_MARTELLONE, "text": "Weapon: slow wind-up, heavy slam. Again: level up", "text_color": INK, "target": "none"},
	"lancio_martello": {"name": "Lancio del martello", "cost": PLACEHOLDER_COST_LANCIO, "text": "Upgrade: throw the hammer (ability button), 20 hits", "text_color": INK, "target": "none"},
	"richiamo": {"name": "Richiamo", "cost": PLACEHOLDER_COST_RICHIAMO, "text": "Passive: thrown hammer comes back, 20 hits", "text_color": INK, "target": "none"},
	"terremoto": {"name": "Terremoto", "cost": PLACEHOLDER_COST_TERREMOTO, "text": "Upgrade: hammer hits shake and push back, 20 hits", "text_color": INK, "target": "none"},
	"palline_carta": {"name": "Palline di carta", "cost": PLACEHOLDER_COST_PALLINE, "text": "Weapon: paper balls, hold for power. Again: level up", "text_color": INK, "target": "none"},
}
## Weapon upgrades: they never equip, they work on the weapon even while it is on her back, but she has to own it.
## Timed (TimedEffect): playing one again adds a full duration and a level.
const PLACEHOLDER_COST_UPGRADE := 3
const PLACEHOLDER_FILO_BONUS := 1          # Filo Affilato: added to each scissor hit
const PLACEHOLDER_BURN_DAMAGE := 1         # Filo di Fuoco / Infuocate: per burn tick

const UPGRADE_CARDS := {
	"filo_affilato": {"name": "Filo Affilato", "cost": PLACEHOLDER_COST_UPGRADE, "text": "Upgrade: sharper scissors (15 s)", "text_color": INK, "target": "none"},
	"filo_fuoco": {"name": "Filo di Fuoco", "cost": PLACEHOLDER_COST_UPGRADE, "text": "Upgrade: scissor hits burn (15 s)", "text_color": INK, "target": "none"},
	"trapassanti": {"name": "Trapassanti", "cost": PLACEHOLDER_COST_UPGRADE, "text": "Upgrade: paper balls pierce (15 s)", "text_color": INK, "target": "none"},
	"infuocate": {"name": "Infuocate", "cost": PLACEHOLDER_COST_UPGRADE, "text": "Upgrade: paper balls burn (15 s)", "text_color": INK, "target": "none"},
	"oliate": {"name": "Oliate", "cost": PLACEHOLDER_COST_UPGRADE, "text": "Upgrade: oily balls, enemies slip (15 s)", "text_color": INK, "target": "none"},
}
const SCISSOR_UPGRADES := ["filo_affilato", "filo_fuoco"]
const BALL_UPGRADES := ["trapassanti", "infuocate", "oliate"]

## Followers (DESIGN "Followers"): up to Follower.MAX_FOLLOWERS at a time; Mudino counts too.
## Powers are played on the follower and last as long as it lives.
const PLACEHOLDER_COST_STAGISTA := 4
const PLACEHOLDER_COST_RUGGITO := 3
const PLACEHOLDER_COST_INCORAGGIAMENTO := 3

const FOLLOWER_CARDS := {
	"stagista": {"name": "Stagista", "cost": PLACEHOLDER_COST_STAGISTA, "text": "Follower: an intern who follows the fighter", "text_color": INK, "target": "none"},
	"ruggito": {"name": "Ruggito", "cost": PLACEHOLDER_COST_RUGGITO, "text": "Follower power: roars every 10 s, scares enemies", "text_color": INK, "target": "none"},
	"incoraggiamento": {"name": "Incoraggiamento", "cost": PLACEHOLDER_COST_INCORAGGIAMENTO, "text": "Literate follower cheers kills: +1 confidence", "text_color": INK, "target": "none"},
}
## Act II cards (PAPER_SLAYER_ACT2.md §7): not in the deck or in any reward offer; found in the kindergarten
## (Deck.find_kinder_card: each toy pile and each playground area gives one not found yet).
## Spada di Gomma replaces the old Gummy Sword card.
const PLACEHOLDER_COST_MERENDA := 3
const PLACEHOLDER_COST_BACINO := 3
const PLACEHOLDER_COST_PALETTA := 3
const PLACEHOLDER_COST_PISTOLA := 4
const PLACEHOLDER_COST_PALLONCINO := 3
const PLACEHOLDER_COST_TUTTI_GIU := 5
const PLACEHOLDER_COST_NASCONDINO := 4
const PLACEHOLDER_COST_ORSETTO := 4
const PLACEHOLDER_COST_DINO := 4
const PLACEHOLDER_COST_AMICO := 3
const PLACEHOLDER_COST_SPADA_GOMMA := 3
const PLACEHOLDER_COST_PISOLINO := 5
const PLACEHOLDER_COST_CAPRICCIO := 4
const PLACEHOLDER_MERENDA_HEAL := 3
const PLACEHOLDER_MERENDA_MANA := 1
const PLACEHOLDER_BACINO_HEAL := 1
const PLACEHOLDER_PALLONCINO_USES := 5
const PLACEHOLDER_TUTTI_GIU_RADIUS := 250.0     # px around the fighter
const PLACEHOLDER_TUTTI_GIU_TIME := 2.0

const KINDER_CARDS := {
	"merenda": {"name": "Merenda", "cost": PLACEHOLDER_COST_MERENDA, "text": "Heal 3 health, +1 mana", "text_color": GREEN, "target": "none"},
	"bacino": {"name": "Bacino sulla Bua", "cost": PLACEHOLDER_COST_BACINO, "text": "Heal 1. Clears burned, frozen, soggy cards and glue", "text_color": GREEN, "target": "none"},
	"paletta": {"name": "Paletta", "cost": PLACEHOLDER_COST_PALETTA, "text": "Weapon: sand blinds enemies for 0.8 s", "text_color": INK, "target": "none"},
	"pistola_acqua": {"name": "Pistola ad Acqua", "cost": PLACEHOLDER_COST_PISTOLA, "text": "Weapon: hold to spray, pushes and slows", "text_color": INK, "target": "none"},
	"palloncino": {"name": "Palloncino", "cost": PLACEHOLDER_COST_PALLONCINO, "text": "Ability: float 3 s over the floor, can't attack (5 times)", "text_color": INK, "target": "none"},
	"tutti_giu": {"name": "Tutti Giù per Terra", "cost": PLACEHOLDER_COST_TUTTI_GIU, "text": "Every enemy near the fighter falls down for 2 s", "text_color": INK, "target": "none"},
	"nascondino": {"name": "Nascondino", "cost": PLACEHOLDER_COST_NASCONDINO, "text": "6 s: enemies can't see her. Her next hit deals x2", "text_color": INK, "target": "none"},
	"orsetto": {"name": "Orsetto", "cost": PLACEHOLDER_COST_ORSETTO, "text": "Follower: a teddy that hugs an enemy still every 8 s", "text_color": INK, "target": "none"},
	"dino_pezza": {"name": "Dino di Pezza", "cost": PLACEHOLDER_COST_DINO, "text": "Follower: a rag dino that chomps an enemy every 6 s", "text_color": INK, "target": "none"},
	"amico_immaginario": {"name": "Amico Immaginario", "cost": PLACEHOLDER_COST_AMICO, "text": "Follower: an imaginary friend. It can read", "text_color": INK, "target": "none"},
	"spada_gomma": {"name": "Spada di Gomma", "cost": PLACEHOLDER_COST_SPADA_GOMMA, "text": "Weapon: big knockback, slows attacks", "text_color": INK, "target": "none"},
	"pisolino": {"name": "Pisolino", "cost": PLACEHOLDER_COST_PISOLINO, "text": "She naps 3 s, then full health and +3 mana. Hits wake her", "text_color": GREEN, "target": "none"},
	"capriccio": {"name": "Capriccio", "cost": PLACEHOLDER_COST_CAPRICCIO, "text": "8 s: every hit she takes makes her stomp", "text_color": INK, "target": "none"},
}

static func kinder_ids() -> Array:
	return KINDER_CARDS.keys()

const KINDER_FOLLOWER_IDS := ["orsetto", "dino_pezza", "amico_immaginario"]
const FOLLOWER_CARD_IDS := ["mudino", "stagista", "orsetto", "dino_pezza", "amico_immaginario"]   # cards that bring a follower
const POWER_CARD_IDS := ["ruggito", "incoraggiamento"]                       # cards played on the follower
const LITERATE_POWER_IDS := ["incoraggiamento"]                             # only for literate followers (Stagista, Amico Immaginario)

static func _new_follower(id: String) -> Follower:
	if id in KINDER_FOLLOWER_IDS:
		return KinderFollower.new(id)
	return Mudino.new() if id == "mudino" else Stagista.new()

const WEAPON_OF := {"martellone": "martellone", "palline_carta": "palline", "paletta": "paletta",
	"pistola_acqua": "pistola_acqua", "spada_gomma": "spada_gomma"}             # card -> weapon id
const ABILITY_OF := {"palla_ombra": "palla_ombra", "rotolata": "rotolata", "lancio_martello": "lancio_martello",
	"palloncino": "palloncino"}

## The run starts with these 12 cards (BALANCE §4: generic only, no Law / History themed cards; Panino counts as
## the heal it replaced). Every other card only comes as a reward.
const PLACEHOLDER_STARTING_DECK := ["panino", "panino", "rage", "rage", "shield", "forbici", "greed", "fast_boost",
	"rotolata", "palla_ombra", "martellone", "palline_carta"]

## The hammer stays at university (author 2026-12-28): from Act II these leave the deck and are never offered.
const HAMMER_ONLY_CARDS := ["martellone", "lancio_martello", "terremoto", "richiamo"]

## Act I themed cards (Law + History). Act II forgets these (all but one the card player picks); every other card
## is generic and stays. Starter cards are always generic (Panino is a Law card).
static func act1_ids() -> Array:
	return (LAW_CARDS.keys() + HISTORY_CARDS.keys()).filter(func(id): return id not in PLACEHOLDER_STARTING_DECK)

static func is_generic(id: String) -> bool:
	return id not in act1_ids()

const MIN_COST := 3   # BALANCE §4: every card costs 3..10
const MAX_COST := 10

## Weapon-switch powers: on for a while; every time a card changes the weapon in her hand they give a
## short burst (Fighter.weapon_switched). Bursts don't stack.
const PLACEHOLDER_COST_SLANCIO := 3
const PLACEHOLDER_COST_COLPO_FRESCO := 4
const PLACEHOLDER_COST_COPERTINA := 4
const PLACEHOLDER_COST_RESTO := 3
const SWITCH_CARDS := {
	"slancio": {"name": "Slancio", "cost": PLACEHOLDER_COST_SLANCIO, "text": "Power: after a weapon switch, move faster (3 s)", "text_color": INK, "target": "none"},
	"colpo_fresco": {"name": "Colpo Fresco", "cost": PLACEHOLDER_COST_COLPO_FRESCO, "text": "Power: after a weapon switch, more damage (3 s)", "text_color": INK, "target": "none"},
	"copertina": {"name": "Copertina", "cost": PLACEHOLDER_COST_COPERTINA, "text": "Power: a weapon switch blocks the next hit (2 s)", "text_color": INK, "target": "none"},
	"resto": {"name": "Resto", "cost": PLACEHOLDER_COST_RESTO, "text": "Power: a weapon switch gives back 1 mana", "text_color": INK, "target": "none"},
}

## The cards that go in the deck: the test cards + the author's cards (Panino al Prosciutto replaced Heal,
## which is gone).
static func ids() -> Array:
	return CARDS.keys() + NEW_CARDS.keys() + LAW_CARDS.keys() + HISTORY_CARDS.keys() + HAMMER_CARDS.keys() + FOLLOWER_CARDS.keys() + UPGRADE_CARDS.keys() + SWITCH_CARDS.keys()

static func follower_ids() -> Array:
	return FOLLOWER_CARDS.keys()

static func new_ids() -> Array:
	return NEW_CARDS.keys()

static func law_ids() -> Array:
	return LAW_CARDS.keys()

static func hammer_ids() -> Array:
	return HAMMER_CARDS.keys()

static func card(id: String) -> Dictionary:
	if id == "forbici" and _act() >= 2:      # the basic weapon there is the Pastellone
		return PASTELLONE_FACE
	for group in [CARDS, NEW_CARDS, LAW_CARDS, HISTORY_CARDS, FOLLOWER_CARDS, UPGRADE_CARDS, SWITCH_CARDS, KINDER_CARDS]:
		if group.has(id):
			return group[id]
	return HAMMER_CARDS[id]

## The Forbici card as it looks from Act II on.
const PASTELLONE_FACE := {"name": "Pastellone", "cost": PLACEHOLDER_COST_FORBICI, "text": "Weapon: back to the crayon. Again: level up", "text_color": INK, "target": "none", "art": "pastellone"}

## Cards that put a weapon in her hand: about this share of every reward offer (Deck._next_offer).
const WEAPON_CARD_IDS := ["forbici", "martellone", "palline_carta", "cambio_arma"]

static func _act() -> int:
	var tree := Engine.get_main_loop() as SceneTree
	var game := tree.root.get_node_or_null("Game") if tree else null
	return game.act if game else 1

## Gives her a weapon on her back (with its node) without equipping it or levelling it.
static func give_weapon(f: Fighter, weapon_id: String) -> void:
	f.add_weapon(weapon_id)
	var node_name: String = Fighter.WEAPON_NODES.get(weapon_id, "")
	if node_name == "" or f.has_node(node_name):
		return
	var node: Node
	match weapon_id:
		"martellone": node = Hammer.new()
		"palline": node = PaperBallGun.new()
		"paletta": node = SandShovel.new()
		"pistola_acqua": node = WaterPistol.new()
		"spada_gomma": node = RubberSword.new()
	node.name = node_name
	f.add_child(node)

static func cost(id: String) -> int:
	return card(id).cost

static func target_kind(id: String) -> String:
	return card(id).target

## Map and enemy cards need a spot on the map (drag or aim).
static func needs_target(id: String) -> bool:
	return target_kind(id) in ["map", "spot", "enemy"]

## Mana to pay for playing `id` with this ctx (Appello also pays for the card it brings back).
static func play_cost(id: String, ctx: Dictionary) -> int:
	if id == "appello" and ctx.has("pick"):
		return cost(id) + cost(ctx.pick)
	return cost(id)

## Checks a card can be played with this ctx, before any mana is spent. Fills ctx.enemy for enemy cards.
## Returns "" if fine, otherwise the reason (shown to Player B; the card stays in hand).
static func refusal(id: String, ctx: Dictionary) -> String:
	match target_kind(id):
		"enemy":
			var e := enemy_at(ctx.fighter, ctx.target, id)
			if e == null:
				return {"ordine": "Drop it on an enemy", "damnatio_memoriae": "Drop it on an enemy (not a boss)"}.get(id, "Drop it on a weak enemy (30%)")
			ctx["enemy"] = e
		"played":
			if not ctx.has("pick") or ctx.pick not in ctx.deck.played:
				return "Pick a played card"
		"map":
			var spot := teleport_spot(ctx.fighter, ctx.target)
			if spot == Vector2.INF:
				return "Can't teleport there"
			if teleport_through_lock(ctx.fighter, spot):
				return "That room is locked"
			ctx["target"] = spot
	return _slot_refusal(id, ctx.fighter)

const TELEPORT_SNAP := 56.0   # px: aiming at a wall edge or furniture lands on the nearest free floor this close

## True if the jump would cross a locked doorway: out of a room being fought, or into a locked room
## (the Great Auditorium before Law and History are cleared).
static func teleport_through_lock(f: Fighter, spot: Vector2) -> bool:
	var dungeon := f.get_parent().get_node_or_null("Dungeon")
	if dungeon == null or dungeon.view == null:
		return false
	var view: FloorView = dungeon.view
	var from := view.room_at(view.to_local(f.global_position))
	var to := view.room_at(view.to_local(spot))
	return from != to and (view.is_locked(from) or view.is_locked(to))

## Anatrasportele: where the fighter would land for an aim point, or Vector2.INF if nowhere (outside the map,
## inside a wall). Free floor = a floor tile of the current map where the fighter's body touches no wall,
## furniture or NPC. Without a dungeon (card test arena) the point is used as it is.
static func teleport_spot(f: Fighter, p: Vector2) -> Vector2:
	var dungeon := f.get_parent().get_node_or_null("Dungeon")
	if dungeon == null or dungeon.view == null:
		return p
	var view: FloorView = dungeon.view
	var best := Vector2.INF
	var step := 8.0
	var r := 0.0
	while r <= TELEPORT_SNAP and best == Vector2.INF:
		var n := maxi(1, int(TAU * r / step))
		for k in n:
			var q := p + Vector2(r, 0).rotated(TAU * k / n)
			if _free_floor(f, view, q) and (best == Vector2.INF or q.distance_to(p) < best.distance_to(p)):
				best = q
		r += step
	return best

static func _free_floor(f: Fighter, view: FloorView, p: Vector2) -> bool:
	var local := view.to_local(p)
	if not view.floor_tiles.has(FloorView.tile_at(local)):
		return false
	var q := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = Fighter.RADIUS
	q.shape = c
	q.transform = Transform2D(0.0, p)
	q.collision_mask = Fighter.LAYER_WALLS | Fighter.LAYER_LOW
	return f.get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()

## The follower a power card goes to: the oldest one without it that can use it, or null.
static func _power_taker(id: String, f: Fighter) -> Follower:
	for fo in Follower.all_of(f):
		if id in fo.powers or (id in LITERATE_POWER_IDS and not fo.literate):
			continue
		return fo
	return null

## Weapon, ability and passive cards need a free slot (and some need the hammer).
## A card whose weapon / ability / passive is already on is never refused: it levels up (see LEVELED).
static func _slot_refusal(id: String, f: Fighter) -> String:
	var hammer: Hammer = f.get_node_or_null("Hammer")
	if id in FOLLOWER_CARD_IDS and Follower.all_of(f).size() >= Follower.MAX_FOLLOWERS:
		return "Already has %d followers" % Follower.MAX_FOLLOWERS
	if id in POWER_CARD_IDS:
		var followers := Follower.all_of(f)
		if followers.is_empty():
			return "Needs a follower"
		if _power_taker(id, f) == null:
			if id in LITERATE_POWER_IDS and followers.all(func(fo): return not fo.literate):
				return "Not literate"
			return "Already has it"
	if id == "forbici" and f.stolen.any(func(s): return s.kind == "basic"):
		return "The toy chest has it"
	if id == "cambio_arma" and f.backpack.is_empty():
		return "No other weapon"
	if id in SCISSOR_UPGRADES and f.basic_weapon() == "":
		return "The toy chest has it"
	if id in BALL_UPGRADES and not f.owns_weapon("palline"):
		return "Needs Palline di carta"
	if ABILITY_OF.has(id) and ABILITY_OF[id] not in f.abilities and "" not in f.ability_buttons:
		return "All 4 ability buttons are full"
	match id:
		"lancio_martello", "terremoto":
			if hammer == null:
				return "Needs Martellone"
		"richiamo":
			if "richiamo" not in f.passives and f.passives.size() >= f.passive_slots:
				return "Passive slot full"
		"greed":
			if f.card_level("greed") >= GreedEffect.MAX_LEVEL:
				return "Already at max level"
	return ""

## Cards that gain a level each time they are played while already on (more damage, and speed for the fast
## weapons: see Fighter.level_damage / level_speed; timed ones also get one more full duration, in
## TimedEffect.start). Greed's levels shorten its cooldown instead (GreedEffect).
const LEVELED := ["forbici", "martellone", "palline_carta", "paletta", "pistola_acqua", "spada_gomma", "lancio_martello",
	"richiamo", "terremoto", "palla_ombra", "rotolata", "greed"]

## Nearest enemy to `pos` that the card can work on, or null.
static func enemy_at(f: Fighter, pos: Vector2, id: String) -> Node2D:
	var best: Node2D = null
	var best_d := PICK_RADIUS
	for e in f.get_tree().get_nodes_in_group("enemies"):
		if not (e is Node2D) or e.is_queued_for_deletion():
			continue
		if id == "ordine" and not e.has_method("freeze"):
			continue
		if id == "damnatio_memoriae" and not (e.has_method("blind") and not e.get("is_boss")):
			continue
		if id == "sentenza" and not (e is Mob and not e.is_boss and e.can_be_hit() and e.health <= e.max_health * PLACEHOLDER_SENTENZA_HEALTH):
			continue
		var d: float = e.global_position.distance_to(pos)
		if d <= best_d:
			best_d = d
			best = e
	return best

## Live enemies within `radius` px of the fighter that can be hurt (Annibale, Vesuvio, Peste Nera).
static func _enemies_near(f: Fighter, radius: float) -> Array:
	var near := []
	for e in f.get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and not e.is_queued_for_deletion() and e.has_method("take_damage") \
				and e.global_position.distance_to(f.global_position) <= radius:
			near.append(e)
	return near

## Calls `method(arg)` on every enemy that has it (Campanella, Sciopero).
static func _all_enemies(f: Fighter, method: String, arg: float) -> void:
	for e in f.get_tree().get_nodes_in_group("enemies"):
		if e.has_method(method):
			e.call(method, arg)

## Applies a card's effect. ctx: {fighter, deck, target: Vector2 (map/enemy cards), enemy (enemy cards), pick (Appello)}
static func apply(id: String, ctx: Dictionary) -> void:
	var f: Fighter = ctx.fighter
	if id == "forbici" and not f.card_levels.has(id):
		f.card_levels[id] = 1            # the scissors she starts with are level 1: the first card is already an upgrade
	if id in LEVELED:
		f.level_up(id)
	if id in UPGRADE_CARDS or id in SWITCH_CARDS:
		TimedEffect.start(f, id)
	var held := f.weapon
	match id:
		"panino":
			f.heal_full()
		"catapulta":
			CatapultBoulder.drop(f.get_parent(), ctx.target, PLACEHOLDER_CATAPULTA_DAMAGE)
		"damnatio_memoriae":
			ctx.enemy.blind(PLACEHOLDER_DAMNATIO_TIME)
		"annibale":
			for e in _enemies_near(f, PLACEHOLDER_ANNIBALE_RADIUS):
				if e.has_method("scare"):
					e.scare(PLACEHOLDER_ANNIBALE_TIME)
		"vesuvio":
			AshCloud.spawn(f.get_parent(), f.global_position, PLACEHOLDER_VESUVIO_RADIUS)
			for e in _enemies_near(f, PLACEHOLDER_VESUVIO_RADIUS):
				if e.has_method("freeze"):
					e.freeze(PLACEHOLDER_VESUVIO_TIME)
				e.take_damage(PLACEHOLDER_VESUVIO_DAMAGE)
		"peste_nera", "rinascimento", "testuggine", "panem_circenses", "polvere_da_sparo":
			TimedEffect.start(f, id)
		"corsi_ricorsi":
			for k in mini(PLACEHOLDER_CORSI_CARDS, ctx.deck.played.size()):
				ctx.deck.draw_pile.append(ctx.deck.played.pop_back())   # back of draw_pile = top (drawn next)
			ctx.deck.changed.emit()
		"nota_pie_pagina":
			ctx.deck.draw(PLACEHOLDER_NOTA_DRAW)
			f.get_node("/root/Game").add_mana(PLACEHOLDER_NOTA_MANA)
		"rage":
			f.add_rage(PLACEHOLDER_RAGE_DAMAGE)
		"shield":
			f.add_shield()
		"greed":
			GreedEffect.start(f, ctx.deck)
		"merenda":
			f.heal(PLACEHOLDER_MERENDA_HEAL)
			f.get_node("/root/Game").add_mana(PLACEHOLDER_MERENDA_MANA)
		"bacino":
			f.heal(PLACEHOLDER_BACINO_HEAL)
			if ctx.has("deck"):
				ctx.deck.clear_marks()
			for g in f.get_tree().get_nodes_in_group("glue_puddles"):   # the glue she stands in is wiped away
				if g.holds(f.global_position):
					g.queue_free()
			f.glue_factor = 1.0
		"forbici":
			var basic := f.basic_weapon()
			if basic == "":
				basic = Fighter.BASIC_WEAPONS.get(_act(), "scissors")
				f.add_weapon(basic)
			f.equip_weapon(basic)
			f.weapon_switched(held)
		"martellone", "palline_carta", "paletta", "pistola_acqua", "spada_gomma":
			give_weapon(f, WEAPON_OF[id])
			f.equip_weapon(WEAPON_OF[id])
			f.weapon_switched(held)
		"cambio_arma":
			var pick: int = ctx.deck.rng.randi() % f.backpack.size() if ctx.has("deck") else 0
			var next: String = f.backpack[pick]
			give_weapon(f, next)
			f.equip_weapon(next)
			f.weapon_switched(held)
		"palloncino":
			f.add_ability("palloncino")
			f.ability_uses["palloncino"] = PLACEHOLDER_PALLONCINO_USES
			if not f.has_node("Balloon"):
				var b := Balloon.new()
				b.name = "Balloon"
				f.add_child(b)
		"tutti_giu":
			for e in f.get_tree().get_nodes_in_group("enemies"):
				if e is Node2D and not e.is_queued_for_deletion() \
						and e.global_position.distance_to(f.global_position) <= PLACEHOLDER_TUTTI_GIU_RADIUS:
					if e.has_method("fall"):
						e.fall(PLACEHOLDER_TUTTI_GIU_TIME)
					elif e.has_method("freeze"):
						e.freeze(PLACEHOLDER_TUTTI_GIU_TIME)
		"nascondino", "capriccio", "pisolino":
			TimedEffect.start(f, id)
		"fast_boost":
			if f.equipment.get("boots") != "fast_boots":
				f.move_speed += PLACEHOLDER_BOOTS_SPEED
			f.equip("boots", "fast_boots")
			_equipment_visual(f).queue_redraw()
			TimedEffect.start(f, id)        # boots come off when it ends (BALANCE §2)
		"palla_ombra":
			f.add_ability("palla_ombra")
			f.ability_uses["palla_ombra"] = PLACEHOLDER_PALLA_OMBRA_USES
			if not f.has_node("PallaOmbra"):
				var p := PallaOmbra.new()
				p.name = "PallaOmbra"
				f.add_child(p)
		"anatrasportele":
			f.teleport_to(ctx.target)
		"ruggito", "incoraggiamento":
			_power_taker(id, f).add_power(id)
		"mudino", "stagista", "orsetto", "dino_pezza", "amico_immaginario":
			var pet := _new_follower(id)
			pet.set_fighter(f)
			pet.position = f.global_position - f.facing * Follower.PLACEHOLDER_FOLLOW_GAP
			f.get_parent().add_child(pet)
		"devastazione", "rilassamento":
			TimedEffect.start(f, id)
		"pioggia_graffette":
			PaperClipRain.drop_on_screen(f)
		"rotolata":
			f.add_ability("rotolata")
			f.ability_uses["rotolata"] = PLACEHOLDER_ROTOLATA_USES
			if not f.has_node("Rotolata"):
				var r := Rotolata.new()
				r.name = "Rotolata"
				f.add_child(r)
		"risarcimento":
			TimedEffect.start(f, id)
		"cavillo":
			ctx.deck.free_cards += 1
		"obiezione":
			f.block_hits += 1
			f.queue_redraw()
		"appello":
			ctx.deck.return_played(ctx.pick)
		"ordine":
			ctx.enemy.freeze(PLACEHOLDER_ORDINE_TIME)
		"sentenza":
			var stamp := VerdictStamp.new()
			stamp.global_position = ctx.enemy.global_position
			f.get_parent().add_child(stamp)
			ctx.enemy.execute()
		"prova_schiacciante":
			f.next_hit_multiplier = 2
			f.queue_redraw()
		"condono":
			# No bad effects exist yet; when they do, this is where they get removed.
			f.get_node("/root/Game").add_mana(PLACEHOLDER_CONDONO_MANA)
		"campanella":
			_all_enemies(f, "freeze", PLACEHOLDER_CAMPANELLA_TIME)
		"sciopero":
			_all_enemies(f, "strike", PLACEHOLDER_SCIOPERO_TIME)
		"lancio_martello":
			f.add_ability("lancio_martello")
			f.ability_uses["lancio_martello"] = PLACEHOLDER_HAMMER_UPGRADE_HITS
		"richiamo":
			if "richiamo" in f.passives or f.add_passive("richiamo"):
				f.ability_uses["richiamo"] = PLACEHOLDER_HAMMER_UPGRADE_HITS
		"terremoto":
			f.get_node("Hammer").quake = true
			f.ability_uses["terremoto"] = PLACEHOLDER_HAMMER_UPGRADE_HITS

static func _equipment_visual(f: Fighter) -> EquipmentVisual:
	if f.has_node("EquipmentVisual"):
		return f.get_node("EquipmentVisual")
	var v := EquipmentVisual.new()
	v.name = "EquipmentVisual"
	f.add_child(v)
	return v
