extends TestCase

var main: Node
var rider: Rider


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	await steps(3)
	rider = main.get_node("World/Rider1")


func _stop() -> void:
	main.free()
	await tree.process_frame


func _herd(title: String) -> Wildlife:
	return main.get_node("World/" + title)


## Stawia jeźdźca obok zwierzęcia, na ziemi.
func _stand_by(wild: Wildlife, animal: Dictionary, gap: float) -> void:
	for i in 16:
		var way := Vector3(cos(i * TAU / 16), 0, sin(i * TAU / 16)) * gap
		var spot: Vector3 = animal.view.global_position + way
		if wild._fits(spot):
			spot.y = wild.island.height_at(spot) + 0.3
			rider.global_position = spot
			rider.velocity = Vector3.ZERO
			return
	check(false, "brak miejsca obok zwierzęcia")


func test_every_new_herd_lives_on_its_island() -> void:
	await _start()
	for title: String in ["Wolves", "SnowWolves", "BrownBears", "Foxes", "ArcticFoxes"]:
		var wild := _herd(title)
		check(wild.animals.size() == wild.count, "%s: %d sztuk" % [title, wild.animals.size()])
		for animal in wild.animals:
			check(wild._fits(animal.view.global_position), "%s stoi w złym miejscu" % title)
			check(animal.limbs.size() == 4, "%s ma %d nogi" % [title, animal.limbs.size()])
	await _stop()


func test_wolves_live_in_packs() -> void:
	await _start()
	var wolves := _herd("Wolves")
	for animal in wolves.animals:
		var leader := wolves.animals[int(animal.index) / wolves.group_size * wolves.group_size]
		check(animal.home.distance_to(leader.home) < 15.0, "wilk mieszka daleko od stada")
	await _stop()


func test_wolf_growls_before_it_knocks_rider_down() -> void:
	await _start()
	var wolves: Hunters = _herd("Wolves")
	var hits: Array[bool] = []
	rider.was_hit.connect(func(stolen: bool) -> void: hits.append(stolen))
	_stand_by(wolves, wolves.animals[0], 7.0)
	rider.profile.fish = 2
	await steps(10)
	check(wolves.speech == wolves.growl, "wilk nie ostrzega")
	await steps(int(wolves.warning_time * 60) - 20)
	check(hits.is_empty(), "wilk zaatakował bez ostrzeżenia")
	await steps(300)
	check(hits.size() == 1, "trafień: %d" % hits.size())
	check(rider.profile.fish == 2, "wilk zabrał rybę")
	check(wolves.animals[0].calm > 0.0, "stado nie odpoczywa po ataku")
	await _stop()


func test_wolves_run_away_from_dragon() -> void:
	await _start()
	var wolves: Hunters = _herd("Wolves")
	var wolf := wolves.animals[0]
	_stand_by(wolves, wolf, 7.0)
	rider.dragon.global_position = rider.global_position + Vector3.UP
	var before: float = wolf.view.global_position.distance_to(rider.dragon.global_position)
	var hits: Array[bool] = []
	rider.was_hit.connect(func(stolen: bool) -> void: hits.append(stolen))
	await steps(240)
	var after: float = wolf.view.global_position.distance_to(rider.dragon.global_position)
	check(after > before + 3.0, "wilk nie ucieka: %s -> %s" % [before, after])
	check(hits.is_empty(), "wilk atakuje mimo smoka")
	await _stop()


func test_hunters_give_up_far_from_home() -> void:
	await _start()
	var bears: Hunters = _herd("BrownBears")
	var bear := bears.animals[0]
	_stand_by(bears, bear, 5.0)
	await steps(5)
	check(bear.anger > 0.0, "niedźwiedź nie zauważył jeźdźca")
	rider.global_position = bear.home + Vector3(bears.leash + 5.0, 30, 0)
	await steps(2)
	check(bear.anger == 0.0, "niedźwiedź goni za daleko")
	await _stop()


func test_fox_runs_away_from_rider() -> void:
	await _start()
	var foxes := _herd("Foxes")
	var fox := foxes.animals[0]
	_stand_by(foxes, fox, 6.0)
	await steps(150)
	var gap: float = fox.view.global_position.distance_to(rider.global_position)
	check(gap > 9.0, "lis jest tylko %s m od jeźdźca" % gap)
	await _stop()


func test_wolves_howl_at_night() -> void:
	await _start()
	var wolves: Hunters = _herd("Wolves")
	_stand_by(wolves, wolves.animals[0], 30.0)
	(main.get_node("World/DayCycle") as DayCycle).hour = 0.0
	var heard := false
	for i in 1200:
		await steps(1)
		heard = heard or wolves.speech == wolves.howl
	check(heard, "wilki nie wyją w nocy")
	await _stop()


func test_birds_never_fly_into_the_ground() -> void:
	await _start()
	var titles := ["Eagles", "SeaEagles", "Songbirds", "Geese", "IceGeese", "VolcanoGeese"]
	for title: String in titles:
		var wild := _herd(title)
		check(wild.animals.size() == wild.count, "%s: %d sztuk" % [title, wild.animals.size()])
		for moment in 120:
			wild._time = moment * 1.7
			for animal in wild.animals:
				wild._fly(animal)
				var place: Vector3 = animal.view.global_position
				var room := place.y - wild.island.height_at(place)
				if room < 2.0:
					check(false, "%s leci %s m nad ziemią" % [title, room])
					break
	await _stop()


func test_geese_fly_in_a_v() -> void:
	await _start()
	var geese := _herd("Geese")
	geese._fly(geese.animals[0])
	var leader: Node3D = geese.animals[0].view
	for animal in geese.animals.slice(1):
		geese._fly(animal)
		var local: Vector3 = (
			leader.global_basis.inverse() * (animal.view.global_position - leader.global_position)
		)
		check(local.z > 0.5, "gęś %d wyprzedza przewodniczkę" % animal.index)
		check(absf(local.x) > 0.5, "gęś %d nie leci z boku" % animal.index)
	await _stop()
