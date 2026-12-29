class_name CrewPost
extends Resource
## Jedna osoba z załogi: kto to jest, gdzie stoi i co robi.

@export var model: PackedScene
@export var look: RiderLook
@export var hat: PackedScene
@export var hat_color: Color = Color.WHITE
## Miejsce na statku; dziób jest po stronie -Z.
@export var spot: Vector3
## Obrót w stopniach, zero to twarzą do dziobu.
@export var turn: float = 0.0
## Zajęcie: stand, steer, row, dance albo talk.
@export var job: StringName = &"stand"
