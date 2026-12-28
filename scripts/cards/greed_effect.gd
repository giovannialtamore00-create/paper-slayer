extends Node
class_name GreedEffect
## Greed: once played it stays on. A kill of the fighter's draws a free card (lost if the hand is full), at most once
## per cooldown. Playing Greed again is one more level: a shorter cooldown, up to MAX_LEVEL (the level is
## Fighter.card_levels["greed"]). Drawn by BoostFx: one coin per level around her, faded while cooling down.

const NODE_NAME := "Effect_greed"
const PLACEHOLDER_COOLDOWN := 10.0      # s between two draws at level 1
const PLACEHOLDER_COOLDOWN_STEP := 2.0  # s less per level above 1
const MAX_LEVEL := 5

var deck                                # the run's Deck (untyped: tests compile card scripts without autoloads)
var cooldown_left := 0.0

static func start(f: Fighter, cards) -> GreedEffect:
	var e: GreedEffect = f.get_node_or_null(NODE_NAME)
	if e == null:
		e = GreedEffect.new()
		e.name = NODE_NAME
		f.add_child(e)
		f.killed.connect(e._on_kill)
	e.deck = cards
	return e

func cooldown() -> float:
	var level: int = clampi((get_parent() as Fighter).card_level("greed"), 1, MAX_LEVEL)
	return PLACEHOLDER_COOLDOWN - PLACEHOLDER_COOLDOWN_STEP * (level - 1)

func _on_kill(_enemy: Node) -> void:
	var f := get_parent() as Fighter
	if f.dead or cooldown_left > 0.0:
		return
	cooldown_left = cooldown()
	deck.draw(1)                        # a full hand takes nothing: the draw is wasted

func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
