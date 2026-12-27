class_name DragonSkin
extends Resource
## Wygląd smoka. Nowy smok to nowy plik .tres z innymi materiałami.

@export var scales: Material
@export var belly: Material
@export var membrane: Material
@export var horn: Material
@export var eye: Material


## Podmienia materiały modelu według ich nazw z pliku dragon.glb.
func apply_to(model: Node) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node
		for i in part.mesh.get_surface_count():
			var slot := part.mesh.surface_get_material(i).resource_name
			part.set_surface_override_material(i, get(slot))
