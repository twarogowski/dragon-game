@tool
class_name SeaSettings
extends Resource
## Wygląd morza. Zmieniaj w pliku resources/world/calm_sea.tres.

## Wysokość falowania: 0 to gładka tafla, 1 to spokojne morze, 2 to sztorm.
@export_range(0, 3) var wave_height: float = 1.0
## Siła przyboju przy plaży.
@export_range(0, 2) var surf: float = 1.0
@export_range(0, 2) var foam: float = 1.0
@export var deep_color: Color = Color("07304a")
@export var shallow_color: Color = Color("35b8b0")
