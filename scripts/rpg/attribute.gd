class_name Attribute
extends Resource
## Jedna cecha postaci, np. siła. Sam opis; wartość gracza przechowuje Growth.

@export var id: StringName
@export var label: String
## Co daje ta cecha. Gracz widzi ten tekst na karcie postaci.
@export var hint: String
@export_range(1, 10) var start: int = 3
