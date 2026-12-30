extends TestCase
## Tekstury: każdy materiał ma swój plik, a gatunki i zwierzęta różnią się wzorem.

const FOLDER := "res://assets/textures/%s_albedo.webp"


func test_every_species_texture_exists() -> void:
	var titles: Array = PlantMesh.SLOT_TEXTURES.values() + Prop.TEXTURES.values()
	titles += RiderLook.TEXTURES.values() + Wildlife.COAT_SCALE.keys()
	for model in PlantMesh.SPECIES:
		titles += PlantMesh.SPECIES[model].values()
	for title: String in titles:
		check(ResourceLoader.exists(FOLDER % title), "brakuje tekstury %s" % title)


func test_textures_stay_calm_in_the_distance() -> void:
	for title: String in ["fur", "meadow", "cliff", "snow", "thatch", "needles", "sprigs"]:
		var image: Image = (load(FOLDER % title) as Texture2D).get_image()
		check(image.has_mipmaps(), "%s będzie migotać z daleka" % title)


func test_animals_wear_their_own_coats() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	await tree.process_frame
	var expected := {"Wolves": "fur", "Turtles": "hide", "Eagles": "feathers"}
	for title: String in expected:
		var herd: Wildlife = main.get_node("World/" + title)
		var found := false
		for part: MeshInstance3D in herd.find_children("*", "MeshInstance3D", true, false):
			for i in part.mesh.get_surface_count():
				var material := part.get_surface_override_material(i) as StandardMaterial3D
				if material and material.albedo_texture:
					found = found or expected[title] in material.albedo_texture.resource_path
		check(found, "%s nie ma tekstury %s" % [title, expected[title]])
	main.queue_free()
	await tree.process_frame
