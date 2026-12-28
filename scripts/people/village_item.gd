class_name VillageItem
extends Resource
## Jeden rodzaj budynku lub sprzętu w wiosce i to, gdzie ma stać.

enum Facing { FIRE, AWAY, ANY }

@export var model: PackedScene
@export_range(1, 40) var count: int = 1
## Rozmiar kolizji; zero oznacza, że można przez to przejść.
@export var size: Vector3 = Vector3.ZERO
## Ile wolnego miejsca potrzebuje wokół środka, w metrach.
@export_range(0.2, 15) var room: float = 2.0
## Odległość od ogniska jako część promienia wioski.
@export_range(0, 2) var near: float = 0.4
@export_range(0, 2) var far: float = 0.9
@export var facing: Facing = Facing.FIRE
## Stoi przy łodzi na brzegu zamiast w wiosce.
@export var by_boat: bool = false
## Wysokość, z której leci dym; 0 to brak dymu.
@export_range(0, 10) var smoke_height: float = 0.0
@export var smoke_spot: Vector2 = Vector2.ZERO
