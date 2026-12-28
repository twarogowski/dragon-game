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
## Co robią rękami przy ognisku: hula albo cheer.
@export var dance: StringName = &"hula"
## Prezent przy pierwszym spotkaniu; zero monet oznacza rybę.
@export_range(0, 50) var gift_coins: int = 0
## Okrzyk po wygranej.
@export var victory: PackedStringArray = ["Ha, ha, ha!"]
## Co mówią, gdy gracz ich zagadnie; kolejne zdania lecą po kolei.
@export var stories: PackedStringArray = []
## Rozmowy dwóch mieszkańców: pytanie i odpowiedź rozdzielone znakiem |.
@export var talks: PackedStringArray = []

@export_group("Dźwięki")
## Muzyka przy ognisku i okrzyki; nazwy plików z assets/sounds/. Puste oznacza ciszę.
@export var music: StringName
@export var shout_sound: StringName
@export var victory_sound: StringName

@export_group("Wojownicy")
## Model i strój obrońców wioski; puste oznacza, że nikt jej nie broni.
@export var warrior: PackedScene
@export var warrior_look: RiderLook
@export_range(0, 20) var warriors: int = 0

@export_group("Budynki")
@export var house: PackedScene
@export var house_size: Vector3 = Vector3(5, 4, 6)
## Inne domy, na zmianę z podstawowym.
@export var other_houses: Array[VillageItem] = []
@export var boat: PackedScene
@export var items: Array[VillageItem] = []
## Fragment ogrodzenia wokół wioski; puste oznacza wioskę otwartą.
@export var fence: PackedScene
## Czy tkaniny mają polinezyjski wzór tapa.
@export var tapa: bool = false
@export var paint: Color = Color("b3392f")
