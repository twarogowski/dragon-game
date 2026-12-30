class_name PlantMesh
extends RefCounted
## Siatka rośliny z pliku .glb z kolorami i teksturami jej gatunku.

const LEAVES: Shader = preload("res://shaders/leaves.gdshader")
const SHADE_MAKEUP := 1.3  # wyrównuje przyciemnienie z wierzchołków
## Materiały o stałym kolorze, takim samym w każdej strefie.
const PLAIN_COLORS: Dictionary[String, Color] = {
	"frost": Color("f3f3ee"), "dark": Color("33281f"), "stem": Color("86a04a")
}
## Tekstury materiałów; gatunki z SPECIES mają własne.
const SLOT_TEXTURES: Dictionary[String, String] = {
	"leaves": "leaves", "bark": "bark", "rock": "rock", "snow": "snow", "frost": "snow"
}
const SPECIES: Dictionary[String, Dictionary] = {
	"pine": {"leaves": "needles", "bark": "bark_pine"},
	"snowpine": {"leaves": "needles", "bark": "bark_pine"},
	"juniper": {"leaves": "needles", "bark": "bark_pine"},
	"birch": {"frost": "bark_birch"},
	"palm": {"leaves": "blade", "bark": "bark_palm"},
	"fern": {"leaves": "blade", "bark": "bark_palm"},
	"banana": {"leaves": "blade", "bark": "bark_palm"},
	"bamboo": {"leaves": "blade"},
	"bigleaf": {"leaves": "blade"},
	"agave": {"leaves": "blade"},
	"tuft": {"leaves": "blade"},
	"reeds": {"leaves": "blade"},
	"basalt": {"rock": "basalt"},
	"waterlily": {"leaves": "blade"},
	"pumpkin": {"leaves": "blade"},
	"cherry": {"leaves": "petals"},
}
## Na grubych pniach wzór kory trzeba zagęścić.
const THICK_TRUNKS: Array[String] = ["oak", "banyan", "willow", "kapok"]
## Wiersz atlasu gałązek: 0 owalne, 1 drobne, 2 klapowane, 3 wąskie.
const SPRIG_KINDS: Dictionary[String, int] = {
	"birch": 1,
	"appletree": 1,
	"blossom": 1,
	"cherry": 1,
	"berrybush": 1,
	"oak": 2,
	"mangrove": 1,
	"willow": 3,
	"lavender": 3
}
## Liście z jednej warstwy trzeba rysować z obu stron.
const THIN_LEAVES: Array[String] = [
	"palm",
	"fern",
	"tuft",
	"willow",
	"reeds",
	"banana",
	"bamboo",
	"bigleaf",
	"mangrove",
	"waterlily",
	"pumpkin"
]
## Które materiały świecą i jak mocno; najlepiej widać to nocą.
const GLOWING: Dictionary[String, float] = {"glowcap": 0.42, "glowling": 0.8, "gemcluster": 0.45}
## Gałązki bez zieleni: kolor nadaje sam odcień, na przykład różowym kwiatom.
const PALE_SPRIGS: Array[String] = ["cherry"]


## blooms to kolor kwiatów i owoców.
static func create(
	path: String, model: String, tint: Color, only_slot: String, blooms: Color
) -> Mesh:
	var scene: Node = load(path).instantiate()
	var source: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh: Mesh = source.mesh.duplicate()
	scene.free()
	for i in mesh.get_surface_count():
		var slot := only_slot if only_slot else mesh.surface_get_material(i).resource_name
		if slot == "sprig":
			mesh.surface_set_material(i, _sprig_material(tint, model))
			continue
		var material := StandardMaterial3D.new()
		var texture: String = SPECIES.get(model, {}).get(slot, SLOT_TEXTURES.get(slot, ""))
		if texture:
			material.albedo_texture = load("res://assets/textures/%s_albedo.webp" % texture)
			if slot == "bark" and model in THICK_TRUNKS:
				material.uv1_scale = Vector3(2, 2, 1)
		material.albedo_color = Color.WHITE if slot == "bark" else tint
		if slot in ["flower", "fruit"]:
			material.albedo_color = blooms
		if PLAIN_COLORS.has(slot):
			material.albedo_color = PLAIN_COLORS[slot]
		if texture == "snow" and slot == "frost":
			material.albedo_color = Color(1.25, 1.36, 1.5)  # chłodna biel mimo ciepłych cieni
		material.vertex_color_use_as_albedo = true
		material.albedo_color *= Color(SHADE_MAKEUP, SHADE_MAKEUP, SHADE_MAKEUP)
		material.roughness = 0.35 if slot == "snow" else 0.9
		if model == "icecrystals":
			material.emission_enabled = true
			material.emission = Color(0.12, 0.32, 0.45)
		if slot == "flower" and GLOWING.has(model):
			material.emission_enabled = true
			material.emission = blooms
			material.emission_energy_multiplier = GLOWING[model]
			material.roughness = 0.3
		if model in THIN_LEAVES:
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(i, material)
	return mesh


static func _sprig_material(tint: Color, model: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = LEAVES
	material.set_shader_parameter("sprigs", load("res://assets/textures/sprigs_albedo.webp"))
	material.set_shader_parameter("kind", float(SPRIG_KINDS.get(model, 0)))
	material.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b) * SHADE_MAKEUP)
	material.set_shader_parameter("pale", 1.0 if model in PALE_SPRIGS else 0.0)
	return material


## Każda roślina ma trochę inny odcień: jaśniejszy, ciemniejszy, cieplejszy albo chłodniejszy.
static func shade_of(place: Vector3) -> Color:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(place)
	var light := rng.randf_range(0.76, 1.0)
	var warm := rng.randf_range(-0.1, 0.1)
	return Color(minf(light * (1.0 + warm), 1.0), light, maxf(light * (1.0 - warm), 0.0))
