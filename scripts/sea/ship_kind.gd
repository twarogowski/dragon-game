class_name ShipKind
extends Resource
## Rodzaj dużego statku: wygląd, rozmiar i trasa.

enum Course { AROUND, DOCKS, SEA }

@export var id: StringName
@export var title: String
@export var model: PackedScene
@export var paint: Color = Color.WHITE
@export var length: float = 20.0
@export var half_width: float = 3.0
@export_range(1.0, 12.0) var speed: float = 6.0
## Jak szybko skręca, w stopniach na sekundę.
@export_range(2.0, 40.0) var turn: float = 12.0
## Dookoła wyspy, od pomostu do pomostu albo po pełnym morzu.
@export var course: Course = Course.AROUND
@export var island: StringName
## Ile sekund stoi w każdym punkcie trasy.
@export var pause: float = 0.0
@export_group("Załoga")
@export var crew: Array[CrewPost] = []
## Słowa do gościa na pokładzie.
@export var greetings: PackedStringArray = []
## Okrzyki do tych, którzy są w pobliżu.
@export var hails: PackedStringArray = []
## Rozmowy, gdy nikogo nie ma blisko.
@export var chatter: PackedStringArray = []
## Piraci: nie zwalniają przed łódkami i nie zapraszają na pokład.
@export var is_hostile: bool = false
@export var trader: PackedScene
@export var trader_spot: Vector3
