class_name IceCave
extends Node3D
## Błękitna jaskinia lodowa, do której można wejść.


func _ready() -> void:
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color("6cc4f0")
	ice.albedo_texture = load("res://assets/textures/water_albedo.webp")
	ice.emission_enabled = true
	ice.emission = Color(0.04, 0.2, 0.34)
	ice.roughness = 0.12
	ice.cull_mode = BaseMaterial3D.CULL_DISABLED
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.material_override = ice
		part.create_trimesh_collision()
