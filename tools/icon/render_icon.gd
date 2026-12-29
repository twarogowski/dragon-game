extends SceneTree
## Robi ikonę gry: głowa czerwonego smoka na tle nieba. Potrzebuje ekranu, nie działa z --headless.
##     godot --path . -s tools/icon/render_icon.gd

const SIZE := 256
const CORNER := 0.2


func _init() -> void:
	_render()


func _render() -> void:
	await process_frame
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE) * 4
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color("3f9bd8")
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color("c4d4f0")
	world.ambient_light_energy = 0.7
	var sky := WorldEnvironment.new()
	sky.environment = world
	view.add_child(sky)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 2.4, 0.0)
	sun.light_energy = 1.3
	view.add_child(sun)

	var dragon: Node3D = load("res://assets/models/dragon.glb").instantiate()
	view.add_child(dragon)
	var look: DragonLook = load("res://resources/dragons/red.tres")
	look.apply_to(dragon)
	var camera := Camera3D.new()
	camera.fov = 30.0
	view.add_child(camera)
	camera.look_at_from_position(Vector3(-3.2, 2.9, -6.6), Vector3(0.0, 2.35, -2.3))
	for i in 6:
		await process_frame

	var image := view.get_texture().get_image()
	image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	image.convert(Image.FORMAT_RGBA8)
	_round_corners(image)
	image.save_png("res://icon.png")
	quit()


func _round_corners(image: Image) -> void:
	var radius := SIZE * CORNER
	for y in SIZE:
		for x in SIZE:
			var point := Vector2(x + 0.5, y + 0.5)
			var nearest := point.clamp(Vector2.ONE * radius, Vector2.ONE * (SIZE - radius))
			var color := image.get_pixel(x, y)
			color.a = clampf(radius - point.distance_to(nearest) + 0.5, 0.0, 1.0)
			image.set_pixel(x, y, color)
