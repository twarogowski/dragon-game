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
## Promień pnia, w który można wejść; 0 oznacza, że przez roślinę się przechodzi.
@export_range(0, 3) var trunk: float = 0.0
## 0 to rośliny rozrzucone wszędzie, 1 to gęste zagajniki jednego gatunku.
@export_range(0, 1) var grove: float = 0.0
## Pływa po wodzie zamiast rosnąć na dnie.
@export var floating: bool = false
## Rośnie tylko nad rzeką.
@export var by_river: bool = false
## Czy może rosnąć w wiosce.
@export var in_village: bool = false
