class_name FlightSettings
extends Resource
## Wszystkie liczby, od których zależy, jak lata smok. Zmieniaj je w pliku
## resources/dragon_flight.tres (w edytorze: kliknij plik i użyj Inspektora).

@export_group("Prędkość")
## Prędkość lotu bez trzymania klawiszy.
@export_range(0, 40) var cruise_speed: float = 11.0
## Prędkość przy trzymaniu „do przodu”.
@export_range(1, 80) var max_speed: float = 24.0
## Dodatkowa prędkość przy nurkowaniu.
@export_range(0, 60) var dive_bonus: float = 14.0
## Jak szybko smok przyspiesza i hamuje.
@export_range(1, 60) var acceleration: float = 14.0

@export_group("Skręcanie i wysokość")
## Skręt w stopniach na sekundę.
@export_range(10, 300) var turn_speed: float = 95.0
@export_range(1, 40) var climb_speed: float = 11.0
@export_range(1, 60) var dive_speed: float = 16.0
@export_range(5, 300) var max_height: float = 70.0

@export_group("Na ziemi")
@export_range(1, 20) var walk_speed: float = 6.0
@export_range(1, 60) var gravity: float = 25.0

@export_group("Wygląd lotu")
## Przechył w zakręcie, w stopniach.
@export_range(0, 80) var bank_angle: float = 38.0
## Pochylenie przy wznoszeniu i nurkowaniu, w stopniach.
@export_range(0, 80) var pitch_angle: float = 32.0
