class_name RiderLook
extends Resource
## Wygląd jeźdźca: proporcje i kolory. Nowa postać to nowy plik w resources/riders/.

const TEXTURES: Dictionary[String, String] = {
	"hair": "fur",
	"accent": "fur",
	"tunic": "cloth",
	"trousers": "cloth",
	"cape": "cloth",
	"leather": "leather",
	"wood": "bark_pine",
}
const TEXTURE_LIGHT := 1.25  # wyrównuje przyciemnienie z tekstury

## Wzrost względem modelu (1,75 m), np. 0.75 dla krasnoluda.
@export_range(0.5, 1.5) var height: float = 1.0
## Szerokość względem modelu, np. 1.2 dla kogoś krępego.
@export_range(0.5, 2.0) var width: float = 1.0
@export var skin: Color = Color("f0c19b")
@export var hair: Color = Color("5b3a22")
@export var tunic: Color = Color("b8322f")
@export var trousers: Color = Color("4a4038")
@export var leather: Color = Color("6b4426")
@export var cape: Color = Color("7d1d24")
@export var eye: Color = Color("22222c")
## Liście, futro albo rogi.
@export var accent: Color = Color("d8cdb4")
@export var metal: Color = Color("9aa3ad")
@export var wood: Color = Color("8a6238")

## Białka oczu, u wszystkich takie same.
var white := Color("f4f1ea")


## Zdejmuje strój z modelu, który zaraz zniknie. Bez tego silnik zgłasza brak materiałów.
static func take_off(model: Node3D) -> void:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			part.set_surface_override_material(i, null)


func apply_to(model: Node3D) -> void:
	model.scale = Vector3(width, height, width)
	var materials: Dictionary[String, StandardMaterial3D] = {}
	for slot: String in [
		"skin",
		"hair",
		"tunic",
		"trousers",
		"leather",
		"cape",
		"eye",
		"accent",
		"metal",
		"wood",
		"white"
	]:
		var material := StandardMaterial3D.new()
		material.albedo_color = get(slot)
		material.roughness = 0.75
		material.vertex_color_use_as_albedo = true  # cienie w zagłębieniach, usta i rumieńce
		if TEXTURES.has(slot):
			material.albedo_texture = load("res://assets/textures/%s_albedo.webp" % TEXTURES[slot])
			material.albedo_color *= Color(TEXTURE_LIGHT, TEXTURE_LIGHT, TEXTURE_LIGHT)
			material.uv1_scale = Vector3(1, 2, 1)
		materials[slot] = material
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node
		for i in part.mesh.get_surface_count():
			var slot := part.mesh.surface_get_material(i).resource_name
			part.set_surface_override_material(i, materials[slot])
