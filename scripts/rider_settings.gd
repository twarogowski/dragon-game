class_name RiderSettings
extends Resource
## Jak porusza się jeździec. Zmieniaj w pliku resources/rider_movement.tres.

@export_range(1, 20) var walk_speed: float = 4.5
@export_range(1, 40) var sprint_speed: float = 8.5
## Skręt w stopniach na sekundę.
@export_range(30, 400) var turn_speed: float = 170.0
## Wysokość skoku w metrach.
@export_range(0.2, 20) var jump_height: float = 1.3
@export_range(1, 60) var gravity: float = 22.0
## Przez ile sekund jeździec może biec bez odpoczynku.
@export_range(0.5, 60) var stamina: float = 4.0
## Z jakiej odległości można wsiąść na smoka.
@export_range(1, 20) var mount_distance: float = 5.0
