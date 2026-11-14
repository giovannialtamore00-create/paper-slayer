extends RefCounted
class_name CardLibrary
## Every card: data (name, cost, text, colors) and what each one does when played.

const PLACEHOLDER_COST_HEAL := 4
const PLACEHOLDER_COST_RAGE := 3
const PLACEHOLDER_COST_SHIELD := 3
const PLACEHOLDER_COST_GREED := 3
const PLACEHOLDER_COST_GUMMY_SWORD := 3
const PLACEHOLDER_COST_FAST_BOOST := 3
const PLACEHOLDER_COST_PALLA_OMBRA := 5
const PLACEHOLDER_COST_ANATRASPORTELE := 3

const PLACEHOLDER_RAGE_DAMAGE := 1
const PLACEHOLDER_GREED_DRAW := 2
const PLACEHOLDER_BOOTS_SPEED := 60.0     # "+1 speed" = this many px/s
# Limits on lasting cards (BALANCE §2). Shield, Rage and weapon durability live in Fighter; Fast Boost in TimedEffect.
const PLACEHOLDER_PALLA_OMBRA_USES := 5
const PLACEHOLDER_ROTOLATA_USES := 10
const PLACEHOLDER_RICHIAMO_USES := 10

const INK := Color(0.17, 0.29, 0.54)
const GREEN := Color(0.13, 0.62, 0.25)

## target: "none" = plays at once; "map" = needs a spot on the map (drag or aim); "enemy" = drag/aim onto
## an enemy; "played" = Player B picks one of the played cards.
const CARDS := {
	"heal": {"name": "Heal", "cost": PLACEHOLDER_COST_HEAL, "text": "Refill health", "text_color": GREEN, "target": "none"},
	"rage": {"name": "Rage", "cost": PLACEHOLDER_COST_RAGE, "text": "+1 damage until 5 s without fighting (max 20 s)", "text_color": INK, "target": "none"},
	"shield": {"name": "Shield", "cost": PLACEHOLDER_COST_SHIELD, "text": "-1 damage from the next 10 hits", "text_color": INK, "target": "none"},
	"greed": {"name": "Greed", "cost": PLACEHOLDER_COST_GREED, "text": "Draw 2", "text_color": INK, "target": "none"},
	"gummy_sword": {"name": "Gummy Sword", "cost": PLACEHOLDER_COST_GUMMY_SWORD, "text": "Equip the fighter with a gummy sword", "text_color": INK, "target": "none"},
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
## Hammer + paper ball cards (PAPER_SLAYER_CARDS.md). Weapons fill the next free attack slot (Square / Triangle /
## Circle), abilities the next free ability button (L2 / R2 / L1 / R1), passives the passive slot.
const PLACEHOLDER_COST_MARTELLONE := 4
const PLACEHOLDER_COST_LANCIO := 3
const PLACEHOLDER_COST_RICHIAMO := 3
const PLACEHOLDER_COST_TERREMOTO := 4
const PLACEHOLDER_COST_PALLINE := 3

const HAMMER_CARDS := {
	"martellone": {"name": "Martellone", "cost": PLACEHOLDER_COST_MARTELLONE, "text": "Weapon (10 hits): slow wind-up, more damage", "text_color": INK, "target": "none"},
	"lancio_martello": {"name": "Lancio del martello", "cost": PLACEHOLDER_COST_LANCIO, "text": "Ability: the fighter throws the hammer", "text_color": INK, "target": "none"},
	"richiamo": {"name": "Richiamo", "cost": PLACEHOLDER_COST_RICHIAMO, "text": "Passive: thrown weapons come back (10 times)", "text_color": INK, "target": "none"},
	"terremoto": {"name": "Terremoto", "cost": PLACEHOLDER_COST_TERREMOTO, "text": "Hammer hits shake the area and knock enemies back", "text_color": INK, "target": "none"},
	"palline_carta": {"name": "Palline di carta", "cost": PLACEHOLDER_COST_PALLINE, "text": "Weapon (10 shots): shoot paper balls. Hold for power", "text_color": INK, "target": "none"},
}
## Followers (DESIGN "Followers"): one at a time; Mudino counts too.
## Powers are played on the follower and last as long as it lives.
const PLACEHOLDER_COST_STAGISTA := 4
const PLACEHOLDER_COST_RUGGITO := 3
const PLACEHOLDER_COST_INCORAGGIAMENTO := 3

const FOLLOWER_CARDS := {
	"stagista": {"name": "Stagista", "cost": PLACEHOLDER_COST_STAGISTA, "text": "Follower: an intern who follows the fighter", "text_color": INK, "target": "none"},
	"ruggito": {"name": "Ruggito", "cost": PLACEHOLDER_COST_RUGGITO, "text": "Follower power: roars every 10 s, scares enemies", "text_color": INK, "target": "none"},
	"incoraggiamento": {"name": "Incoraggiamento", "cost": PLACEHOLDER_COST_INCORAGGIAMENTO, "text": "Literate follower cheers kills: +1 confidence", "text_color": INK, "target": "none"},
}
const FOLLOWER_CARD_IDS := ["mudino", "stagista"]                            # cards that bring a follower
const POWER_CARD_IDS := ["ruggito", "incoraggiamento"]                       # cards played on the follower
const LITERATE_POWER_IDS := ["incoraggiamento"]                             # only for literate followers (Stagista)

static func _new_follower(id: String) -> Follower:
	return Mudino.new() if id == "mudino" else Stagista.new()

const WEAPON_OF := {"martellone": "martellone", "palline_carta": "palline"}     # card -> weapon id
const ABILITY_OF := {"palla_ombra": "palla_ombra", "rotolata": "rotolata", "lancio_martello": "lancio_martello"}

## The run starts with these 12 cards (BALANCE §4: generic only, no Law / History themed cards; Panino counts as
## the heal it replaced). Every other card only comes as a reward.
const PLACEHOLDER_STARTING_DECK := ["panino", "panino", "rage", "rage", "shield", "shield", "greed", "fast_boost",
	"rotolata", "palla_ombra", "martellone", "palline_carta"]

## Act I themed cards (Law; History cards join here when they exist). Act II forgets these (all but one the card
## player picks); every other card is generic and stays. Starter cards are always generic (Panino is a Law card).
static func act1_ids() -> Array:
	return LAW_CARDS.keys().filter(func(id): return id not in PLACEHOLDER_STARTING_DECK)

static func is_generic(id: String) -> bool:
	return id not in act1_ids()

const MIN_COST := 3   # BALANCE §4: every card costs 3..10
const MAX_COST := 10

const REPLACED := ["heal"]                # Panino al Prosciutto replaces Heal (still defined, not in the deck)

## The cards that go in the deck: the test cards + the author's cards (Heal is replaced by Panino).
static func ids() -> Array:
	return (CARDS.keys() + NEW_CARDS.keys() + LAW_CARDS.keys() + HAMMER_CARDS.keys() + FOLLOWER_CARDS.keys()).filter(func(id): return id not in REPLACED)

static func follower_ids() -> Array:
	return FOLLOWER_CARDS.keys()

static func new_ids() -> Array:
	return NEW_CARDS.keys()

static func law_ids() -> Array:
	return LAW_CARDS.keys()

static func hammer_ids() -> Array:
	return HAMMER_CARDS.keys()

static func card(id: String) -> Dictionary:
	for group in [CARDS, NEW_CARDS, LAW_CARDS, FOLLOWER_CARDS]:
		if group.has(id):
			return group[id]
	return HAMMER_CARDS[id]

static func cost(id: String) -> int:
	return card(id).cost

static func target_kind(id: String) -> String:
	return card(id).target

## Map and enemy cards need a spot on the map (drag or aim).
static func needs_target(id: String) -> bool:
	return target_kind(id) in ["map", "enemy"]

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
				return "Drop it on an enemy" if id == "ordine" else "Drop it on a weak enemy (30%)"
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

## Weapon, ability and passive cards need a free slot (and some need the hammer).
static func _slot_refusal(id: String, f: Fighter) -> String:
	var hammer: Hammer = f.get_node_or_null("Hammer")
	if id in FOLLOWER_CARD_IDS and Follower.of(f) != null:
		return "Already has a follower"
	if id in POWER_CARD_IDS:
		var follower := Follower.of(f)
		if follower == null:
			return "Needs a follower"
		if id in follower.powers:
			return "Already has it"
		if id in LITERATE_POWER_IDS and not follower.literate:
			return "Not literate"
	if WEAPON_OF.has(id):
		if WEAPON_OF[id] in f.weapons:
			return "Already equipped"
		if "" not in f.weapons:
			return "All 3 attack slots are full"
	if ABILITY_OF.has(id) and ABILITY_OF[id] not in f.abilities and "" not in f.ability_buttons:
		return "All 4 ability buttons are full"
	match id:
		"lancio_martello":
			if hammer == null:
				return "Needs Martellone"
			if "lancio_martello" in f.abilities:
				return "Already has it"
		"terremoto":
			if hammer == null:
				return "Needs Martellone"
			if hammer.quake:
				return "Already on"
		"richiamo":
			if "richiamo" in f.passives:
				return "Already on"
			if f.passives.size() >= f.passive_slots:
				return "Passive slot full"
	return ""

## Nearest enemy to `pos` that the card can work on, or null.
static func enemy_at(f: Fighter, pos: Vector2, id: String) -> Node2D:
	var best: Node2D = null
	var best_d := PICK_RADIUS
	for e in f.get_tree().get_nodes_in_group("enemies"):
		if not (e is Node2D) or e.is_queued_for_deletion():
			continue
		if id == "ordine" and not e.has_method("freeze"):
			continue
		if id == "sentenza" and not (e is Mob and not e.is_boss and e.can_be_hit() and e.health <= e.max_health * PLACEHOLDER_SENTENZA_HEALTH):
			continue
		var d: float = e.global_position.distance_to(pos)
		if d <= best_d:
			best_d = d
			best = e
	return best

## Calls `method(arg)` on every enemy that has it (Campanella, Sciopero).
static func _all_enemies(f: Fighter, method: String, arg: float) -> void:
	for e in f.get_tree().get_nodes_in_group("enemies"):
		if e.has_method(method):
			e.call(method, arg)

## Applies a card's effect. ctx: {fighter, deck, target: Vector2 (map/enemy cards), enemy (enemy cards), pick (Appello)}
static func apply(id: String, ctx: Dictionary) -> void:
	var f: Fighter = ctx.fighter
	match id:
		"heal", "panino":
			f.heal_full()
		"rage":
			f.add_rage(PLACEHOLDER_RAGE_DAMAGE)
		"shield":
			f.add_shield()
		"greed":
			ctx.deck.draw(PLACEHOLDER_GREED_DRAW)
		"gummy_sword":
			f.equip("weapon", "gummy_sword")
			_equipment_visual(f).queue_redraw()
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
			Follower.of(f).add_power(id)
		"mudino", "stagista":
			var pet := _new_follower(id)
			pet.fighter = f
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
		"martellone":
			if f.equip_weapon("martellone") and not f.has_node("Hammer"):
				var h := Hammer.new()
				h.name = "Hammer"
				f.add_child(h)
		"palline_carta":
			if f.equip_weapon("palline") and not f.has_node("PaperBallGun"):
				var g := PaperBallGun.new()
				g.name = "PaperBallGun"
				f.add_child(g)
		"lancio_martello":
			f.add_ability("lancio_martello")
		"richiamo":
			if f.add_passive("richiamo"):
				f.ability_uses["richiamo"] = PLACEHOLDER_RICHIAMO_USES
		"terremoto":
			f.get_node("Hammer").quake = true

static func _equipment_visual(f: Fighter) -> EquipmentVisual:
	if f.has_node("EquipmentVisual"):
		return f.get_node("EquipmentVisual")
	var v := EquipmentVisual.new()
	v.name = "EquipmentVisual"
	f.add_child(v)
	return v
