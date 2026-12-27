extends TestCase


func _growth(path: String = "res://resources/rpg/dragon.tres") -> Growth:
	return Growth.new(load(path), load("res://resources/rpg/growth_rules.tres"))


func test_xp_carries_over_to_next_level() -> void:
	var growth := _growth()
	growth.add_xp(growth.xp_to_next() + 5)
	check(growth.level == 2 and growth.xp == 5, "poziom %d, xp %d" % [growth.level, growth.xp])
	check(growth.points == growth.rules.points_per_level, "punkty: %d" % growth.points)


func test_big_reward_gives_many_levels_and_signals() -> void:
	var growth := _growth()
	var levels: Array[int] = []
	growth.leveled_up.connect(func(level: int) -> void: levels.append(level))
	growth.add_xp(growth.rules.xp_to_next(1) + growth.rules.xp_to_next(2))
	check(levels == [2, 3], "awanse: %s" % [levels])


func test_level_and_attribute_have_limits() -> void:
	var growth := _growth()
	growth.add_xp(1_000_000)
	check(growth.level == growth.rules.max_level, "poziom %d" % growth.level)
	var points := growth.points
	growth.add_xp(1000)
	check(growth.points == points and growth.xp == 0, "rozwój po maksymalnym poziomie")
	while growth.raise(&"speed"):
		pass
	check(growth.value(&"speed") == growth.rules.max_attribute, "szybkość ponad limit")


func test_cannot_raise_without_points() -> void:
	var growth := _growth()
	check(not growth.raise(&"power"), "cecha urosła bez punktów")
	check(growth.gained(&"power") == 0 and growth.points == 0, "wartości się zmieniły")


func test_negative_xp_is_ignored() -> void:
	var growth := _growth()
	growth.add_xp(-50)
	check(growth.level == 1 and growth.xp == 0, "ujemne doświadczenie zmieniło postać")


func test_sheets_have_unique_described_attributes() -> void:
	for path: String in ["res://resources/rpg/dragon.tres", "res://resources/rpg/human.tres"]:
		var sheet: CharacterSheet = load(path)
		var ids: Array[StringName] = []
		for attribute in sheet.attributes:
			check(attribute.label != "" and attribute.hint != "", "brak opisu: %s" % attribute.id)
			check(attribute.id not in ids, "powtórzona cecha: %s" % attribute.id)
			ids.append(attribute.id)
		check(ids.size() == 4, "%s: %d cech" % [path, ids.size()])
