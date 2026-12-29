extends TestCase
## Duże statki: trasy w każdym świecie, pokład, załogi i wchodzenie na statek.

const MAIN: PackedScene = preload("res://scenes/main.tscn")

var main: Node
var fleet: Fleet
var sea: Sea
var rider: Rider


func _start(number: int = 0) -> void:
	main = MAIN.instantiate()
	main.world_seed = number
	tree.root.add_child(main)
	for id in [1, 2]:
		(main.get_node("World/Rider%d" % id) as Rider).dragon.is_look_chosen = true
	fleet = main.get_node("World/Fleet")
	sea = Sea.of(tree)
	rider = main.get_node("World/Rider1")
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


func test_every_world_has_five_ships_with_deep_routes() -> void:
	for number: int in [0, 1, 7, 42, 2024, 31337]:
		await _start(number)
		check(fleet.ships.size() == 5, "świat %d: statków %d" % [number, fleet.ships.size()])
		for ship in fleet.ships:
			var title := "świat %d, %s" % [number, ship.kind.title]
			for i in ship.stops.size():
				var here := ship.stops[i]
				var next := ship.stops[(i + 1) % ship.stops.size()]
				var way := fleet.chart.way(here, next)
				check(not way.is_empty(), "%s: brak drogi z punktu %d" % [title, i])
				for point in way:
					for k in 21:
						var spot := here.lerp(point, k / 20.0)
						check(sea.depth(spot) > 2.0, "%s: mielizna %s" % [title, spot])
					here = point
				if not failures.is_empty():
					break
		await _stop()
		if not failures.is_empty():
			break


func test_ships_sail_without_running_aground() -> void:
	await _start()
	var travelled: Dictionary[Ship, float] = {}
	for i in 900:
		for ship in fleet.ships:
			var before := ship.global_position
			ship.rest = minf(ship.rest, 0.5)
			for k in 10:  # przyspieszony rejs: 150 sekund w 15
				ship._physics_process(1.0 / 60.0)
			travelled[ship] = travelled.get(ship, 0.0) + before.distance_to(ship.global_position)
			check(sea.depth(ship.global_position) > 2.0, "%s na mieliźnie" % ship.kind.title)
			if ship.kind.id == &"longship":
				check(_floe_gap(ship) > ship.kind.half_width, "drakkar wpada na krę")
			for other in fleet.ships:
				if other != ship:
					var gap := other.global_position.distance_to(ship.global_position)
					var room := other.kind.half_width + ship.kind.half_width
					check(gap > room, "%s wpada na %s" % [ship.kind.title, other.kind.title])
		if i % 10 == 0:
			await steps(1)
		if not failures.is_empty():
			break
	for ship in travelled:
		check(travelled[ship] > 300.0, "%s: %.0f m" % [ship.kind.title, travelled[ship]])
	await _stop()


func test_deck_carries_rider_and_crew_stands_on_it() -> void:
	await _start()
	_tame_pirates()
	for ship in fleet.ships:
		var title := ship.kind.title
		ship.rest = 0.0
		var post := ship.kind.crew[0]
		rider.global_position = ship.global_position + Vector3.UP * 60.0  # schodzi z poprzedniego
		await steps(3)
		rider.global_position = ship.to_global(post.spot + Vector3(0.8, 0.05, 0))
		rider.velocity = Vector3.ZERO
		await steps(90)
		check(rider.is_on_floor(), "%s: gracz nie stoi na pokładzie" % title)
		check(rider in ship.guests, "%s: statek nie widzi gościa" % title)
		var before := ship.to_local(rider.global_position)
		var from := ship.global_position
		await steps(600)
		var slid := ship.to_local(rider.global_position).distance_to(before)
		check(slid < 0.7, "%s: gracz zsunął się o %.2f m" % [title, slid])
		check(from.distance_to(ship.global_position) > 5.0, "%s: stoi w miejscu" % title)
		check(not rider.sailor.is_swimming, "%s: gracz pływa na pokładzie" % title)
		for mate in ship.crew.mates:
			var gap := _deck_gap(ship, mate.global_position)
			check(absf(gap) < 0.25, "%s: %s wisi o %.2f m" % [title, mate.name, gap])
	await _stop()


## O ile stopy są nad pokładem.
func _deck_gap(ship: Ship, point: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP, point + Vector3.DOWN * 3.0, 1)
	ray.exclude = [rider.get_rid()]
	var hit := ship.get_world_3d().direct_space_state.intersect_ray(ray)
	return point.y - hit.position.y if hit else INF


func test_climbing_from_boat_with_the_key() -> void:
	await _start()
	_tame_pirates()
	for ship in fleet.ships:
		var boat: Boat = main.get_node("World/DockIslandRow")
		rider.sailor.abandon()
		rider.sailor.board(boat)
		var side := ship.kind.half_width + 1.6
		boat.global_position = ship.to_global(Vector3(side, 0, 1.0))
		boat.global_rotation.y = ship.global_rotation.y
		await steps(20)
		check(rider.sailor.ship_nearby() == ship, "%s: nie widać statku" % ship.kind.title)
		set_key(KEY_E, true)
		await steps(2)
		set_key(KEY_E, false)
		await steps(60)
		check(rider.sailor.boat == null, "%s: nadal w łódce" % ship.kind.title)
		check(rider in ship.guests, "%s: gracz nie wszedł na pokład" % ship.kind.title)
		check(rider.is_on_floor(), "%s: gracz nie stoi" % ship.kind.title)
	await _stop()


func test_called_dragon_picks_rider_up_from_the_deck() -> void:
	await _start()
	_tame_pirates()
	rider.dragon.taming.tame_now()
	for ship in fleet.ships:
		var place := ship.ladder_place(ship.to_global(Vector3(5, 0, 0)))
		check(place != Vector3.INF, "%s: brak miejsca przy burcie" % ship.kind.title)
		rider.global_position = place
		await steps(30)
		rider.call_dragon()
		await steps(150)
		check(rider.mount == rider.dragon, "%s: smok nie zabrał gracza" % ship.kind.title)
		if rider.mount == null:
			break
		var gap := rider.global_position.distance_to(ship.global_position)
		check(rider.dragon.is_flying() and gap > 15.0, "%s: smok utknął" % ship.kind.title)
		rider.dragon.pilot = null
		rider.mount = null
		(rider.get_node("Shape") as CollisionShape3D).disabled = false
		rider.dragon.global_position += Vector3(0, 60, 80)
		await steps(2)
	await _stop()


func test_dragon_rests_on_big_ships() -> void:
	await _start()
	var dragon := rider.dragon
	for id: StringName in [&"merchant", &"pirate"]:
		var ship := fleet.find(id)
		ship.rest = 0.0
		var spot := Vector3(0, 3.7, 6.6) if id == &"merchant" else Vector3(1.6, 4.0, 9.4)
		rider.global_position = ship.global_position + Vector3(20, 90, 0)
		dragon.global_position = ship.global_position + Vector3.UP * 60.0
		dragon.velocity = Vector3.ZERO
		await steps(3)
		dragon.global_position = ship.to_global(spot)
		dragon.global_rotation = Vector3(0, ship.global_rotation.y, 0)
		dragon.velocity = Vector3.ZERO
		await steps(100)
		rider.global_position = ship.global_position + Vector3(20, 90, 0)
		await steps(300)
		check(ship.carries(dragon.global_position), "%s: smok spadł" % ship.kind.title)
		check(dragon.is_on_floor(), "%s: smok nie stoi na pokładzie" % ship.kind.title)
	await _stop()


func test_open_sea_swimmer_gets_back_to_shore() -> void:
	await _start()
	rider.global_position = Vector3(330, 0, -160)  # między trzema wyspami
	await steps(120)
	check(rider.sailor.is_swimming, "gracz nie pływa")
	check(not rider.sailor.is_carried, "prąd porywa od razu")
	var seconds := 0
	while seconds < 70 and rider.sailor.is_swimming:
		await steps(60)
		seconds += 1
	check(not rider.sailor.is_swimming, "po %d s gracz nadal jest na morzu" % seconds)
	await _stop()


func test_crew_talks_and_sleeps_when_nobody_is_near() -> void:
	await _start()
	var ship := fleet.find(&"merchant")
	await steps(5)
	for other in fleet.ships:
		var far := rider.global_position.distance_to(other.global_position) > Ship.LIVELY + 20.0
		if far:
			check(not other.crew.can_process(), "%s nie śpi" % other.kind.title)
	rider.global_position = ship.to_global(Vector3(0, 2.2, 1.5))
	var heard := false
	for i in 120:
		await steps(1)
		heard = heard or ship.crew.mates.any(func(m: ShipMate) -> bool: return m.speech != "")
	check(heard, "załoga nie wita gościa")
	check(rider.shop_nearby() == ship.crew.trader or ship.crew.trader != null, "brak kupca")
	await _stop()


func test_ships_stay_within_triangle_budget() -> void:
	for kind in Fleet.kinds():
		var view: Node3D = kind.model.instantiate()
		var total := 0
		for part: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
			for i in part.mesh.get_surface_count():
				total += part.mesh.surface_get_array_index_len(i) / 3
		check(total <= 6100, "%s ma %d trójkątów" % [kind.title, total])
		check(kind.crew.size() <= 5, "%s: za duża załoga" % kind.title)
		view.free()


func _floe_gap(ship: Ship) -> float:
	var isle: Island = main.get_node("World/IceIsland")
	var best := INF
	for floe in isle.icebergs:
		var spot := isle.global_position + Vector3(floe.x, 0, floe.z)
		best = minf(best, (ship.global_position * Vector3(1, 0, 1)).distance_to(spot) - floe.y)
	return best


## Piraci w tym teście nikogo nie gonią i nikogo nie wyrzucają.
func _tame_pirates() -> void:
	fleet.find(&"pirate").raid.process_mode = Node.PROCESS_MODE_DISABLED
	fleet.find(&"pirate").raid = null
