class_name DungeonKind
extends Resource
## Opis jednego lochu: komnaty, kolory i nagrody. Nowy loch to nowy plik w resources/dungeons/.

@export var id: StringName
@export var title: String
@export var goal: String
@export var finish_text: String = "Loch zdobyty!"
## Napis przy bramie, np. „zejdź do krypty”.
@export var enter_text: String = "zejdź do lochu"

@export_group("Komnaty")
@export var start_room: PackedScene
@export var rooms: Array[PackedScene] = []
@export var boss_room: PackedScene
## Najmniej i najwięcej komnat, razem ze startową i komnatą strażnika.
@export var room_count: Vector2i = Vector2i(6, 8)

@export_group("Wygląd")
@export var wall_color: Color = Color.WHITE
@export var floor_color: Color = Color.WHITE
@export var torch_color: Color = Color("ff9a48")
@export var ambient: Color = Color("5a6a9c")
@export var fog: Color = Color("0a0c16")

@export_group("Nagroda dla każdego gracza")
@export_range(0, 5000) var reward_xp: int = 120
@export_range(0, 5000) var reward_coins: int = 80
