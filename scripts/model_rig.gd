class_name ModelRig
extends RefCounted
## Szkielet modelu z pliku .glb: obraca kości i daje miejsca, do których można coś przyczepić.
## Kości mają osie modelu, więc obrót zero to poza, w której model zbudowano.

var skeleton: Skeleton3D

var _bones: Dictionary[StringName, int] = {}


func _init(model: Node) -> void:
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in skeleton.get_bone_count():
		_bones[StringName(skeleton.get_bone_name(i))] = i


func has(bone: StringName) -> bool:
	return _bones.has(bone)


func turn(bone: StringName, rotation: Quaternion) -> void:
	skeleton.set_bone_pose_rotation(_bones[bone], rotation)


func resize(bone: StringName, size: float) -> void:
	skeleton.set_bone_pose_scale(_bones[bone], Vector3.ONE * size)


## Węzeł, który porusza się razem z kością. Dla tej samej kości zawsze ten sam.
func place(bone: StringName) -> Node3D:
	var old: Node3D = skeleton.get_node_or_null(NodePath(bone))
	if old:
		return old
	var spot := BoneAttachment3D.new()
	spot.name = bone
	skeleton.add_child(spot)
	spot.bone_name = bone
	return spot
