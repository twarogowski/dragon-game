@tool
class_name RuinsStyle
extends Resource
## Opis ruin jednej podniebnej wyspy: opowieść z tablic, strażnicy i skarb.

@export var title: String = "Ruiny Budowniczych"
## ORDER: kolejność podana na kamieniach. ECHO: powtarzanie melodii świateł.
@export_enum("ORDER", "ECHO") var puzzle: int = 0
## Środek ruin na wyspie: x i z.
@export var place := Vector2.ZERO
## Po jednym kawałku opowieści na tablicę, po kolei.
@export_multiline var story: PackedStringArray = []
@export_multiline var story_end: String = ""
@export var guardian: MonsterKind
## Rzecz ze skarbca, której nie ma w sklepach.
@export var reward: Item
@export_range(0, 1000) var coins: int = 150
@export_range(0, 1000) var story_xp: int = 80
@export_range(0, 1000) var vault_xp: int = 60
