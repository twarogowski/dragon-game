class_name Taming
extends Node
## Zaufanie smoka. Nieufny smok nie pozwala wsiąść, dopóki nie dostanie ryb.

signal changed
signal tamed
signal scared

## Ile ryb trzeba, żeby smok zaufał jeźdźcowi.
@export_range(0, 20) var fish_needed: int = 3
@export_range(0, 200) var xp_per_fish: int = 10
## Bieg bliżej niż tyle metrów płoszy nieufnego smoka.
@export_range(1, 30) var scare_distance: float = 7.0
@export_range(0.5, 20) var scare_time: float = 3.0

var trust: int = 0
var fear: float = 0.0  # ile sekund smok jeszcze się boi


func _physics_process(delta: float) -> void:
	if fear > 0.0:
		fear = maxf(fear - delta, 0.0)
		if fear == 0.0:
			changed.emit()


func is_tame() -> bool:
	return trust >= fish_needed


func is_scared() -> bool:
	return fear > 0.0


## Karmi smoka jedną rybą. Zwraca false, gdy smok jej nie przyjął.
func feed(profile: PlayerProfile) -> bool:
	if is_tame() or is_scared() or profile.fish <= 0:
		return false
	profile.fish -= 1
	trust += 1
	profile.gain_xp(xp_per_fish)
	changed.emit()
	if is_tame():
		tamed.emit()
	return true


## Od razu oswaja smoka, np. po wczytaniu gry.
func tame_now() -> void:
	trust = fish_needed
	fear = 0.0
	changed.emit()


func scare() -> void:
	if is_tame():
		return
	var was_calm := not is_scared()
	fear = scare_time
	if was_calm:
		scared.emit()
		changed.emit()
