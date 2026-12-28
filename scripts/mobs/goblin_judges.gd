extends Mob
class_name GoblinJudges
## Law: 3 goblins under one judge's coat. Shuffles closer, the middle goblin pops out of the coat
## and fires the shouted word: a projectile that pushes the fighter back. "OBJECTION!"

const PLACEHOLDER_WINDUP := 0.35          # s the wound-up pose is held before it attacks
const PLACEHOLDER_HEALTH := 8
const PLACEHOLDER_SPEED := 70.0
const PLACEHOLDER_KEEP_DISTANCE := 200.0
const PLACEHOLDER_SHOT_SPEED := 300.0
const PLACEHOLDER_SHOT_DAMAGE := Damage.SCRATCH
const PLACEHOLDER_SHOT_PUSH := 520.0       # knockback speed given to the fighter
const SHOT_FROM := Vector2(51.5, -38)      # mouth of the middle goblin, baked sketch px from the feet

func _init() -> void:
	super()
	mob_id = "goblin_judges"
	max_health = PLACEHOLDER_HEALTH
	speed = PLACEHOLDER_SPEED
	keep_distance = PLACEHOLDER_KEEP_DISTANCE
	walk_until = 1.04                       # sketch: sways forward 0-26 %
	idle_range = Vector2(0.0, 1.0)
	art_scale = 0.62
	bubble_text = "OBJECTION!"
	bubble_at = 1.32                        # sketch: bubble pops at 33 %
	events = {"shoot": 1.36}                # sketch: the word flies at 34 %
	windups = {1.24: PLACEHOLDER_WINDUP}       # goblin popped out

func _on_event(e: String) -> void:
	if e == "shoot" and target and not target.dead:
		shoot("objection_shot", art_point(SHOT_FROM), PLACEHOLDER_SHOT_SPEED, PLACEHOLDER_SHOT_DAMAGE, PLACEHOLDER_SHOT_PUSH, 0.0, 0.0, 0.8)
