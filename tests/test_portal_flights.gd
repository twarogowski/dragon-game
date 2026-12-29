extends TestCase
## Przeloty przez portale: każda para miejsc i kilka wylosowanych światów.

var main: Node
var rider: Rider
var network: PortalNetwork
var trips: Array[Portal] = []  # dokąd kolejno trafił ktoś, kto przeszedł


func _start(path: String = "", number: int = 0) -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.save_path = path
	main.world_seed = number
	tree.root.add_child(main)
	rider = main.get_node("World/Rider1")
	rider.dragon.is_look_chosen = true
	network = PortalNetwork.of(tree)
	trips.clear()
	network.travelled.connect(func(_w: Rider, _from: Portal, to: Portal) -> void: trips.append(to))
	await steps(3)


func _stop() -> void:
	set_key(KEY_W, false)
	set_key(KEY_E, false)
	main.free()
	await tree.process_frame


func _open_all() -> void:
	for portal in network.portals:
		portal.open_now()


## Sadza gracza na lecącym smoku tyle metrów przed kręgiem (ujemne: za nim), przodem do niego.
func _fly_at(portal: Portal, far: float, side: float = 0.0) -> void:
	rider.dragon.taming.tame_now()
	if rider.mount == null:
		rider.mount_up()
	var middle := Vector3(side, Portal.HUB - 1.0, 0)
	var from := portal.to_global(middle + Vector3.FORWARD * far)
	rider.dragon.start_flying_at(from, portal.to_global(middle))


## Leci prosto przed siebie i sprawdza, czy po drugiej stronie niczego nie zaczepił.
func _check_flight(from: Portal, to: Portal, far: float) -> void:
	var title := "%s -> %s (%d m)" % [from.style.id, to.style.id, int(far)]
	from.point_at(to)
	_fly_at(from, far)
	var count := trips.size()
	for i in 90:
		await steps(1)
		if trips.size() > count:
			break
	if trips.size() == count:
		check(false, "%s: nie przeleciał" % title)
		return
	check(trips[-1] == to, "%s: trafił do %s" % [title, trips[-1].style.id])
	var dragon := rider.dragon
	var ahead := -dragon.global_basis.z
	check(ahead.dot(-to.global_basis.z) > 0.99, "%s: nie wyleciał przodem" % title)
	check(dragon.speed > dragon.flight.cruise_speed * 0.8, "%s: stracił prędkość" % title)
	var start := to.to_local(dragon.global_position).z
	for i in 110:
		await steps(1)
		if dragon.is_on_wall() or not dragon.is_flying():
			check(
				false, "%s: zaczepił %.0f m za kręgiem" % [title, -to.to_local(dragon.position).z]
			)
			return
	check(start - to.to_local(dragon.global_position).z > 20.0, "%s: utknął" % title)
	check(trips.size() == count + 1, "%s: przeniosło go drugi raz" % title)


func test_dragon_flies_between_all_pairs() -> void:
	await _start()
	_open_all()
	for from in network.portals:
		for to in network.portals:
			if from != to:
				var is_behind := network.portals.find(to) % 2 == 1
				await _check_flight(from, to, -14.0 if is_behind and from.style.has_sill else 14.0)
	await _stop()


func test_dragon_flies_out_safely_in_seeded_worlds() -> void:
	for number: int in [7, 42, 2024]:
		await _start("", number)
		_open_all()
		check(
			network.portals.size() == 7, "świat %d: portali %d" % [number, network.portals.size()]
		)
		for i in network.portals.size():
			await _check_flight(network.portals[i - 1], network.portals[i], 14.0)
		await _stop()
