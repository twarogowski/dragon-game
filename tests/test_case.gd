class_name TestCase
extends RefCounted
## Baza testów. Każda metoda "test_*" w pliku tests/test_*.gd uruchamia się osobno.

var tree: SceneTree
var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


## Czeka podaną liczbę kroków fizyki (60 kroków to sekunda gry).
func steps(count: int) -> void:
	for i in count:
		await tree.physics_frame


## Udaje wciśnięcie lub puszczenie klawisza (położenie jak na klawiaturze QWERTY).
func set_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## Usuwa zapis testowy razem z kopią, którą gra wczytałaby przy następnym uruchomieniu.
func forget_save(path: String) -> void:
	for ending: String in ["", SaveFile.BACKUP, ".nowy", ".stary"]:
		if FileAccess.file_exists(path + ending):
			DirAccess.remove_absolute(path + ending)


## Opisy wszystkich lochów z resources/dungeons/.
static func dungeon_kinds() -> Array[DungeonKind]:
	var found: Array[DungeonKind] = []
	for file in ResourceLoader.list_directory("res://resources/dungeons/"):
		found.append(load("res://resources/dungeons/" + file))
	return found
