class_name SkyRescue
extends Node
## Pilnuje graczy na powietrznym mieście albo podniebnej wyspie: wita ich, a gdy ktoś spadnie,
## wysyła jego smoka. Rodzic ma metody carries, ground_at i discover.

## Gracz wszedł na miasto; ponownie dopiero, gdy z niego zejdzie.
signal boarded(rider: Rider)
## Gracz spadał i jest już bezpieczny; by_dragon mówi, czy złapał go smok.
signal rescued(rider: Rider, by_dragon: bool)

const CATCH_AFTER := 7.0  # tyle metrów gracz spada, zanim rusza po niego smok
const CARRY_AFTER := 20.0  # tyle, gdy smoka nie ma i pomaga wiatr
const DEPTH := 25.0  # niżej niż tyle pod rynkiem nie ma już miasta
const EDGE := 1.6  # tak daleko od brzegu wiatr odkłada gracza


## Co wiemy o graczu, który jest albo przed chwilą był na mieście.
class Guest:
	var spot: Vector3  # ostatnie bezpieczne miejsce, względem miasta
	var floor_height: float


var _guests: Dictionary[Rider, Guest] = {}

@onready var _city: Node3D = get_parent()


func _physics_process(_delta: float) -> void:
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.playing and not rider.fighter.is_underground() and rider.sailor.boat == null:
			_watch(rider)
		else:
			_guests.erase(rider)


## Czy gracz stoi na mieście albo właśnie z niego spada.
func is_guest(rider: Rider) -> bool:
	return _guests.has(rider)


## Gracz odszedł z miasta przez portal, więc nikt go nie musi łapać.
func forget(rider: Rider) -> void:
	_guests.erase(rider)


func _watch(rider: Rider) -> void:
	if rider.carrier:  # trzyma się liny albo jedzie koszem
		return
	var body: CharacterBody3D = rider.mount if rider.mount else rider
	var here := rider.global_position
	if body.is_on_floor():
		if not _city.carries(body.global_position):
			# Kto stoi samym brzegiem stopy na krawędzi, nadal jest w mieście.
			if here.y < _city.global_position.y - DEPTH:
				_guests.erase(rider)
			return
		if not _guests.has(rider):
			_guests[rider] = Guest.new()
			_guests[rider].spot = body.global_position - _city.global_position
			_city.discover()
			boarded.emit(rider)
		var guest := _guests[rider]
		guest.floor_height = here.y - _city.global_position.y
		if _city.ground_at(here, EDGE) > -INF:
			guest.spot = body.global_position - _city.global_position
	elif rider.mount:
		if rider.mount.is_flying():
			_guests.erase(rider)
	elif _guests.has(rider) and not rider.dragon.autopilot.is_catching:
		_help(rider, _guests[rider])


func _help(rider: Rider, guest: Guest) -> void:
	var here := rider.global_position
	var ground: float = _city.ground_at(here)
	if ground > -INF and ground < here.y + 1.0:
		return  # spada na niższą platformę
	var fallen := guest.floor_height - (here.y - _city.global_position.y)
	if fallen > CATCH_AFTER and _can_catch(rider):
		rider.dragon.autopilot.catch(rider, _city)
		await rider.dragon.autopilot.caught
		rescued.emit(rider, true)
	elif fallen > CARRY_AFTER:
		rider.global_position = _city.global_position + guest.spot + Vector3.UP * 0.5
		rider.velocity = Vector3.ZERO
		rider.reset_physics_interpolation()
		rescued.emit(rider, false)


func _can_catch(rider: Rider) -> bool:
	var dragon := rider.dragon
	return dragon != null and dragon.pilot == null and dragon.taming.is_tame()
