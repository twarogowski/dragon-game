class_name Race
extends Resource
## Rasa jeźdźca: wygląd i małe premie. Nowa rasa to nowy plik w resources/races/.

@export var id: StringName
@export var title: String
## Co ta rasa umie, prostym zdaniem na ekranie wyboru.
@export var hint: String
@export var model: PackedScene
## Stroje kolejnych graczy, żeby dało się ich odróżnić.
@export var looks: Array[RiderLook] = []

@export_group("Premie")
## 1 oznacza brak premii, 1.25 to o jedną czwartą więcej.
@export_range(0.5, 2.0) var jump: float = 1.0
@export_range(0.5, 2.0) var mana: float = 1.0
@export_range(0.5, 2.0) var stamina: float = 1.0
@export_range(0.5, 2.0) var experience: float = 1.0
## Ile razy krócej i słabiej zatacza się po ciosie.
@export_range(0.5, 4.0) var toughness: float = 1.0

@export_group("Dopasowanie rzeczy")
## Powiększenie czapek i amuletów, żeby pasowały do głowy i tułowia.
@export var hat_fit: Vector3 = Vector3(1.1, 1.0, 1.1)
@export var amulet_fit: Vector3 = Vector3.ONE
