class_name Culture
extends Resource
## Mieszkańcy jednej krainy: wygląd, zachowanie i to, co mówią.

@export var id: StringName
@export var title: String
## Modele i pasujące do nich stroje; mieszkańcy dostają je po kolei.
@export var models: Array[PackedScene] = []
@export var looks: Array[RiderLook] = []
## Wrogi lud atakuje obcych, a od czasu do czasu bije się między sobą.
@export var hostile: bool = false
@export var greetings: PackedStringArray = []
@export var shouts: PackedStringArray = []
@export var party: PackedStringArray = []

@export_group("Budynki")
@export var house: PackedScene
@export var house_size: Vector3 = Vector3(5, 4, 6)
@export var boat: PackedScene
@export var items: Array[VillageItem] = []
## Fragment ogrodzenia wokół wioski; puste oznacza wioskę otwartą.
@export var fence: PackedScene
## Czy tkaniny mają polinezyjski wzór tapa.
@export var tapa: bool = false
@export var paint: Color = Color("b3392f")
