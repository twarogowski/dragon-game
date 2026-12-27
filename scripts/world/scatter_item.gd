@tool
class_name ScatterItem
extends Resource
## Jedna rzecz rozsypana po wyspie: roślina, koral albo skała.

@export var model: String = "tuft"
@export_range(0, 20000) var count: int = 100
@export var tint: Color = Color.WHITE
## Kolor kwiatów lub korala; przezroczysty oznacza kolor kwiatów strefy.
@export var accent: Color = Color(0, 0, 0, 0)
@export var scale_from: float = 0.8
@export var scale_to: float = 1.4
## Zakres wysokości terenu w metrach; ujemna oznacza dno morza.
@export var low: float = 3.0
@export var high: float = 40.0
## Jak płasko musi być: 1 to zupełnie płasko, 0 to każda stromizna.
@export_range(0, 1) var flatness: float = 0.8
## Z jakiej odległości widać; 0 oznacza domyślną. Drobiazgom wystarczy kilkadziesiąt metrów.
@export_range(0, 400) var view: float = 0.0
## Czy może rosnąć w wiosce.
@export var in_village: bool = false
