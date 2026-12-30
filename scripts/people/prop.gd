class_name Prop
extends StaticBody3D
## Budynek lub przedmiot z modelu .glb: maluje go i dodaje kolizję.

const COLORS: Dictionary[String, Color] = {
	"wood": Color("c49a70"),
	"plank": Color("e6cba6"),
	"thatch": Color("fff0c8"),
	"dark": Color("2a1c18"),
	"snow": Color("dfeaf5"),
	"stone": Color("b4b2ba"),
	"bone": Color("f3ead2"),
	"leaf": Color("4f9c3c"),
	"water": Color("3f9c98"),
	"iron": Color("767d86"),
	"flame": Color("ff8a2a"),
	"rune": Color("6fe3ff"),
	"fish": Color("c9a98c"),
	"turf": Color("8f9a5c"),
	"gold": Color("e8b23c"),
	"glass": Color("7fd6b0"),
	"lava": Color("ff5a12"),
	"ice": Color("a9dcf2"),
	"timber": Color("f0e2d2"),
	"rope": Color("f2e6d0"),
	"canvas": Color("f1e6cc"),
	"lid": Color.BLACK,  # tę część maluje BoatModel
	"basalt": Color("d8d0cc"),
	"mossy": Color("f4f2e6"),
	"foliage": Color("8fc46a"),
	"slab": Color("5a5570"),  # gładki kamień Budowniczych
	"sigil": Color("b89bff"),
	"glow": Color.WHITE,  # świeci w kolorze portalu, patrz Portal
}
const GLOW: Dictionary[String, float] = {
	"flame": 1.6, "rune": 0.9, "lava": 0.75, "ice": 0.12, "sigil": 1.1
}
const TEXTURES: Dictionary[String, String] = {
	"wood": "bark",
	"plank": "planks",
	"thatch": "thatch",
	"stone": "rock",
	"turf": "meadow",
	"snow": "snow",
	"leaf": "blade",
	"fish": "hide",
	"ice": "icewall",
	"timber": "timber",
	"rope": "rope",
	"canvas": "cloth",
	"basalt": "basalt",
	"mossy": "rootwall",
	"foliage": "leaves",
}

static var _painted: Dictionary[String, StandardMaterial3D] = {}


## tapa: czy tkaniny mają polinezyjski wzór.
static func create(model: PackedScene, size: Vector3, paint: Color, tapa := false) -> Prop:
	var prop := Prop.new()
	prop.add_child(view_of(model, paint, tapa))
	if size != Vector3.ZERO:
		var box := BoxShape3D.new()
		box.size = size
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position.y = size.y / 2
		prop.add_child(shape)
	return prop


## Sam wygląd, bez kolizji.
static func view_of(model: PackedScene, paint: Color, tapa := false) -> Node3D:
	var view: Node3D = model.instantiate()
	paint_model(view, paint, tapa)
	for part: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		var bulk := part.get_aabb().size.length()
		part.visibility_range_end = clampf(bulk * 32.0, 90.0, 420.0)
		if bulk < 3.5:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return view


static func paint_model(view: Node3D, paint: Color, tapa := false) -> void:
	for part: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var slot := part.mesh.surface_get_material(i).resource_name
			part.set_surface_override_material(i, _material(slot, paint, tapa))


## Takie same materiały są wspólne dla wszystkich budynków.
static func _material(slot: String, paint: Color, tapa: bool) -> StandardMaterial3D:
	var key := "%s %s %s" % [slot, paint.to_html() if slot in ["cloth", "paint"] else "", tapa]
	if _painted.has(key):
		return _painted[key]
	var material := StandardMaterial3D.new()
	material.roughness = 0.9
	material.vertex_color_use_as_albedo = true
	if slot == "cloth":
		material.albedo_color = Color.WHITE if tapa else paint
		if tapa:
			material.albedo_texture = load("res://assets/textures/tapa_albedo.webp")
		else:
			material.albedo_texture = load("res://assets/textures/cloth_albedo.webp")
	elif slot == "paint":
		material.albedo_color = paint
	elif slot.begins_with("deck_"):  # deski miasta mają kolor już w teksturze
		material.albedo_texture = load("res://assets/textures/%s_albedo.webp" % slot)
	else:
		material.albedo_color = COLORS[slot]
	if TEXTURES.has(slot):
		material.albedo_texture = load("res://assets/textures/%s_albedo.webp" % TEXTURES[slot])
	if GLOW.has(slot):
		material.emission_enabled = true
		material.emission = COLORS[slot]
		material.emission_energy_multiplier = GLOW[slot]
	if slot in ["water", "iron", "gold"]:
		material.roughness = 0.25
	elif slot == "slab":
		material.roughness = 0.4
	if slot not in ["flame", "rune", "lava", "sigil"]:
		material.albedo_color *= Color(1.15, 1.15, 1.15)  # wyrównuje cienie z wierzchołków
	_painted[key] = material
	return material
