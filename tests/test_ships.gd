extends TestCase
## Duże statki: trasy w każdym świecie i pływanie bez wpadania na mielizny.

const MAIN: PackedScene = preload("res://scenes/main.tscn")

var main: Node
var fleet: Fleet
var sea: Sea


func _start(number: int = 0) -> void:
	main = MAIN.instantiate()
	main.world_seed = number
	tree.root.add_child(main)
	for id in [1, 2]:
		(main.get_node("World/Rider%d" % id) as Rider).dragon.is_look_chosen = true
	fleet = main.get_node("World/Fleet")
	sea = Sea.of(tree)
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


func _floe_gap(ship: Ship) -> float:
	var isle: Island = main.get_node("World/IceIsland")
	var best := INF
	for floe in isle.icebergs:
		var spot := isle.global_position + Vector3(floe.x, 0, floe.z)
		best = minf(best, (ship.global_position * Vector3(1, 0, 1)).distance_to(spot) - floe.y)
	return best
