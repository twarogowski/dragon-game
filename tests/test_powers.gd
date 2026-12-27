extends TestCase

var main: Node
var one: Dragon
var two: Dragon


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	one = main.get_node("World/Dragon1")
	two = main.get_node("World/Dragon2")
	for id in [1, 2]:
		var rider: Rider = main.get_node("World/Rider%d" % id)
		rider.dragon.taming.tame_now()
		rider.mount_up()
	await steps(20)


func _stop() -> void:
	set_key(KEY_F, false)
	main.free()
	PowerEffects.allowed = true
	await tree.process_frame


## Ustawia drugiego smoka przed paszczą pierwszego i zieje.
func _attack(count: int) -> void:
	two.global_position = one.global_position + Vector3(0, 0, -11)
	set_key(KEY_F, true)
	await steps(count)
	set_key(KEY_F, false)


func test_dragons_start_with_different_powers_and_switch() -> void:
	await _start()
	check(one.breath.id == &"fire" and two.breath.id == &"lightning", "złe moce na start")
	set_key(KEY_R, true)
	await steps(3)
	set_key(KEY_R, false)
	check(one.breath.id == &"lightning", "moc się nie zmieniła")
	check(two.breath.id == &"lightning", "zmieniła się moc drugiego smoka")
	one.next_power()
	check(one.breath.id == &"fire", "moce nie wracają do początku")
	await _stop()


func test_fire_singes_and_wears_off() -> void:
	await _start()
	await _attack(10)
	check(two.effects.is_burned(), "ogień nie działa na drugiego smoka")
	check(
		not one.effects.is_burned() and not one.pilot.effects.is_burned(), "smok osmalił sam siebie"
	)
	check(two.effects.speed_factor() < 1.0, "osmalony smok nie zwolnił")
	await steps(200)
	check(not two.effects.is_burned(), "osmalenie nie mija")
	await _stop()


func test_shock_cannot_be_chained_forever() -> void:
	await _start()
	one.next_power()
	await _attack(10)
	check(two.effects.is_shocked(), "iskry nie działają")
	set_key(KEY_F, true)
	await steps(100)
	check(not two.effects.is_shocked(), "nie da się uciec przed porażeniem")
	await _stop()


func test_power_has_range_and_direction() -> void:
	await _start()
	var mouth := one.breath.global_position
	var ahead := -one.breath.global_basis.z
	check(one.breath.reaches(mouth + ahead * 6.0), "nie sięga przed siebie")
	check(not one.breath.reaches(mouth - ahead * 6.0), "sięga do tyłu")
	check(not one.breath.reaches(mouth + ahead * 40.0), "sięga za daleko")
	one.breath.strength = 4.0
	check(one.breath.reaches(mouth + ahead * 40.0), "siła mocy nie zwiększa zasięgu")
	await _stop()


func test_hitting_players_can_be_turned_off() -> void:
	await _start()
	PowerEffects.allowed = false
	await _attack(10)
	check(not two.effects.is_burned(), "wyłączone moce dalej działają")
	await _stop()
