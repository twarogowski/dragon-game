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
## Komnata, której nie ma w innych lochach. Trafia się przy każdym wejściu, dokładnie raz.
@export var own_room: PackedScene
@export var boss_room: PackedScene
## Komnaty z zagadką, która otwiera dalszą drogę.
@export var puzzle_rooms: Array[PackedScene] = []
## Komnaty z zadaniem dla dwóch. W pojedynkę nie pojawiają się nigdy.
@export var duo_rooms: Array[PackedScene] = []
## Komnata za popękaną ścianą.
@export var secret_room: PackedScene
## Najmniej i najwięcej komnat, razem ze startową i komnatą strażnika.
@export var room_count: Vector2i = Vector2i(6, 8)

@export_group("Wygląd")
@export var wall_texture: String = "masonry"
@export var floor_texture: String = "flagstone"
## Komnaty są wspólne dla lochów: przedmiot lub potwór z krypty zamienia się na miejscowy.
@export var props: Dictionary[PackedScene, PackedScene] = {}
@export var monsters: Dictionary[MonsterKind, MonsterKind] = {}
## Kolor ognia lub gazu, który bucha zamiast kolców; przezroczysty zostawia kolce.
@export var jet_color: Color = Color.TRANSPARENT
## Co świeci na dnie dołów, np. lawa; przezroczysty oznacza zwykłe dno.
@export var pit_color: Color = Color.TRANSPARENT
@export var wall_color: Color = Color.WHITE
@export var floor_color: Color = Color.WHITE
@export var torch_color: Color = Color("ff9a48")
@export var ambient: Color = Color("5a6a9c")
@export var fog: Color = Color("0a0c16")
@export_range(0, 1) var ambient_energy: float = 0.1

@export_group("Dźwięki")
## Tło całego lochu i odgłos kroków jeźdźca.
@export var ambience: StringName = &"cave"
@export var step_sound: StringName = &"step_stone"

@export_group("Nagroda dla każdego gracza")
@export_range(0, 5000) var reward_xp: int = 120
@export_range(0, 5000) var reward_coins: int = 80

@export_group("Skrzynie, dla każdego gracza")
@export var chest_coins: Vector2i = Vector2i(12, 25)
@export var potions: Array[Item] = []
## Miecze z ukrytej komnaty, od najsłabszego. Kto ma już wszystkie, dostaje monety.
@export var swords: Array[Item] = []
@export_range(0, 5000) var secret_coins: int = 60
