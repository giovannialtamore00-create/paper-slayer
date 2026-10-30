extends RefCounted
class_name CardLibrary
## The test cards: data (name, cost, text, colors) and what each one does when played.

const PLACEHOLDER_COST_HEAL := 4
const PLACEHOLDER_COST_RAGE := 3
const PLACEHOLDER_COST_SHIELD := 3
const PLACEHOLDER_COST_GREED := 2
const PLACEHOLDER_COST_GUMMY_SWORD := 3
const PLACEHOLDER_COST_FAST_BOOST := 2
const PLACEHOLDER_COST_PALLA_OMBRA := 5
const PLACEHOLDER_COST_ANATRASPORTELE := 2

const PLACEHOLDER_RAGE_DAMAGE := 1
const PLACEHOLDER_SHIELD_REDUCTION := 1
const PLACEHOLDER_GREED_DRAW := 2
const PLACEHOLDER_BOOTS_SPEED := 60.0     # "+1 speed" = this many px/s

const INK := Color(0.17, 0.29, 0.54)
const GREEN := Color(0.13, 0.62, 0.25)

## target: "none" = plays at once; "map" = needs a spot on the map (drag or aim).
const CARDS := {
	"heal": {"name": "Heal", "cost": PLACEHOLDER_COST_HEAL, "text": "Refill health", "text_color": GREEN, "target": "none"},
	"rage": {"name": "Rage", "cost": PLACEHOLDER_COST_RAGE, "text": "+1 damage", "text_color": INK, "target": "none"},
	"shield": {"name": "Shield", "cost": PLACEHOLDER_COST_SHIELD, "text": "-1 damage from attacks", "text_color": INK, "target": "none"},
	"greed": {"name": "Greed", "cost": PLACEHOLDER_COST_GREED, "text": "Draw 2", "text_color": INK, "target": "none"},
	"gummy_sword": {"name": "Gummy Sword", "cost": PLACEHOLDER_COST_GUMMY_SWORD, "text": "Equip the fighter with a gummy sword", "text_color": INK, "target": "none"},
	"fast_boost": {"name": "Fast Boost", "cost": PLACEHOLDER_COST_FAST_BOOST, "text": "Equip boots: +1 speed", "text_color": INK, "target": "none"},
	"palla_ombra": {"name": "Palla ombra", "cost": PLACEHOLDER_COST_PALLA_OMBRA, "text": "Fighter can shoot it with Triangle, every 10s", "text_color": INK, "target": "none"},
	"anatrasportele": {"name": "Anatrasportele", "cost": PLACEHOLDER_COST_ANATRASPORTELE, "text": "Drag onto the map: the fighter teleports there", "text_color": INK, "target": "map"},
}

## Author's cards (PAPER_SLAYER_CARDS.md), in the deck with the test cards. F4 / --showcase puts them in hand.
const PLACEHOLDER_COST_MUDINO := 4
const PLACEHOLDER_COST_DEVASTAZIONE := 5
const PLACEHOLDER_COST_RILASSAMENTO := 3
const PLACEHOLDER_COST_PIOGGIA_GRAFFETTE := 6
const PLACEHOLDER_COST_ROTOLATA := 2

const NEW_CARDS := {
	"mudino": {"name": "Mudino", "cost": PLACEHOLDER_COST_MUDINO, "text": "Summons a pet that follows the fighter", "text_color": INK, "target": "none"},
	"devastazione": {"name": "Devastazione", "cost": PLACEHOLDER_COST_DEVASTAZIONE, "text": "15 s: hits pierce the area and cost no mana", "text_color": INK, "target": "none"},
	"rilassamento": {"name": "Rilassamento", "cost": PLACEHOLDER_COST_RILASSAMENTO, "text": "Fighter standing still: +1 mana per second", "text_color": INK, "target": "none"},
	"pioggia_graffette": {"name": "Pioggia graffette", "cost": PLACEHOLDER_COST_PIOGGIA_GRAFFETTE, "text": "Paper clips impale all enemies: 100 damage each", "text_color": INK, "target": "none"},
	"rotolata": {"name": "Rotolata", "cost": PLACEHOLDER_COST_ROTOLATA, "text": "Fighter can roll: dash under obstacles, hurts enemies", "text_color": INK, "target": "none"},
}

const PLACEHOLDER_MAX_PETS := 3

## The cards that go in the deck: the 8 test cards + the author's cards.
static func ids() -> Array:
	return CARDS.keys() + NEW_CARDS.keys()

static func new_ids() -> Array:
	return NEW_CARDS.keys()

static func card(id: String) -> Dictionary:
	return CARDS[id] if CARDS.has(id) else NEW_CARDS[id]

static func cost(id: String) -> int:
	return card(id).cost

static func needs_target(id: String) -> bool:
	return card(id).target == "map"

## Applies a card's effect. ctx: {fighter: Fighter, deck: Deck, target: Vector2 (map cards only)}
static func apply(id: String, ctx: Dictionary) -> void:
	var f: Fighter = ctx.fighter
	match id:
		"heal":
			f.heal_full()
		"rage":
			f.attack_damage += PLACEHOLDER_RAGE_DAMAGE
		"shield":
			f.damage_reduction += PLACEHOLDER_SHIELD_REDUCTION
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
		"palla_ombra":
			f.add_ability("palla_ombra")
			if not f.has_node("PallaOmbra"):
				var p := PallaOmbra.new()
				p.name = "PallaOmbra"
				f.add_child(p)
		"anatrasportele":
			f.teleport_to(ctx.target)
		"mudino":
			var pets := f.get_parent().get_children().filter(func(n): return n is Mudino)
			if pets.size() < PLACEHOLDER_MAX_PETS:
				var pet := Mudino.new()
				pet.fighter = f
				pet.position = f.global_position - f.facing * Mudino.PLACEHOLDER_FOLLOW_GAP
				f.get_parent().add_child(pet)
		"devastazione", "rilassamento":
			TimedEffect.start(f, id)
		"pioggia_graffette":
			PaperClipRain.drop_on_screen(f)
		"rotolata":
			f.add_ability("rotolata")
			if not f.has_node("Rotolata"):
				var r := Rotolata.new()
				r.name = "Rotolata"
				f.add_child(r)

static func _equipment_visual(f: Fighter) -> EquipmentVisual:
	if f.has_node("EquipmentVisual"):
		return f.get_node("EquipmentVisual")
	var v := EquipmentVisual.new()
	v.name = "EquipmentVisual"
	f.add_child(v)
	return v
