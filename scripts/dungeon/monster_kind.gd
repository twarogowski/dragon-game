class_name MonsterKind
extends Resource
## Opis jednego rodzaju potwora. Nowy potwór to nowy plik w resources/monsters/.

@export var title: String
@export var model: PackedScene
@export_range(0.5, 4) var size: float = 1.0
## Kolor strzępów ubrania.
@export var paint: Color = Color("5b4a6e")
@export_group("Walka")
@export_range(1, 200) var health: float = 3.0
@export_range(0.5, 10) var speed: float = 3.0
@export_range(1, 5) var damage: int = 1
@export_range(0.5, 6) var reach: float = 1.7
## Tyle sekund unosi broń, zanim uderzy. Dłużej znaczy łatwiej uciec.
@export_range(0.1, 3) var windup: float = 0.6
@export_range(0.1, 5) var rest: float = 0.9
@export_range(1, 40) var sight: float = 11.0
@export_group("Strażnik")
@export var is_boss: bool = false
## Kogo przywołuje, gdy straci połowę życia.
@export var minion: MonsterKind
@export_range(0, 6) var minion_count: int = 2
@export_group("Nagroda dla każdego gracza")
@export_range(0, 500) var xp: int = 6
@export var coins: Vector2i = Vector2i(2, 5)
@export_range(0, 1) var heart_chance: float = 0.5
