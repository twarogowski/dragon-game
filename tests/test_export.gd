extends TestCase
## Pilnuje błędów, których nie widać w edytorze, a psują zbudowaną grę.


## Bez [editable] eksport wyrzuca z paczki węzły dołożone do środka wczytanego modelu.
func test_changed_models_are_marked_as_editable() -> void:
	var broken: PackedStringArray = []
	for path in _scenes("res://scenes"):
		var text := FileAccess.get_file_as_string(path)
		for inside in _changed_instances((load(path) as PackedScene).get_state()):
			if not text.contains('[editable path="%s"]' % inside):
				broken.append("%s: %s" % [path, inside])
	check(broken.is_empty(), "sceny z brakującym [editable]: %s" % ", ".join(broken))


func test_every_system_has_an_export_preset() -> void:
	var presets := ConfigFile.new()
	check(presets.load("res://export_presets.cfg") == OK, "ustawienia eksportu się wczytują")
	var platforms: Array[String] = []
	for section in presets.get_sections():
		if presets.has_section_key(section, "platform"):
			platforms.append(presets.get_value(section, "platform"))
	check(platforms.has("Windows Desktop"), "jest eksport na Windows")
	check(platforms.has("Linux"), "jest eksport na Linuksa")


func _changed_instances(state: SceneState) -> Array[String]:
	var instances: Array[String] = []
	var changed: Array[String] = []
	for i in range(1, state.get_node_count()):
		var path := str(state.get_node_path(i)).trim_prefix("./")
		for instance in instances:
			var is_deeper := path.trim_prefix(instance + "/").contains("/")
			if path.begins_with(instance + "/") and is_deeper and not changed.has(instance):
				changed.append(instance)
		if state.get_node_instance(i) != null:
			instances.append(path)
	return changed


func _scenes(folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".tscn"):
			found.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		found.append_array(_scenes(folder.path_join(inner)))
	return found
