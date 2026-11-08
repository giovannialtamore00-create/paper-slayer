extends RefCounted
class_name Damage
## Damage categories (PAPER_SLAYER_BALANCE.md §1). Every attack's damage is one of these.

const SCRATCH := 1   # big area attacks, swarms, flurries. Shield negates it fully
const SMALL := 2     # quick attacks, weak mobs, area attacks, damage over time
const MEDIUM := 3    # the most common hit
const HARD := 4      # strong attacks
const HEAVY := 5     # specific mobs and bosses only (5 or more)

## Category name of an amount ("Heavy" for 5 and up, "" if it is no category).
static func category(amount: int) -> String:
	match amount:
		SCRATCH: return "Scratch"
		SMALL: return "Small"
		MEDIUM: return "Medium"
		HARD: return "Hard"
	return "Heavy" if amount >= HEAVY else ""
