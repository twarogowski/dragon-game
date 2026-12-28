extends TestCase

var main: Node
var rider: Rider
var map: Minimap


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	rider = main.get_node("World/Rider1")
	map = (main.get_node("Hud/Player1") as PlayerHud)._map
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _tap(key: Key) -> void:
	set_key(key, true)
	await steps(2)
	set_key(key, false)
	await steps(2)


func _kinds() -> Array:
	return map.marks.map(func(mark: Dictionary) -> StringName: return mark.kind)


func test_each_player_hides_own_map() -> void:
	await _start()
	var second: Minimap = (main.get_node("Hud/Player2") as PlayerHud)._map
	check(map.visible and second.visible, "mapki nie widać na początku")
	await _tap(KEY_T)
	check(not map.visible and second.visible, "T nie chowa tylko mapki gracza 1")
	await _tap(KEY_Y)
	check(not second.visible, "Y nie chowa mapki gracza 2")
	await _tap(KEY_T)
	check(map.visible, "T nie pokazuje mapki z powrotem")
	await _stop()


func test_up_on_map_is_where_player_looks() -> void:
	await _start()
	for turn: float in [0.0, 1.0, -2.5]:
		rider.global_rotation.y = turn
		var ahead := map.place_of(rider.global_position - rider.global_basis.z * 50.0)
		check(ahead.y < 0.0 and absf(ahead.x) < 0.1, "przód nie jest u góry: %s" % ahead)
		var right := map.place_of(rider.global_position + rider.global_basis.x * 50.0)
		check(right.x > 0.0 and absf(right.y) < 0.1, "prawa strona nie z prawej: %s" % right)
	await _stop()


func test_marks_show_what_is_important() -> void:
	await _start()
	check(&"dragon" in _kinds() and &"friend" in _kinds(), "brak smoka lub drugiego gracza")
	check(&"shop" in _kinds(), "brak czarodzieja")
	check(&"dungeon" in _kinds(), "brak wejścia do lochu")
	check(_kinds().count(&"unknown") == 5, "zła liczba nieodkrytych wysp")
	for mark in map.marks:
		check(mark.place.length() <= Minimap.EDGE + 0.01, "znak poza mapką: %s" % mark.kind)
	(main.get_node("World/IceIsland") as Island).discovered = true
	for torch: Torch in tree.get_nodes_in_group("torch"):
		torch.ignite(true)
	rider.dragon.taming.tame_now()
	rider.mount_up()
	await steps(120)
	check(_kinds().count(&"unknown") == 4, "odkryta wyspa dalej ma pytajnik")
	check(&"torch" not in _kinds(), "zapalony znicz dalej na mapce")
	check(&"dragon" not in _kinds(), "smok gracza, który na nim siedzi")
	check(map.metres > 300.0, "w locie mapka nie pokazuje więcej")
	await _stop()


func test_world_map_matches_terrain() -> void:
	await _start()
	var image := WorldMap.paint(tree.get_nodes_in_group("island"))
	for island: Island in tree.get_nodes_in_group("island"):
		var meadow := Vector3(island.shape.meadow.x, 0, island.shape.meadow.y)
		var land := image.get_pixelv(Vector2i(WorldMap.to_pixel(island.global_position + meadow)))
		check(not land.is_equal_approx(_sea()), "%s: brak lądu na mapie" % island.title)
	var open_sea := image.get_pixelv(Vector2i(WorldMap.to_pixel(Vector3(1600, 0, 1600))))
	check(open_sea.is_equal_approx(_sea()), "na otwartym morzu jest ląd")
	await _stop()


## Kolor morza po zaokrągleniu do ośmiu bitów.
func _sea() -> Color:
	var one := Image.create(1, 1, false, Image.FORMAT_RGB8)
	one.fill(WorldMap.SEA)
	return one.get_pixel(0, 0)
