class_name Fleet
extends Node3D
## Duże statki, które same pływają między wyspami.

## Kolejności nie zmieniaj, bo korzysta z niej zapis gry. Nowy statek dopisz na końcu.
const KINDS: Array[String] = ["pirate", "merchant", "fishing", "longship", "catamaran"]
const OFFSHORE := 75.0  # tyle metrów od brzegu wiodą trasy dookoła wysp
const OFF_DOCK := 62.0  # tu staje statek kupiecki

var chart: SeaChart
var ships: Array[Ship] = []

var _sea: Sea


## Wyspy muszą już stać, dlatego flota powstaje po nich.
func _ready() -> void:
	add_to_group("fleet")
	_sea = Sea.of(get_tree())
	var docks := get_tree().get_nodes_in_group("dock")
	chart = SeaChart.new(_sea, docks, get_tree().get_nodes_in_group("island"))
	for kind in kinds():
		var stops := _stops(kind, docks)
		if stops.size() < 2:
			push_warning("Brak trasy dla statku: %s" % kind.title)
			continue
		var ship := Ship.new()
		ship.name = String(kind.id).capitalize()
		ship.setup(kind, chart, stops)
		add_child(ship)
		ships.append(ship)
		if kind.id == &"fishing":
			var isle := get_parent().get_node(String(kind.island)) as Island
			ship.add_child(MastGulls.create(ship, isle))


## Flota w tym świecie albo null, na przykład w testach samych komnat.
static func of(tree: SceneTree) -> Fleet:
	return tree.get_first_node_in_group("fleet") as Fleet


## Wczytuje je w trakcie gry, a nie razem ze skryptem, bo statki, gracze i łódki znają się nawzajem.
static func kinds() -> Array[ShipKind]:
	var result: Array[ShipKind] = []
	for id in KINDS:
		result.append(load("res://resources/ships/%s.tres" % id))
	return result


func to_save() -> Dictionary:
	var result := {}
	for ship in ships:
		result[String(ship.kind.id)] = ship.to_save()
	return result


func restore(data: Dictionary) -> void:
	for ship in ships:
		ship.restore(data.get(String(ship.kind.id), []))


func find(id: StringName) -> Ship:
	for ship in ships:
		if ship.kind.id == id:
			return ship
	return null


func _stops(kind: ShipKind, docks: Array) -> PackedVector3Array:
	var result := PackedVector3Array()
	match kind.course:
		ShipKind.Course.DOCKS:
			var spots: Array[Vector3] = []
			for dock: Dock in docks:
				spots.append(
					chart.open_spot(dock.to_global(Vector3(0, 0, -Dock.LENGTH - OFF_DOCK)))
				)
			spots.sort_custom(_is_before)
			for spot in spots:
				result.append(spot)
		ShipKind.Course.SEA:
			# Miejsca w połowie drogi między sąsiednimi wyspami.
			var isles := get_tree().get_nodes_in_group("island")
			isles.sort_custom(
				func(a: Node3D, b: Node3D) -> bool: return _is_before(a.position, b.position)
			)
			for i in isles.size():
				var middle: Vector3 = (
					(isles[i].position + isles[(i + 1) % isles.size()].position) / 2
				)
				result.append(chart.open_spot(middle))
		ShipKind.Course.AROUND:
			var isle := get_parent().get_node_or_null(String(kind.island)) as Island
			if isle == null:
				return result
			for i in 8:
				var way := Vector3.FORWARD.rotated(Vector3.UP, -i * TAU / 8)
				var far := Island.SIZE * 0.5
				while far > 40.0 and _sea.depth(isle.position + way * far) > 1.0:
					far -= 5.0
				result.append(chart.open_spot(isle.position + way * (far + OFFSHORE)))
	var path := PackedVector3Array()  # dwa kierunki mogą trafić na to samo miejsce
	for spot in result:
		if spot != Vector3.INF and not path.has(spot):
			path.append(spot)
	return path


## Kolejność dookoła środka świata, żeby trasa się nie krzyżowała.
func _is_before(a: Vector3, b: Vector3) -> bool:
	return atan2(a.z, a.x) < atan2(b.z, b.x)
