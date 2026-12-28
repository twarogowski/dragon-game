class_name DungeonRoom
extends Node3D
## Komnata lochu. Nowa komnata to nowa scena w scenes/rooms/: ustaw w niej wielkość, przedmioty
## (DungeonProp) i potwory (MonsterSpot). Mury, przejścia i pochodnie dobuduje gra.

const CELL := 34.0  # odstęp między środkami sąsiednich komnat

@export var size: Vector2 = Vector2(20, 20)
## Ile pochodni wisi na każdej ścianie; przy przejściu wiszą po obu jego stronach.
@export_range(0, 2) var torches: int = 1

var cell: Vector2i
var doors: Array[Vector2i] = []
## Przejście do ukrytej komnaty; zero, gdy go nie ma. Nie wisi przy nim żadna pochodnia.
var hidden_door := Vector2i.ZERO


## Zamienia wystrój i potwory na te z danego lochu. Wywołaj przed dodaniem do sceny.
func dress(look: DungeonKind) -> void:
	for prop: DungeonProp in find_children("*", "DungeonProp"):
		prop.model = look.props.get(prop.model, prop.model)
	for spot: MonsterSpot in find_children("*", "MonsterSpot"):
		spot.kind = look.monsters.get(spot.kind, spot.kind)
	for spikes: Spikes in find_children("*", "Spikes"):
		spikes.jet_color = look.jet_color


## Wywołaj po dodaniu do sceny.
func build(look: DungeonKind) -> void:
	var holes: Array[Rect2] = []
	for trap: Trapdoor in find_children("*", "Trapdoor"):
		holes.append(DungeonShell.snap(size, trap.area()))
		trap.fit(holes[-1], look)
	add_child(
		DungeonShell.build(
			global_position,
			size,
			doors,
			(Vector2(CELL, CELL) - size) / 2 + Vector2(0.02, 0.02),
			look,
			holes
		)
	)
	for side: Vector2i in DungeonPlan.SIDES:
		_hang_torches(side, look)


func contains(point: Vector3, margin := 0.0) -> bool:
	var local := point - global_position
	return absf(local.x) < size.x / 2 + margin and absf(local.z) < size.y / 2 + margin


## Ściana bez przejścia, np. na wyjście; pierwsza wolna.
func blank_side() -> Vector2i:
	for side: Vector2i in DungeonPlan.SIDES:
		if side not in doors:
			return side
	return Vector2i.DOWN


## Miejsca na skrzynie i dźwignie, od pierwszego.
func loot_spots() -> Array[Node]:
	return find_children("*", "LootSpot")


## Miejsce przy ścianie, odsunięte od niej o gap.
func by_wall(side: Vector2i, along: float, gap: float) -> Vector3:
	var out := Vector3(side.x, 0, side.y)
	var far := (size.x if side.x != 0 else size.y) / 2 - gap
	return out * far + out.cross(Vector3.UP) * along


func _hang_torches(side: Vector2i, look: DungeonKind) -> void:
	if torches == 0 or side == hidden_door:
		return
	var is_door := side in doors
	# Przy przejściu pochodnia wskazuje drogę, a na pustych ścianach wisi co druga.
	if not is_door and torches == 1 and (side.x + side.y + cell.x + cell.y) % 2 == 0:
		return
	var places: Array[float] = [3.4 if is_door or torches == 2 else 0.0]
	if torches == 2:
		places.append(-places[0])
	for along in places:
		var torch := WallTorch.new()
		torch.color = look.torch_color
		add_child(torch)
		torch.position = by_wall(side, along, 0.05) + Vector3.UP * 2.3
		torch.rotation.y = atan2(side.x, side.y)
