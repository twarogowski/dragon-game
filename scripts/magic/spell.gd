class_name Spell
extends Resource
## Opis czaru. Co czar robi, zapisane jest w Magic, a jego koszt i zasięg tutaj.

@export var id: StringName
@export var title: String
@export var hint: String
@export_range(1, 100) var mana: float = 30.0
@export_range(0.1, 60) var cooldown: float = 1.0
## Zasięg w metrach.
@export_range(0, 40) var reach: float = 8.0
## Ile sekund działa.
@export_range(0, 60) var seconds: float = 0.0
@export var color: Color = Color.WHITE
@export var sound: StringName
