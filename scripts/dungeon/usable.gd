class_name Usable
extends Node3D
## Rzecz, przy której gracz naciska klawisz czynności, np. brama albo wyjście z lochu.

@export_range(0.5, 10) var reach: float = 3.0


func _enter_tree() -> void:
	add_to_group("usable")


## Najbliższa rzecz, z którą jeździec może coś zrobić, albo null.
static func nearest(rider: Rider) -> Usable:
	if rider.mount or rider.sailor.boat or rider.carrier or rider.fighter.is_down:
		return null
	var best: Usable = null
	var best_gap := INF
	for thing: Usable in rider.get_tree().get_nodes_in_group("usable"):
		var gap := thing.global_position.distance_to(rider.global_position)
		if gap < thing.reach and gap < best_gap and thing.prompt_for(rider) != "":
			best_gap = gap
			best = thing
	return best


## Co widać na ekranie gracza; pusty tekst, gdy nic tu nie zrobi.
func prompt_for(_rider: Rider) -> String:
	return ""


func can_use(_rider: Rider) -> bool:
	return true


func use(_rider: Rider) -> void:
	pass


## Czy wszyscy grający stoją blisko, bez smoków.
func is_party_here(room: float) -> bool:
	return get_tree().get_nodes_in_group("rider").all(
		func(rider: Rider) -> bool:
			if not rider.playing:
				return true
			if rider.mount or rider.fighter.is_down:
				return false
			return rider.global_position.distance_to(global_position) < room
	)
