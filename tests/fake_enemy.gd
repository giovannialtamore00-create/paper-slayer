extends Node2D
## Test-only target in group "enemies".

var hits := 0
var damage_taken := 0.0

func _ready() -> void:
	add_to_group("enemies")

func take_damage(amount: float) -> void:
	hits += 1
	damage_taken += amount
