@tool
class_name ClimateZone
extends Resource
## Strefa klimatyczna: kolory i roślinność. Nowa kraina to nowy plik w resources/world/.

@export_group("Kolory")
@export var grass_tint: Color = Color.WHITE
@export var sand_tint: Color = Color.WHITE
@export var rock_tint: Color = Color.WHITE
@export var leaf_tint: Color = Color.WHITE
@export var pine_tint: Color = Color("5f8f6a")

@export_group("Wysokości w metrach")
@export_range(0, 20) var beach_height: float = 2.6
@export_range(0, 300) var snow_height: float = 68.0
## Powyżej tej wysokości zamiast drzew liściastych rosną sosny.
@export_range(0, 300) var pine_height: float = 20.0
@export_range(0, 300) var tree_limit: float = 55.0

@export_group("Roślinność")
@export_range(0, 3000) var tree_count: int = 620
@export_range(0, 3000) var bush_count: int = 420
@export_range(0, 2000) var boulder_count: int = 170
