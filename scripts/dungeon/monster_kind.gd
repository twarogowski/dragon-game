class_name MonsterKind
extends Resource
## Opis jednego rodzaju potwora. Nowy potwór to nowy plik w resources/monsters/.

@export var title: String
@export var model: PackedScene
## Kto rusza kośćmi: RiderModel, SpiderModel albo SlimeModel.
@export var motion: Script = preload("res://scripts/rider_model.gd")
## Tyle metrów nad ziemią unosi się model, np. upiór.
@export_range(0, 1) var hover: float = 0.0
@export_range(0.5, 4) var size: float = 1.0
## Kolor strzępów ubrania.
@export var paint: Color = Color("5b4a6e")
@export_group("Głos")
## Odgłos po przebudzeniu i czasem przed ciosem. Nazwy to pliki z assets/sounds/.
@export var voice: StringName = &"bones"
@export var hurt_sound: StringName = &"bone_hit"
@export var death_sound: StringName = &"bones_fall"
## Mały potwór piszczy wyżej, a wielki mruczy niżej.
@export_range(0.5, 2) var pitch: float = 1.0
@export_group("Walka")
@export_range(1, 200) var health: float = 3.0
@export_range(0.5, 10) var speed: float = 3.0
@export_range(1, 5) var damage: int = 1
@export_range(0.5, 6) var reach: float = 1.7
## Tyle sekund unosi broń, zanim uderzy. Dłużej znaczy łatwiej uciec.
@export_range(0.1, 3) var windup: float = 0.6
@export_range(0.1, 5) var rest: float = 0.9
@export_range(1, 40) var sight: float = 11.0
## Co jeszcze robi cios: frost na chwilę zamraża, fire spowalnia; puste nic.
@export var effect: StringName = &""
@export_group("Strzał")
## Co ile sekund strzela z daleka; zero oznacza, że nie umie.
@export_range(0, 20) var shot_every: float = 0.0
@export var shot_color: Color = Color("ff8a2b")
@export_group("Rozpad")
## Na co się rozpada po pokonaniu, np. na mniejsze szlamy.
@export var splits_into: MonsterKind
@export_range(0, 6) var split_count: int = 2
@export_group("Strażnik")
@export var is_boss: bool = false
## Zamiast uderzać w ziemię, chowa się pod nią i wyskakuje obok gracza.
@export var burrows: bool = false
@export var slam_color: Color = Color("8fe6ff")
## Kogo przywołuje, gdy straci połowę życia.
@export var minion: MonsterKind
@export_range(0, 6) var minion_count: int = 2
@export_group("Nagroda dla każdego gracza")
@export_range(0, 500) var xp: int = 6
@export var coins: Vector2i = Vector2i(2, 5)
@export_range(0, 1) var heart_chance: float = 0.5
