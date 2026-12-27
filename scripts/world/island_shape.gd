@tool
class_name IslandShape
extends Resource
## Kształt wyspy. Góry ustawisz listą: x i y to położenie na mapie, z to wysokość,
## a w to promień podstawy.

@export var noise_seed: int = 7
## Promień lądu w metrach.
@export_range(50, 1000) var radius: float = 235.0
@export var peaks: Array[Vector4] = [
	Vector4(-20, -120, 92, 105),
	Vector4(-150, -20, 58, 75),
	Vector4(120, -90, 64, 80),
	Vector4(140, 75, 44, 65),
	Vector4(-85, 120, 50, 70),
]
## Równina startowa: x, y, wysokość, promień.
@export var meadow: Vector4 = Vector4(0, 35, 5, 60)

var _coast := FastNoiseLite.new()
var _hills := FastNoiseLite.new()
var _ridges := FastNoiseLite.new()


## Trzeba wywołać przed height(), żeby ustawić szum.
func prepare() -> void:
	for noise: FastNoiseLite in [_coast, _hills, _ridges]:
		noise.seed = noise_seed
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_coast.frequency = 0.008
	_hills.frequency = 0.014
	_ridges.frequency = 0.022
	_ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridges.fractal_octaves = 3


## Wysokość terenu w danym miejscu; morze ma wysokość 0.
func height(x: float, z: float) -> float:
	var shore := Vector2(x, z).length() / radius + _coast.get_noise_2d(x, z) * 0.22
	var land := smoothstep(1.05, 0.62, shore)
	var ground := lerpf(-9.0, 6.0, land) + _hills.get_noise_2d(x, z) * 7.0 * land
	for peak in peaks:
		var away := Vector2(x - peak.x, z - peak.y).length() / peak.w
		if away < 1.0:
			var slope := pow(1.0 - away, 1.7)
			var rough := 1.0 + _ridges.get_noise_2d(x, z) * 0.38 * smoothstep(0.0, 0.35, away)
			ground += peak.z * slope * rough * land
	var near := Vector2(x - meadow.x, z - meadow.y).length() / meadow.w
	return lerpf(meadow.z, ground, smoothstep(0.55, 1.0, near))
