@tool
class_name ClimateZone
extends Resource
## Strefa klimatyczna: kolory i roślinność. Nowa kraina to nowy plik w resources/world/.

@export_group("Kolory")
@export var grass_tint: Color = Color.WHITE
@export var sand_tint: Color = Color.WHITE
@export var rock_tint: Color = Color.WHITE
## 0 to skała porośnięta mchem, 1 to zupełnie naga.
@export_range(0, 1) var bare_rock: float = 0.0
## Tekstura urwisk: warstwowa skała albo zastygła lawa.
@export_enum("cliff", "basalt") var cliff_texture: String = "cliff"
## Ile opadłych liści leży na ziemi.
@export_range(0, 1) var litter: float = 0.0
@export var leaf_tint: Color = Color.WHITE
@export var pine_tint: Color = Color("5f8f6a")

## Kolor kwiatów i owoców.
@export var flower_tint: Color = Color("ff5d7a")

@export_group("Wysokości w metrach")
@export_range(0, 20) var beach_height: float = 2.6
@export_range(0, 300) var snow_height: float = 68.0
## Powyżej tej wysokości zamiast drzew liściastych rosną sosny.
@export_range(0, 300) var pine_height: float = 20.0
@export_range(0, 300) var tree_limit: float = 55.0

## Od jakiej wysokości nad plażą rosną drzewa; ujemna wpuszcza palmy na plażę.
@export_range(-3, 10) var tree_from: float = 0.6

@export_group("Roślinność")
## Nazwy modeli z assets/models/: drzewo na nizinach i krzak.
@export var tree_model: String = "tree"
@export var bush_model: String = "bush"
@export_range(0, 3000) var tree_count: int = 620
@export_range(0, 3000) var bush_count: int = 420
@export_range(0, 2000) var boulder_count: int = 170

## Wszystko inne, co rozsypujemy po wyspie.
@export var extras: Array[ScatterItem] = []

@export_group("Rzeka")
@export var river_color: Color = Color("3f9fb8")
## 0 to zamarznięta rzeka.
@export_range(0, 3) var river_speed: float = 1.0

@export_group("Zima")
## Ile gór lodowych pływa wokół wyspy.
@export_range(0, 300) var iceberg_count: int = 0
## Ile kryształów lodu wyrasta na lądzie.
@export_range(0, 1000) var crystal_count: int = 0

@export_group("Pogoda")
## Co zawsze unosi się w powietrzu: liście albo ogniki. Może być puste.
@export var air: PackedScene
## Co pada z chmur; puste oznacza deszcz.
@export var falling: PackedScene
## Co słychać w tej krainie w dzień i w nocy; nazwy plików z assets/sounds/.
@export var day_sound: StringName
@export var night_sound: StringName
## Czy stale wyje tu mroźny wiatr.
@export var windy: bool = false
## Czy pada już z samych chmur, a nie tylko w czasie opadów.
@export var drizzles: bool = false
