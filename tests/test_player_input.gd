extends TestCase


func _keys(player: PlayerInput) -> Array[int]:
	var keys: Array[int] = []
	for action_name in PlayerInput.ACTIONS:
		for event in InputMap.action_get_events(player.action(action_name)):
			if event is InputEventKey:
				keys.append(event.physical_keycode)
	return keys


func test_every_action_has_a_key() -> void:
	for id in [1, 2]:
		var player := PlayerInput.new(id)
		for action_name in PlayerInput.ACTIONS:
			var full := player.action(action_name)
			check(InputMap.has_action(full), "brak czynności %s" % full)
			check(not InputMap.action_get_events(full).is_empty(), "brak klawisza dla %s" % full)


func test_keys_are_not_shared() -> void:
	var keys := _keys(PlayerInput.new(1)) + _keys(PlayerInput.new(2))
	var expected := PlayerInput.ACTIONS.size() * PlayerInput.PLAYER_COUNT
	check(keys.size() == expected, "oczekiwano %d klawiszy, jest %d" % [expected, keys.size()])
	for key in keys:
		check(keys.count(key) == 1, "klawisz użyty dwa razy: %s" % OS.get_keycode_string(key))


func test_players_move_at_the_same_time() -> void:
	var one := PlayerInput.new(1)
	var two := PlayerInput.new(2)
	set_key(KEY_D, true)
	set_key(KEY_UP, true)
	check(one.move() == Vector2.RIGHT, "gracz 1: %s" % one.move())
	check(two.move() == Vector2.UP, "gracz 2: %s" % two.move())
	set_key(KEY_D, false)
	set_key(KEY_UP, false)
	check(one.move() == Vector2.ZERO and two.move() == Vector2.ZERO, "ruch po puszczeniu")


func test_diagonal_is_not_faster() -> void:
	set_key(KEY_W, true)
	set_key(KEY_D, true)
	check(is_equal_approx(PlayerInput.new(1).move().length(), 1.0), "skos ma inną długość niż 1")
	set_key(KEY_W, false)
	set_key(KEY_D, false)


func test_climb_and_fire_affect_only_their_player() -> void:
	set_key(KEY_L, true)
	set_key(KEY_F, true)
	check(PlayerInput.new(2).climb() == 1.0, "gracz 2 się nie wznosi")
	check(PlayerInput.new(1).climb() == 0.0, "gracz 1 wznosi się klawiszem gracza 2")
	check(PlayerInput.new(1).is_held(&"fire"), "gracz 1 nie zieje ogniem")
	check(not PlayerInput.new(2).is_held(&"fire"), "gracz 2 zieje klawiszem gracza 1")
	set_key(KEY_L, false)
	set_key(KEY_F, false)
