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

## Promień płaskiego miejsca na szczycie, gdzie stoi znicz i ląduje smok.
@export_range(0, 30) var summit_radius: float = 7.0

## Promień krateru na pierwszej górze; 0 oznacza zwykły szczyt.
@export_range(0, 60) var crater_radius: float = 0.0
@export_range(0, 60) var crater_depth: float = 12.0
## Skąd wypływa rzeka; dalej sama znajduje drogę w dół. Zero oznacza brak rzeki.
@export var river_start: Vector2 = Vector2.ZERO
## Skąd wypływa lawa; zero oznacza brak lawy.
@export var lava_start: Vector2 = Vector2.ZERO
## Plaża z czarnego piasku: x, y i promień.
@export var black_beach: Vector3 = Vector3.ZERO

## Nazwa do pamięci podręcznej terenu; kształty z plików używają ścieżki pliku.
var id: String = ""

var _summits := PackedFloat32Array()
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
	_summits.clear()
	for peak in peaks:
		_summits.append(_rough_height(peak.x, peak.y) - 4.0)


## Wysokość terenu w danym miejscu; morze ma wysokość 0.
func height(x: float, z: float) -> float:
	var ground := _rough_height(x, z)
	for i in _summits.size():
		if i == 0 and crater_radius > 0.0:
			ground = _with_crater(ground, x, z)
			continue
		var away := Vector2(x - peaks[i].x, z - peaks[i].y).length()
		if away < summit_radius * 2.0:
			ground = lerpf(
				_summits[i], ground, smoothstep(summit_radius, summit_radius * 2.0, away)
			)
	return ground


func _with_crater(ground: float, x: float, z: float) -> float:
	var away := Vector2(x - peaks[0].x, z - peaks[0].y).length() / crater_radius
	var bowl := _summits[0] - crater_depth * (1.0 - smoothstep(0.35, 1.0, away))
	return lerpf(bowl, ground, smoothstep(1.0, 1.5, away))


func _rough_height(x: float, z: float) -> float:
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


func is_summit(x: float, z: float) -> bool:
	for peak in peaks:
		var free := maxf(summit_radius, crater_radius)
		if Vector2(x - peak.x, z - peak.y).length() < free * 1.6:
			return true
	return false
