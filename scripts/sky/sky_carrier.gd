class_name SkyCarrier
extends Node3D
## Coś, co w powietrznym mieście niesie pieszego: lina albo kosz. Gracz wtedy nie chodzi,
## a jego miejsce wylicza carrier. Węzeł leży w środku miasta, więc liczy w jego układzie.

const STEP_IN := 8.0  # metry na sekundę: gracz wskakuje, zamiast przeskoczyć w jednej klatce

var guests: Array[Rider] = []

var _late: Dictionary[Rider, Vector3] = {}  # ile jeszcze brakuje do właściwego miejsca


func take(rider: Rider) -> void:
	guests.append(rider)
	rider.carrier = self
	rider.velocity = Vector3.ZERO
	rider.is_sprinting = false
	_late[rider] = to_local(rider.global_position) - seat(rider)
	_set_solid(rider, false)


func release(rider: Rider, push: Vector3 = Vector3.ZERO) -> void:
	guests.erase(rider)
	_late.erase(rider)
	rider.carrier = null
	rider.velocity = push
	_set_solid(rider, true)


## Miejsce stóp gracza względem miasta.
func seat(_rider: Rider) -> Vector3:
	return Vector3.ZERO


## Bezpieczne miejsce na deskach, w którym gracz znajdzie się po wczytaniu gry.
func refuge() -> Vector3:
	return Vector3.ZERO


## Czy gracz wisi na rękach.
func is_hanging() -> bool:
	return false


func _hold(delta: float) -> void:
	for rider: Rider in guests.duplicate():
		if not rider.playing:
			release(rider)
			continue
		_late[rider] = _late[rider].move_toward(Vector3.ZERO, STEP_IN * delta)
		rider.global_position = to_global(seat(rider) + _late[rider])


func _set_solid(rider: Rider, solid: bool) -> void:
	(rider.get_node("Shape") as CollisionShape3D).disabled = not solid


## Siatka z desek pomalowana jak reszta miasta.
static func paint(wood: PlankMesh, sight: float) -> Node3D:
	var view := wood.build()
	view.visibility_range_end = sight
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var root := Node3D.new()
	root.add_child(view)
	Prop.paint_model(root, Color("c8443a"))
	return root
