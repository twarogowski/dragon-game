extends TestCase
## Kamera pieszego jeźdźca: schody i stoki nie zasłaniają postaci.

const MAIN: PackedScene = preload("res://scenes/main.tscn")

var main: Node
var city: SkyCity
var rider: Rider
var camera: ChaseCamera


func _start() -> void:
	main = MAIN.instantiate()
	tree.root.add_child(main)
	city = main.get_node("World/SkyCity")
	rider = main.get_node("World/Rider1")
	camera = main.get_node("Screen/View1/Viewport/Camera")
	rider.dragon.is_look_chosen = true
	for person: Villager in city.get_node("Village").villagers:
		person.collision_layer = 0
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


## Czy między kamerą a kolanami albo głową postaci jest podłoga.
func _is_hidden(ground: Callable) -> bool:
	for up: float in [0.5, 1.5]:
		var goal := rider.global_position + Vector3.UP * up
		for i in 24:
			var point := camera.global_position.lerp(goal, i / 24.0)
			if ground.call(point) > point.y:
				return true
	return false


func _go_down(from: Vector3, way: Vector3, length: float, ground: Callable, fast: bool) -> String:
	rider.global_position = from
	rider.velocity = Vector3.ZERO
	rider.rotation.y = atan2(-way.x, -way.z)
	rider.stamina = 1.0
	camera.snap()
	var hidden := 0
	var all := 0
	var last := camera.global_position.y - rider.global_position.y
	var jerk := 0.0
	set_key(KEY_W, true)
	set_key(KEY_F, fast)
	var start := from - city.global_position
	for i in 600:
		await steps(1)
		all += 1
		hidden += int(_is_hidden(ground))
		var now := camera.global_position.y - rider.global_position.y
		jerk = maxf(jerk, absf(now - last))
		last = now
		var gone := rider.global_position - city.global_position - start
		if (gone * Vector3(1, 0, 1)).length() > length:
			break
	set_key(KEY_W, false)
	set_key(KEY_F, false)
	await steps(5)
	print("      ukryty %d/%d klatek, skok kamery %.2f m" % [hidden, all, jerk])
	return "" if hidden == 0 and all < 600 and jerk < 0.35 else "%d/%d, %.2f" % [hidden, all, jerk]


func test_stairs_never_hide_the_rider() -> void:
	await _start()
	city.route.rest = 0.0
	city.route.speed = SkyRoute.SPEED
	for link in city.layout.links:
		if link.is_seam:
			continue
		var high := link.start if link.start.y > link.end.y else link.end
		var low := link.end if link.start.y > link.end.y else link.start
		var way := (low - high) * Vector3(1, 0, 1)
		for fast: bool in [false, true]:
			var from := city.global_position + high - way.normalized() * 1.5 + Vector3.UP * 0.1
			var bad := await _go_down(from, way, way.length() + 4.0, city.ground_at, fast)
			check(bad == "", "schody %s-%s: %s" % [link.one.id, link.two.id, bad])
	await _stop()


func test_steep_hills_never_hide_the_rider() -> void:
	await _start()
	var isle: Island = tree.get_first_node_in_group("island")
	var found := 0
	for i in 400:
		var turn := i * 2.4
		var from := isle.global_position + Vector3(cos(turn), 0, sin(turn)) * (20.0 + i * 0.4)
		var way := Vector3(cos(turn), 0, sin(turn))
		from.y = isle.height_at(from)
		var fall := from.y - isle.height_at(from + way * 8.0)
		if from.y < 6.0 or fall < 5.0 or fall > 7.0:
			continue
		found += 1
		var bad := await _go_down(from + Vector3.UP * 0.2, way, 6.0, isle.height_at, false)
		check(bad == "", "stok %s: %s" % [from.round(), bad])
		if found == 4:
			break
	check(found > 0, "nie znaleziono stromego stoku")
	await _stop()
