class_name GearView
extends Node
## Pokazuje na postaci i smoku to, co gracz ma na sobie.

const RIDER_PLACES: Dictionary[Item.Slot, StringName] = {
	Item.Slot.HAT: &"Head", Item.Slot.AMULET: &"Torso"
}

@export var rider: Rider

var _shown: Dictionary[Item.Slot, Array] = {}
var _worn: Dictionary[Item.Slot, Item] = {}


func _ready() -> void:
	await rider.ready
	if rider.profile and rider.dragon:
		if not rider.dragon.is_node_ready():
			await rider.dragon.ready
		rider.profile.bag.changed.connect(_refresh)
		rider.model_changed.connect(_dress_again)
		_refresh()


## Nowy model jest goły, więc wszystko trzeba założyć jeszcze raz.
func _dress_again() -> void:
	for parts: Array in _shown.values():
		for part: Node in parts:
			part.queue_free()
	_shown.clear()
	_worn.clear()
	_refresh()


func _refresh() -> void:
	var worn := rider.profile.bag.worn
	for slot: Item.Slot in Item.Slot.values():
		var item: Item = worn.get(slot)
		if _worn.get(slot) == item:
			continue
		_worn[slot] = item
		for old: Node in _shown.get(slot, []):
			old.queue_free()
		_shown.erase(slot)
		if slot == Item.Slot.SWORD:  # miecz widać dopiero w lochu, trzyma go Fighter
			continue
		if slot == Item.Slot.CAPE:
			_dye_cape(item.color if item else rider.look.cape)
		elif item:
			_shown[slot] = _put_on(item)


func _put_on(item: Item) -> Array[Node3D]:
	var parts: Array[Node3D] = []
	if item.is_for_dragon():
		var body: Node3D = rider.dragon.model.get_node("Dragon")
		parts.append(_attach(item.model, body, item.color))
		if item.head_model:
			parts.append(_attach(item.head_model, rider.dragon.model.place(&"Head"), item.color))
	else:
		var view := _attach(item.model, rider.model.place(RIDER_PLACES[item.slot]), item.color)
		if rider.race:
			var is_hat := item.slot == Item.Slot.HAT
			view.scale = rider.race.hat_fit if is_hat else rider.race.amulet_fit
		parts.append(view)
	return parts


func _attach(scene: PackedScene, place: Node3D, color: Color) -> Node3D:
	var view: Node3D = scene.instantiate()
	Prop.paint_model(view, color)
	place.add_child(view)
	return view


func _dye_cape(color: Color) -> void:
	for part: MeshInstance3D in rider.model.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			if part.mesh.surface_get_material(i).resource_name == "cape":
				var material: StandardMaterial3D = part.get_surface_override_material(i)
				if material:
					var light := RiderLook.TEXTURE_LIGHT
					material.albedo_color = color * Color(light, light, light)
