class_name MessageBottle
extends Drifter
## Butelka z mapą. Kto ją wyłowi, pozna miejsce zakopanego skarbu.

signal opened(rider: Rider)

const MODEL: PackedScene = preload("res://assets/models/bottle.glb")

static var _glass: StandardMaterial3D  # wspólne dla wszystkich butelek


func _ready() -> void:
	reach = 4.5
	sink = 0.0
	shine = Color("8fe0ff")
	super()
	add_to_group("message_bottle")
	var view := Prop.view_of(MODEL, Color("d8483a"))
	view.scale = Vector3.ONE * 1.8
	view.rotation.x = 0.35
	add_child(view)
	if _glass == null:
		_glass = SpellWave.glow(Color("7fd6b0"), 0.45)
		_glass.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		_glass.roughness = 0.1
	for part: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			if part.mesh.surface_get_material(i).resource_name == "glass":
				part.set_surface_override_material(i, _glass)


func _collect(rider: Rider) -> void:
	Sounds.announce(get_parent(), &"potion", -4.0)
	opened.emit(rider)
