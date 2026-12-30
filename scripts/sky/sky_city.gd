class_name SkyCity
extends AnimatableBody3D
## Powietrzne miasto pod balonami. Płynie po pętli obok wysp i wiezie wszystko, co na nim stoi.

const HEIGHT := 95.0  # rynek nad morzem
const REACH := 95.0  # tyle metrów od rynku kończy się miasto
const TITLE := "Podniebna Przystań"
## Miejsca nad morzem; postoje wypadają przy kolejnych wyspach.
const WAY: PackedVector2Array = [
	Vector2(190, 220),
	Vector2(400, 130),
	Vector2(700, -150),
	Vector2(740, -430),
	Vector2(320, -600),
	Vector2(-90, -440),
	Vector2(-330, -310),
	Vector2(-690, 180),
	Vector2(-480, 520),
	Vector2(-150, 690),
	Vector2(110, 620)
]
const STOPS: PackedInt32Array = [0, 1, 3, 5, 7, 9]

@export var day: DayCycle

var layout := SkyLayout.new()
var furniture := SkyFurniture.new(self)
var route := SkyRoute.new(WAY, STOPS)
## O ile miasto przesunęło się w ostatnim kroku.
var drift: Vector3 = Vector3.ZERO
## Ktoś już tu był, więc miasto widać na mapie z każdej odległości.
var is_known: bool = false
var rescue := SkyRescue.new()
var plight := SkyPlight.new()
var mayor: SkyMayor


func _init() -> void:
	sync_to_physics = false
	add_to_group("sky_city")
	add_child(rescue)
	add_child(plight)


## Mieszkańcy są gotowi przed miastem, więc platformy i domy muszą stanąć jeszcze wcześniej.
func _enter_tree() -> void:
	if furniture.blocks.is_empty():
		global_position = route.place() + Vector3.UP * HEIGHT
		SkyBuilder.new(layout, self).build()
		furniture.build(day)


func _physics_process(delta: float) -> void:
	var before := global_position
	route.advance(delta)
	global_position = _place()
	drift = global_position - before


func discover() -> void:
	is_known = true


func to_save() -> Dictionary:
	return {"route": route.to_save(), "known": is_known, "plight": plight.to_save()}


func restore(data: Dictionary) -> void:
	route.restore(data.get("route", []))
	is_known = bool(data.get("known", false))
	plight.restore(data.get("plight", {}))
	global_position = _place()
	reset_physics_interpolation()


func _place() -> Vector3:
	return route.place() + Vector3.UP * (HEIGHT - plight.depth)


## Miasto w tym świecie albo null, na przykład w testach samych komnat.
static func of(tree: SceneTree) -> SkyCity:
	return tree.get_first_node_in_group("sky_city") as SkyCity


## Wysokość desek pod punktem świata albo -INF, gdy pod nim nic nie ma.
func ground_at(point: Vector3, inset: float = 0.0) -> float:
	var ground := layout.height_at(point - global_position, inset)
	return ground + global_position.y if ground > SkyLayout.VOID else -INF


## Czy ktoś stoi na mieście albo tuż nad nim.
func carries(point: Vector3) -> bool:
	var ground := ground_at(point)
	return point.y > ground - 0.6 and point.y < ground + 4.0
