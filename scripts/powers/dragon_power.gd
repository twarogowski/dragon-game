class_name DragonPower
extends Node3D
## Wspólna baza mocy smoka. Moc działa w stożku przed paszczą.
## Nowa moc to nowa scena, dodana w dragon.tscn jako dziecko węzła Mouth.

@export var id: StringName
@export var label: String
@export var color: Color = Color.WHITE
## Zasięg w metrach, bez dołożonych punktów mocy.
@export_range(1, 60) var reach: float = 14.0
## Połowa kąta stożka, w stopniach.
@export_range(1, 80) var spread: float = 14.0

var active: bool = false
## Mnożnik zasięgu i wielkości; 1 to smok bez dołożonych punktów mocy.
var strength: float = 1.0


## Czy moc dosięga celu o podanym promieniu.
func reaches(point: Vector3, radius: float = 1.5) -> bool:
	var local := global_transform.orthonormalized().affine_inverse() * point
	var ahead := -local.z
	if ahead < 0.0 or ahead > reach * strength + radius:
		return false
	return Vector2(local.x, local.y).length() <= ahead * tan(deg_to_rad(spread)) + radius


## Smok, do którego należy ta moc.
func owner_dragon() -> Dragon:
	var above := get_parent()
	while above and not above is Dragon:
		above = above.get_parent()
	return above
