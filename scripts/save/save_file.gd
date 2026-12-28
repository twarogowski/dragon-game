class_name SaveFile
extends RefCounted
## Plik zapisu na dysku. Zwykły JSON, bo zasób Godota z obcego pliku mógłby uruchomić kod.
## Nowy plik zastępuje stary dopiero wtedy, gdy jest cały, a poprzedni zostaje jako kopia.

const VERSION := 1
const BACKUP := ".kopia"

var path: String
## Fałsz, gdy plik pochodzi z nowszej wersji gry: nie wolno go wtedy nadpisać.
var can_write: bool = true


func _init(new_path: String) -> void:
	path = new_path


## Zapisany stan albo pusty słownik. Gdy główny plik jest uszkodzony, czyta kopię.
func read() -> Dictionary:
	for name: String in [path, path + BACKUP]:
		if not FileAccess.file_exists(name):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(name)) != OK or not json.data is Dictionary:
			push_warning("Nie da się odczytać zapisu: %s" % name)
			continue
		var data: Dictionary = json.data
		if int(data.get("version", 0)) > VERSION:
			push_warning("Zapis pochodzi z nowszej wersji gry: %s" % name)
			can_write = false
			return {}
		return data
	return {}


func write(data: Dictionary) -> bool:
	if not can_write:
		return false
	data["version"] = VERSION
	var fresh := path + ".nowy"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if file.get_error() != OK:
		return false
	# Uszkodzony plik nie może zająć miejsca dobrej kopii.
	if _is_whole(path) and not _move(path, path + BACKUP):
		return false
	return _move(fresh, path)


## Zaczyna od nowa: ostatni dobry zapis zostaje na dysku z końcówką „.stary”.
func retire() -> bool:
	if not can_write:
		return false
	var good := path if _is_whole(path) else path + BACKUP
	if FileAccess.file_exists(good) and not _move(good, path + ".stary"):
		return false
	for name: String in [path, path + BACKUP]:
		if FileAccess.file_exists(name) and DirAccess.remove_absolute(name) != OK:
			return false
	return true


static func _is_whole(name: String) -> bool:
	if not FileAccess.file_exists(name):
		return false
	return JSON.new().parse(FileAccess.get_file_as_string(name)) == OK


static func _move(from: String, to: String) -> bool:
	return DirAccess.rename_absolute(from, to) == OK
