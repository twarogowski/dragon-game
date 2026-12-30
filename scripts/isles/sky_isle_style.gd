@tool
class_name SkyIsleStyle
extends Resource
## Opis podniebnej wyspy: kształt, kolory i rośliny. Nowa wyspa to nowy plik w resources/isles/.

@export var title: String = "Podniebna Wyspa"
## Gdzie wisi: x i z na mapie świata, y to wysokość łąki nad morzem.
@export var place: Vector3 = Vector3(345, 118, -250)
@export_range(1, 999999) var noise_seed: int = 1
@export_range(30, 120) var radius: float = 66.0
## Jak głęboko sięga skała pod łąką.
@export_range(10, 90) var depth: float = 52.0
## Wzniesienia o płaskim szczycie: x, z, wysokość i promień szczytu.
@export var hills: Array[Vector4] = []
## Ile metrów w poziomie zajmuje stok.
@export_range(2, 30) var slope: float = 11.0
## Staw: x, z i promień. Strumień płynie z niego do krawędzi w stronę fall_angle.
@export var pond: Vector3 = Vector3(26, 12, 8)
@export_range(0, 360) var fall_angle: float = 20.0
## Miejsca bez drzew i krzaków: x, z i promień.
@export var clearings: Array[Vector3] = []
@export var climate: ClimateZone
## Ruiny obcej cywilizacji albo null. Druga polana to łąka, na której budzi się przegrany.
@export var ruins: RuinsStyle
## Dzikie smoki tej wyspy.
@export var dragons: Array[DragonLook] = []
