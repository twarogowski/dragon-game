extends TestCase
## Portale: miejsca, budzenie, przechodzenie pieszo i w locie, zapis.

const MAIN: PackedScene = preload("res://scenes/main.tscn")
const PATH := "user://test-portale.json"

var main: Node
var rider: Rider
var network: PortalNetwork
var trips: Array[Portal] = []  # dokąd kolejno trafił ktoś, kto przeszedł


func _start(path: String = "", number: int = 0) -> void:
	main = MAIN.instantiate()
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


func _walk_at(portal: Portal, far: float) -> void:
	if rider.mount:
		rider.dismount()
	rider.global_position = portal.to_global(Vector3(0, 0.6, -far))
	if portal.style.has_sill:
		var isle := _isle_at(rider.global_position)
		rider.global_position.y = maxf(
			rider.global_position.y, isle.height_at(rider.global_position) + 0.3
		)
	rider.rotation.y = portal.global_rotation.y + (PI if far > 0.0 else 0.0)
	rider.velocity = Vector3.ZERO


func _isle_at(point: Vector3) -> Island:
	for isle: Island in tree.get_nodes_in_group("island"):
		if isle.contains(point):
			return isle
	return null


func test_rider_walks_through_every_portal() -> void:
	await _start()
	_open_all()
	var friend: Rider = main.get_node("World/Rider2")
	var friend_place := friend.global_position
	var dragon_place := rider.dragon.global_position
	for i in network.portals.size():
		var from := network.portals[i - 1]
		var to := network.portals[i]
		var title := "%s -> %s" % [from.style.id, to.style.id]
		from.point_at(to)
		_walk_at(from, 6.0 if not from.style.has_sill else 9.0)
		set_key(KEY_W, true)
		for step in 300:
			await steps(1)
			if trips.size() > i:
				break
		set_key(KEY_W, false)
		if trips.size() <= i:
			check(false, "%s: nie przeszedł, stoi %s" % [title, from.to_local(rider.position)])
			trips.append(to)
			continue
		await steps(60)
		var spot := to.to_local(rider.global_position)
		check(rider.is_on_floor(), "%s: nie stoi na ziemi" % title)
		check(spot.z < -2.0 and spot.z > -12.0, "%s: stoi w złym miejscu %s" % [title, spot])
		check(rider.mount == null and trips.size() == i + 1, "%s: coś go zabrało" % title)
	check(friend.global_position.distance_to(friend_place) < 2.0, "przeniosło też kolegę")
	check(rider.dragon.global_position.distance_to(dragon_place) < 8.0, "przeniosło też smoka")
	await _stop()


func test_portals_wake_up_near_players() -> void:
	await _start()
	var quests: QuestLog = main.get_node("Quests")
	var one := network.portals[0]
	var two := network.portals[1]
	check(one.state == Portal.State.ASLEEP, "portal nie śpi na początku")
	_walk_at(one, 20.0)
	await steps(5)
	check(one.state == Portal.State.WAKING, "portal się nie budzi")
	await steps(int(Portal.WAKE_TIME * 60.0) + 60)
	check(one.state == Portal.State.OPEN and one.target == null, "samotny portal ma cel")
	_walk_at(one, 9.0)
	await steps(5)
	var hud: PlayerHud = main.get_node("Hud/Player1")
	check("Obudź drugi" in hud._prompt_text(), "brak podpowiedzi: %s" % hud._prompt_text())
	_fly_at(one, 14.0)
	await steps(90)
	check(trips.is_empty(), "portal bez celu przenosi")
	_fly_at(two, 40.0, 12.0)
	await steps(int(Portal.WAKE_TIME * 60.0) + 60)
	check(two.state == Portal.State.OPEN, "portal nie obudził się dla lecącego")
	check(one.target == two and two.target == one, "portale się nie połączyły")
	check(quests.progress(quests.quests[3]) == 2, "quest nie zaliczył dwóch kręgów")
	await _stop()


func test_flight_beside_ring_does_nothing() -> void:
	await _start()
	_open_all()
	network.portals[0].point_at(network.portals[1])
	_fly_at(network.portals[0], 14.0, 13.0)
	await steps(90)
	check(trips.is_empty(), "przeniosło kogoś, kto ominął krąg")
	await _stop()


func test_key_changes_target_on_foot_and_in_flight() -> void:
	await _start()
	_open_all()
	var portal := network.portals[0]
	var seen: Array[Portal] = []
	_walk_at(portal, 9.0)
	for i in 6:
		await _tap()
		if portal.target not in seen:
			seen.append(portal.target)
	check(seen.size() == 6, "klawisz pokazał %d z 6 miejsc" % seen.size())
	_fly_at(portal, 60.0)
	await steps(2)
	var before := portal.target
	await _tap()
	check(rider.mount != null and portal.target != before, "w locie nie zmienia celu")
	await _stop()


func _tap() -> void:
	set_key(KEY_E, true)
	await steps(2)
	set_key(KEY_E, false)
	await steps(2)


func test_portals_survive_restart() -> void:
	_clean()
	await _start(PATH)
	for i in 3:
		network.portals[i].open_now()
	network.portals[0].point_at(network.portals[2])
	var save: SaveGame = main.get_node("SaveGame")
	check(save.save(), "nie zapisał")
	await _stop()
	await _start(PATH)
	for i in 7:
		var is_open := network.portals[i].state == Portal.State.OPEN
		check(is_open == (i < 3), "portal %d ma zły stan po wczytaniu" % i)
	check(network.portals[0].target == network.portals[2], "portal zgubił cel")
	check(network.portals[1].target != null, "portal nie ma celu")
	await _stop()
	_clean()


func _clean() -> void:
	for ending: String in ["", ".kopia", ".nowy", ".stary"]:
		if FileAccess.file_exists(PATH + ending):
			DirAccess.remove_absolute(PATH + ending)


func test_portals_do_not_move_the_rest_of_the_world() -> void:
	var places: Array[Dictionary] = []
	for with_portals: bool in [false, true]:
		var world: Node3D = MAIN.instantiate().get_node("World")
		WorldSeed.apply(world, 42)
		var portals: Array[Portal] = []
		if with_portals:
			portals = PortalSites.place(world)
		var found := {}
		for node in world.get_children():
			if node is Node3D and node is not Portal:
				found[node.name] = node.position
		places.append(found)
		for portal: Portal in portals:
			for node in world.get_children():
				if node is DungeonGate:
					var gap: float = (node as Node3D).position.distance_to(portal.position)
					check(gap > 20.0 or portal.get_parent() != world, "%s przy lochu" % portal.name)
		world.owner = null
		world.get_parent().free()
	check(places[0] == places[1], "portale coś przesunęły")


## Portal ma kosztować najwyżej tyle, co jedna postać.
func test_portal_models_stay_light() -> void:
	for file in ResourceLoader.list_directory("res://resources/portals/"):
		var style: PortalStyle = load("res://resources/portals/" + file)
		var model := style.model.instantiate()
		var triangles := 0
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for i in part.mesh.get_surface_count():
				var arrays := part.mesh.surface_get_arrays(i)
				triangles += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		check(triangles <= 7500, "%s ma %d trójkątów" % [style.id, triangles])
		model.free()
