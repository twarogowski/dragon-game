class_name DragonLook
extends Resource
## Wygląd i moce smoka złożone z osobnych wyborów, które można dowolnie łączyć.
## Nowa możliwość to nowy wpis w CHOICES, a dla kształtu także siatka w dragon.glb.

const SKIN_SHADER: Shader = preload("res://shaders/dragon_skin.gdshader")
const TEXTURES := "res://assets/textures/%s_albedo.webp"

const BUILDS: Dictionary[StringName, Dictionary] = {
	&"small":
	{
		title = "Mały i zwinny",
		hint = "Szybszy i lepiej skręca, ale ma słabszy oddech.",
		size = Vector3(0.84, 0.88, 0.9),
		head = 1.12,
		speed = 1.1,
		agility = 1.12,
		strength = 0.92,
		power = 0.88,
	},
	&"medium":
	{
		title = "Zwykły",
		hint = "Dobry we wszystkim po trochu.",
		size = Vector3.ONE,
		head = 1.0,
		speed = 1.0,
		agility = 1.0,
		strength = 1.0,
		power = 1.0,
	},
	&"large":
	{
		title = "Wielki i silny",
		hint = "Mocniejszy oddech i szybkie wznoszenie, ale lata wolniej.",
		size = Vector3(1.24, 1.16, 1.12),
		head = 0.95,
		speed = 0.92,
		agility = 0.9,
		strength = 1.12,
		power = 1.15,
	},
}
## Tekstura, kontrast wzoru i szorstkość; drobny wzór powtarza się gęściej.
const SKINS: Dictionary[StringName, Dictionary] = {
	&"scales":
	{title = "Łuski", texture = "dragon_scales", contrast = 1.0, rough = 0.38, tile = Vector2.ONE},
	&"feathers":
	{title = "Pióra", texture = "feathers", contrast = 0.95, rough = 0.85, tile = Vector2(1, -1)},
	&"smooth":
	{title = "Gładka", texture = "hide", contrast = 0.3, rough = 0.3, tile = Vector2.ONE},
}
const COLORS: Dictionary[StringName, Dictionary] = {
	&"red": {title = "Czerwony", color = Color("c9262b")},
	&"orange": {title = "Pomarańczowy", color = Color("ee7420")},
	&"gold": {title = "Złoty", color = Color("f2bc3d")},
	&"green": {title = "Zielony", color = Color("3c9a3a")},
	&"cyan": {title = "Turkusowy", color = Color("2fc4c9")},
	&"blue": {title = "Niebieski", color = Color("2562cc")},
	&"purple": {title = "Fioletowy", color = Color("7a35bd")},
	&"pink": {title = "Różowy", color = Color("ea6fae")},
	&"white": {title = "Biały", color = Color("d9e0e8")},
	&"black": {title = "Czarny", color = Color("30303a")},
}
const PATTERNS: Dictionary[StringName, Dictionary] = {
	&"plain": {title = "Bez wzoru"}, &"stripes": {title = "Paski"}, &"spots": {title = "Plamy"}
}
## Kształty: part to nazwa siatki w dragon.glb, pusta oznacza gładko.
const HORNS: Dictionary[StringName, Dictionary] = {
	&"straight": {title = "Długie", part = "HornsStraight"},
	&"ram": {title = "Zakręcone jak u barana", part = "HornsRam"},
	&"crown": {title = "Korona", part = "HornsCrown"},
	&"none": {title = "Bez rogów", part = ""},
}
const BACKS: Dictionary[StringName, Dictionary] = {
	&"spikes": {title = "Kolce", part = "BackSpikes"},
	&"sail": {title = "Płetwa", part = "BackSail"},
	&"none": {title = "Gładki", part = ""},
}
const TAILS: Dictionary[StringName, Dictionary] = {
	&"arrow": {title = "Strzała", part = "TailArrow"},
	&"club": {title = "Maczuga z kolcami", part = "TailClub"},
	&"fan": {title = "Wachlarz", part = "TailFan"},
}
const POWERS: Dictionary[StringName, Dictionary] = {
	&"fire": {title = "Ogień", hint = "Długi płomień. Tylko on zapala znicze z oddali."},
	&"lightning": {title = "Iskry", hint = "Sięgają najdalej i na chwilę paraliżują."},
	&"gas": {title = "Trujący gaz", hint = "Zostawia chmurę. Kto w nią wleci, kaszle i zwalnia."},
	&"hypnosis": {title = "Hipnoza", hint = "Mieszkańcy tańczą, a graczowi mylą się strony."},
}
## Wszystkie wybory w kolejności z ekranu kreatora.
const CHOICES: Dictionary[StringName, Dictionary] = {
	&"build": {title = "Budowa", options = BUILDS},
	&"skin": {title = "Skóra", options = SKINS},
	&"color": {title = "Kolor", options = COLORS},
	&"accent": {title = "Drugi kolor", options = COLORS},
	&"pattern": {title = "Wzór", options = PATTERNS},
	&"horns": {title = "Rogi", options = HORNS},
	&"back": {title = "Grzbiet", options = BACKS},
	&"tail": {title = "Ogon", options = TAILS},
	&"power": {title = "Pierwsza moc", options = POWERS},
	&"second_power": {title = "Druga moc", options = POWERS},
}

@export var build: StringName = &"medium"
@export var skin: StringName = &"scales"
@export var color: StringName = &"red"
@export var accent: StringName = &"orange"
@export var pattern: StringName = &"plain"
@export var horns: StringName = &"straight"
@export var back: StringName = &"spikes"
@export var tail: StringName = &"arrow"
@export var power: StringName = &"fire"
@export var second_power: StringName = &"lightning"


func title_of(choice: StringName) -> String:
	return CHOICES[choice].options[get(choice)].title


func hint_of(choice: StringName) -> String:
	return CHOICES[choice].options[get(choice)].get("hint", "")


## Następna albo poprzednia możliwość. Dwie moce smoka są zawsze różne.
func change(choice: StringName, step: int) -> void:
	var ids: Array = CHOICES[choice].options.keys()
	var at := posmod(ids.find(get(choice)) + step, ids.size())
	if ids[at] == _taken_power(choice):
		at = posmod(at + step, ids.size())
	set(choice, ids[at])


func has_power(id: StringName) -> bool:
	return id in [power, second_power]


func body() -> Dictionary:
	return BUILDS[build]


func to_save() -> Dictionary:
	var data := {}
	for choice in CHOICES:
		data[String(choice)] = String(get(choice))
	return data


## Nieznane wpisy pomija, więc zapis z innej wersji gry niczego nie zepsuje.
func restore(data: Dictionary) -> void:
	for choice in CHOICES:
		var id := StringName(str(data.get(String(choice), "")))
		if CHOICES[choice].options.has(id):
			set(choice, id)
	if power == second_power:
		change(&"second_power", 1)


## Koloruje model smoka i pokazuje wybrane rogi, grzbiet i ogon.
func apply_to(model: Node3D) -> void:
	var shown: Array[String] = ["DragonSkin", HORNS[horns].part, BACKS[back].part, TAILS[tail].part]
	var materials := _materials()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not part.skin:
			continue  # siodło, zbroja i efekty mają własne kolory
		part.visible = String(part.name) in shown
		for i in part.mesh.get_surface_count():
			var slot := part.mesh.surface_get_material(i).resource_name
			part.set_surface_override_material(i, materials[slot])


func _taken_power(choice: StringName) -> StringName:
	if choice == &"power":
		return second_power
	return power if choice == &"second_power" else &""


func _materials() -> Dictionary[String, Material]:
	var main: Color = COLORS[color].color
	var other: Color = COLORS[accent].color
	var cover: Dictionary = SKINS[skin]
	var hide := ShaderMaterial.new()
	hide.shader = SKIN_SHADER
	hide.set_shader_parameter("cover", load(TEXTURES % cover.texture))
	hide.set_shader_parameter("tile", cover.tile)
	hide.set_shader_parameter("main_color", main)
	hide.set_shader_parameter("other_color", other)
	hide.set_shader_parameter("pattern", PATTERNS.keys().find(pattern))
	hide.set_shader_parameter("contrast", cover.contrast)
	hide.set_shader_parameter("rough", cover.rough)
	var belly := _plain(other.lerp(Color("fff1d6"), 0.45), 0.55)
	belly.vertex_color_use_as_albedo = true
	var eye := _plain(Color("ffe03a"), 0.1)
	eye.emission_enabled = true
	eye.emission = eye.albedo_color
	eye.emission_energy_multiplier = 0.8
	return {
		"scales": hide,
		"belly": belly,
		"membrane": _membrane(main.darkened(0.45), other),
		"horn": _plain(Color("efe2c4").lerp(other, 0.12), 0.4),
		"eye": eye,
	}


static func _plain(tint: Color, rough: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = rough
	return material


## Błona skrzydeł przechodzi z ciemnej przy kości w jasną na brzegu.
static func _membrane(near: Color, far: Color) -> StandardMaterial3D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([near, far])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0, 1)
	texture.fill_to = Vector2.ZERO
	var material := _plain(Color.WHITE, 0.6)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_texture = texture
	material.backlight_enabled = true
	material.backlight = far
	return material
