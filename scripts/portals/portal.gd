class_name Portal
extends Node3D
## Krąg z runami. Śpi, dopóki ktoś do niego nie dotrze, a potem pokazuje obraz innego miejsca.
## Wychodzi się z niego zawsze przodem, czyli w stronę -Z.

signal woke_up
signal photo_taken

enum State { ASLEEP, WAKING, OPEN }

const HOLE := 6.0  # promień otworu
const HUB := 5.95  # wysokość jego środka
const WAKE_TIME := 4.2  # tyle trwa budzenie
const RUNES_PART := 0.62  # w tej części budzenia zapalają się runy, potem rozlewa się światło
const TURN_TIME := 0.7  # zmiana celu
const PHOTO_EYE := Vector3(0, 5.2, -13.0)
const SIGHT := 420.0
const STONES := 14  # z tylu brył składa się przeszkoda w kształcie kręgu
const SILL := Vector2(6.6, 2.6)  # pół szerokości i pół głębokości progu
const RAMP := Vector2(9.5, -3.0)  # tu, licząc od kręgu, i na tej wysokości kończy się podjazd
const VIEW: Shader = preload("res://shaders/portal_view.gdshader")
const RUNE: Shader = preload("res://shaders/portal_rune.gdshader")

@export var style: PortalStyle

var state := State.ASLEEP
## Dokąd teraz prowadzi albo null.
var target: Portal
## Obraz tego miejsca, który widać w innych portalach.
var photo: Texture2D

## Skąd i w którą stronę patrzy zdjęcie tego miejsca, względem portalu.
var photo_eye := Transform3D(Basis(Vector3.RIGHT, -0.06), PHOTO_EYE)

var _wake: float = 0.0
var _wheels: Array[Node3D] = []
var _view := ShaderMaterial.new()
var _runes := ShaderMaterial.new()
var _glow := StandardMaterial3D.new()
var _light := OmniLight3D.new()
var _sparks: GPUParticles3D
var _tint: Color
var _fade: Tween
var _title := Label3D.new()


func _init() -> void:
	add_to_group("portal")


func _ready() -> void:
	_tint = style.tint
	_build_frame()
	_build_view()
	_light.position = Vector3(0, HUB, 0)
	_light.omni_range = 19.0
	_light.shadow_enabled = false
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 90.0
	_light.distance_fade_length = 30.0
	add_child(_light)
	_sparks = PortalSparks.create(style.tint)
	_sparks.position = Vector3(0, HUB, 0)
	add_child(_sparks)
	_title.position = Vector3(0, HUB + 9.6, 0)
	_title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_title.font_size = 160
	_title.outline_size = 40
	_title.pixel_size = 0.011
	_title.visibility_range_end = 130.0
	add_child(_title)
	_show()


func _process(delta: float) -> void:
	if state == State.ASLEEP:
		return
	if state == State.WAKING:
		_wake = minf(_wake + delta / WAKE_TIME, 1.0)
		if _wake == 1.0:
			state = State.OPEN
			woke_up.emit()
			_hum()
		_show()
	for i in _wheels.size():
		var way := 1.0 if i % 2 == 0 else -1.0
		var pace := 0.12 if _wheels[i].name == &"Wheel" else 0.8
		if _wheels[i].name.begins_with("Fan"):
			pace = 4.0
		_wheels[i].rotate_z(way * pace * _wake * delta)


## Czy droga między dwoma miejscami, liczonymi względem portalu, prowadzi przez otwór kręgu.
func is_crossed(before: Vector3, now: Vector3) -> bool:
	if (before.z > 0.0) == (now.z > 0.0):
		return false
	var hit := before.lerp(now, before.z / (before.z - now.z))
	return Vector2(hit.x, hit.y - HUB).length() < HOLE


## Miejsce przed kręgiem, przodem na zewnątrz. Lecący zachowuje wysokość, inni stają na ziemi.
func exit_place(entry: Vector3, is_flying: bool, is_dragon: bool) -> Transform3D:
	var spot := Vector3(clampf(entry.x, -2.0, 2.0), 0.15, -7.0 if is_dragon else -4.0)
	if is_flying:
		spot.y = clampf(entry.y, 3.0, 7.0)
		spot.z = -5.0
	var place := to_global(spot)
	for isle: Island in get_tree().get_nodes_in_group("island"):
		if isle.contains(place) and not is_flying:
			place.y = maxf(place.y, isle.height_at(place) + 0.15)
	return Transform3D(Basis(Vector3.UP, global_rotation.y), place)


## Fajerwerki po obudzeniu wszystkich kręgów, takie same jak nad zniczami.
func celebrate() -> void:
	launch_fireworks(self)


static func launch_fireworks(place: Node3D) -> void:
	var torch := preload("res://scenes/torch.tscn").instantiate()
	var fireworks: GPUParticles3D = torch.get_node("Fireworks")
	fireworks.owner = null
	torch.remove_child(fireworks)
	torch.free()
	place.add_child(fireworks)
	fireworks.emitting = true
	fireworks.finished.connect(fireworks.queue_free)
	Sounds.play_on(place, &"firework", 900.0)


## Dodaje do bryły świata krąg, strażników i próg, żeby nie przechodzić przez kamienie.
## Wywołaj, zanim portal i bryła trafią do gry.
func build_walls(body: CollisionObject3D, place: Transform3D) -> void:
	for k in STONES:
		var turn := (k + 0.5) * TAU / STONES
		var stone := BoxShape3D.new()
		stone.size = Vector3(3.1, 1.2, 1.4)
		var way := Vector3(sin(turn), cos(turn), 0)
		_wall(
			body,
			stone,
			place * Transform3D(Basis(Vector3.BACK, -turn), way * 6.75 + Vector3.UP * HUB)
		)
	if style.guards > 0.0:
		for side: float in [-1.0, 1.0]:
			var guard := BoxShape3D.new()
			guard.size = Vector3(1.9, 8.4, 2.0)
			_wall(body, guard, place.translated_local(Vector3(side * style.guards, 0.3, 0)))
	if style.has_sill:
		var ramp := ConvexPolygonShape3D.new()
		var corners := PackedVector3Array()
		for x: float in [-SILL.x, SILL.x]:
			for z: float in [-1.0, 1.0]:
				corners.append(Vector3(x, 0.05, z * SILL.y))
				corners.append(Vector3(x, RAMP.y, z * RAMP.x))
		ramp.points = corners
		_wall(body, ramp, place)


static func _wall(body: CollisionObject3D, shape: Shape3D, place: Transform3D) -> void:
	var wall := CollisionShape3D.new()
	wall.shape = shape
	wall.transform = place
	body.add_child(wall)


func _hum() -> void:
	Sounds.loop_on(self, &"portal_hum", 45.0, -8.0)


## Zapala runy po kolei, a potem otwiera taflę.
func wake() -> void:
	if state == State.ASLEEP:
		state = State.WAKING
		Sounds.play_on(self, &"portal_wake", 90.0)


## Od razu otwarty, na przykład po wczytaniu gry.
func open_now() -> void:
	state = State.OPEN
	_wake = 1.0
	_show()
	_hum()


## Pokazuje w kręgu inne miejsce i zmienia kolor światła na jego kolor.
func point_at(other: Portal) -> void:
	if other == target or other == null:
		return
	if target and target.photo_taken.is_connected(_refresh_view):
		target.photo_taken.disconnect(_refresh_view)
	target = other
	target.photo_taken.connect(_refresh_view)
	_title.text = other.style.title
	_title.modulate = other.style.tint.lightened(0.4)
	_refresh_view()


## Nowy obraz rozchodzi się od środka kręgu.
func _refresh_view() -> void:
	var picture := target.photo
	_view.set_shader_parameter(&"old_view", _view.get_shader_parameter(&"view"))
	_view.set_shader_parameter(&"view", picture)
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel()
	_fade.tween_method(_turn_view, 0.0, 1.0, TURN_TIME)
	_fade.tween_method(_paint, _tint, target.style.tint, TURN_TIME)
	var has_view: float = _view.get_shader_parameter(&"has_view")
	_fade.tween_method(_show_picture, has_view, 1.0 if picture else 0.0, TURN_TIME)


func _turn_view(part: float) -> void:
	_view.set_shader_parameter(&"turned", part)


func _show_picture(part: float) -> void:
	_view.set_shader_parameter(&"has_view", part)


func _paint(color: Color) -> void:
	_tint = color
	_view.set_shader_parameter(&"tint", color)
	_light.light_color = color
	PortalSparks.paint(_sparks, color)


func _show() -> void:
	var lit := clampf(_wake / RUNES_PART, 0.0, 1.0)
	var opened := clampf((_wake - RUNES_PART) / (1.0 - RUNES_PART), 0.0, 1.0)
	_runes.set_shader_parameter(&"lit", lit)
	_view.set_shader_parameter(&"opened", smoothstep(0.0, 1.0, opened))
	_glow.emission_energy_multiplier = 0.06 + lit * 1.1
	_glow.albedo_color = style.tint.lerp(Color(0.35, 0.35, 0.38), 0.75 * (1.0 - lit))
	_light.light_energy = opened * 2.4
	_light.visible = opened > 0.0
	_sparks.emitting = lit > 0.0


func _build_frame() -> void:
	var view: Node3D = style.model.instantiate()
	add_child(view)
	Prop.paint_model(view, style.cloth)
	_runes.shader = RUNE
	_runes.set_shader_parameter(&"tint", style.tint)
	_glow.roughness = 0.8
	_glow.emission_enabled = true
	_glow.emission = style.tint
	for part: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 260.0 if part.name == &"Runes" else SIGHT
		if part.name.begins_with("Wheel") or part.name.begins_with("Fan"):
			_wheels.append(part)
		for i in part.mesh.get_surface_count():
			match part.mesh.surface_get_material(i).resource_name:
				"rune":
					part.set_surface_override_material(i, _runes)
				"glow":
					part.set_surface_override_material(i, _glow)


func _build_view() -> void:
	_view.shader = VIEW
	_view.set_shader_parameter(&"tint", style.tint)
	_view.set_shader_parameter(&"has_view", 0.0)
	var disc := MeshInstance3D.new()
	disc.name = "View"
	disc.mesh = _disc()
	disc.material_override = _view
	disc.position.y = HUB
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.visibility_range_end = SIGHT
	add_child(disc)


## Koło w płaszczyźnie X i Y; obraz widać poprawnie od przodu, czyli od strony -Z.
static func _disc() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 40
	for k in sides:
		for turn: float in [-1.0, float(k), k + 1.0]:
			var spot := Vector2.ZERO if turn < 0.0 else Vector2.from_angle(turn * TAU / sides)
			tool.set_uv(Vector2(0.5 - spot.x * 0.5, 0.5 - spot.y * 0.5))
			tool.set_normal(Vector3.FORWARD)
			tool.add_vertex(Vector3(spot.x, spot.y, 0) * HOLE * 1.03)
	return tool.commit()


## Robi zdjęcie widoku sprzed portalu, które inne kręgi pokażą w środku.
func take_photo() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var room := SubViewport.new()
	room.size = Vector2i(512, 512)
	room.world_3d = get_world_3d()
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	var eye := Camera3D.new()
	eye.fov = 75.0
	eye.far = 1500.0
	room.add_child(eye)
	add_child(room)
	eye.global_transform = global_transform * photo_eye
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var picture := room.get_texture().get_image()
	if picture and not picture.is_empty():
		picture.generate_mipmaps()
		photo = ImageTexture.create_from_image(picture)
		photo_taken.emit()
	room.queue_free()
