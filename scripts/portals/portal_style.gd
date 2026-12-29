class_name PortalStyle
extends Resource
## Wygląd portalu i nazwa miejsca, w którym stoi.

@export var id: StringName
## Nazwa miejsca, którą widać, gdy inny portal na nie wskazuje.
@export var title: String
@export var model: PackedScene
## Kolor światła. Portal, który tu prowadzi, też świeci tym kolorem.
@export var tint: Color = Color.WHITE
@export var cloth: Color = Color.WHITE
## Jak daleko od środka stoją strażnicy: posągi, słupy albo wieże. Zero, gdy ich nie ma.
@export_range(0, 12) var guards: float = 0.0
## Czy krąg ma kamienny próg z podjazdem. W mieście stoi prosto na deskach.
@export var has_sill: bool = true
