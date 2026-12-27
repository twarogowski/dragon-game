class_name Prop
extends StaticBody3D
## Budynek lub przedmiot z modelu .glb: maluje go i dodaje kolizję.

const VIEW_DISTANCE := 420.0


static func create(model: PackedScene, size: Vector3, paint: Color) -> Prop:
	var prop := Prop.new()
	var view: Node3D = model.instantiate()
	prop.add_child(view)
	for part: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = VIEW_DISTANCE
		for i in part.mesh.get_surface_count():
			var slot := part.mesh.surface_get_material(i).resource_name
			part.set_surface_override_material(i, _material(slot, paint))
	if size != Vector3.ZERO:
		var box := BoxShape3D.new()
		box.size = size
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position.y = size.y / 2
		prop.add_child(shape)
	return prop


static func _material(slot: String, paint: Color) -> StandardMaterial3D:
	var colors := {
		"wood": Color("b98a5e"),
		"thatch": Color("f2cf83"),
		"dark": Color("2a1c18"),
		"snow": Color("e8f2fb"),
		"cloth": paint,
		"paint": paint.lerp(Color("e0913a"), 0.35),
		"stone": Color("a9a9b4"),
		"bone": Color("f3ead2"),
	}
	var material := StandardMaterial3D.new()
	material.albedo_color = colors[slot]
	material.roughness = 0.9
	if slot in ["wood", "thatch"]:
		material.albedo_texture = load("res://assets/textures/bark_albedo.webp")
	elif slot == "stone":
		material.albedo_texture = load("res://assets/textures/rock_albedo.webp")
	return material
