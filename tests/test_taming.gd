extends TestCase

var main: Node
var one: Rider


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	one = main.get_node("World/Rider1")
	await steps(30)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _tap(key: Key) -> void:
	set_key(key, true)
	await steps(2)
	set_key(key, false)
	await steps(2)


func test_wary_dragon_refuses_rider() -> void:
	await _start()
	await _tap(KEY_E)
	check(one.mount == null, "nieufny smok pozwolił wsiąść")
	check(one.dragon.taming.trust == 0, "zaufanie urosło bez ryby")
	await _stop()


func test_fish_build_trust_until_rider_can_mount() -> void:
	await _start()
	var taming := one.dragon.taming
	one.profile.fish = taming.fish_needed + 1
	for i in taming.fish_needed:
		check(not one.can_mount(), "za wcześnie na wsiadanie")
		await _tap(KEY_E)
	check(taming.is_tame(), "zaufanie: %d" % taming.trust)
	check(one.profile.fish == 1, "zostało ryb: %d" % one.profile.fish)
	check(one.profile.rider.xp > 0, "brak doświadczenia za karmienie")
	await _tap(KEY_E)
	check(one.mount == one.dragon, "oswojony smok nie pozwolił wsiąść")
	check(one.profile.fish == 1, "wsiadanie zużyło rybę")
	await _stop()


func test_sprinting_scares_wary_dragon() -> void:
	await _start()
	var taming := one.dragon.taming
	one.profile.fish = 1
	set_key(KEY_W, true)
	set_key(KEY_F, true)
	await steps(5)
	set_key(KEY_W, false)
	set_key(KEY_F, false)
	check(taming.is_scared(), "smok się nie spłoszył")
	await _tap(KEY_E)
	check(taming.trust == 0 and one.profile.fish == 1, "spłoszony smok zjadł rybę")
	await steps(int(taming.scare_time * 60) + 10)
	check(not taming.is_scared(), "smok boi się bez końca")
	await _stop()


func test_tame_dragon_is_not_scared() -> void:
	await _start()
	one.dragon.taming.tame_now()
	one.dragon.taming.scare()
	check(not one.dragon.taming.is_scared(), "oswojony smok się boi")
	await _stop()
