class_name GrowthRules
extends Resource
## Tempo rozwoju. Zmieniaj w pliku resources/rpg/growth_rules.tres.

@export_range(2, 100) var max_level: int = 10
## Doświadczenie potrzebne do przejścia z poziomu 1 na 2.
@export_range(1, 1000) var first_level_xp: int = 60
## O tyle więcej potrzeba na każdy następny poziom.
@export_range(0, 1000) var extra_xp_per_level: int = 40
@export_range(1, 10) var points_per_level: int = 2
@export_range(1, 20) var max_attribute: int = 10


func xp_to_next(level: int) -> int:
	return first_level_xp + extra_xp_per_level * (level - 1)
