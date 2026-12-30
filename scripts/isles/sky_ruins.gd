class_name SkyRuins
extends Node3D
## Ruiny Budowniczych na podniebnej wyspie: cztery kryształy do zapalenia we właściwej kolejności,
## dwaj kamienni strażnicy, skarbiec i tablice z opowieścią.

## Coś się wydarzyło i gracz ma to przeczytać na swoim ekranie.
signal told(rider: Rider, text: String, seconds: float)
## Postęp, który warto zapisać.
signal changed

const ARCH: PackedScene = preload("res://assets/models/ruin_arch.glb")
const BROKEN_ARCH: PackedScene = preload("res://assets/models/ruin_arch_b.glb")
const SPIRE: PackedScene = preload("res://assets/models/ruin_spire.glb")
const STONE: PackedScene = preload("res://assets/models/ruin_stone.glb")
const NEAR := 15.0
const FIGHT_REACH := 27.0  # kto odejdzie dalej, ten kończy walkę
const HEARING := 45.0
const GIVE_UP := 3.0  # tyle sekund bez nikogo do walki i strażnicy wracają na miejsca
const WAKE_ALONE := 2.5
const WAKE_WITH_FRIEND := 12.0  # tyle czasu ma kolega, żeby pomóc wstać
const TABLET_ROOM := 9.0
const SIGHT := 150.0

var isle: SkyIsle
var style: RuinsStyle
var crystals: Array[RuinCrystal] = []
var tablets: Array[RuinTablet] = []
var guards: Array[Monster] = []
var vault := RuinVault.new()
## Kolejność znaków, od pierwszego. Podpowiadają ją kamienie wokół ruin.
var order: Array[int] = [0, 1, 2, 3]
var is_fighting: bool = false
var is_solved: bool = false
var are_guards_beaten: bool = false

## Miejsca, na których nic nie rośnie: x, z i promień, względem środka wyspy.
var footprints: Array[Vector3] = []

var _lit: int = 0
var _alone: float = 0.0
var _down: Dictionary[Rider, float] = {}
var _greeted: Array[Rider] = []
## Kto walczy w tych ruinach. Na drugiej wyspie mogą walczyć inni.
var _fighters: Array[Rider] = []
var _hoops: Array[Node3D] = []


func _init(new_isle: SkyIsle) -> void:
	isle = new_isle
	style = isle.style.ruins
	name = "Ruins"
	order.shuffle()


func _ready() -> void:
	var front := _front()
	_put(vault, 0.0, 0.0, 0.0)
	vault.looted.connect(_share_treasure)
	var signs: Array[int] = [0, 1, 2, 3]
	signs.shuffle()
	for i in 4:
		var crystal := RuinCrystal.new(self, signs[i])
		crystals.append(crystal)
		_put(crystal, 6.5, front + (i + 0.5) * TAU / 4)
		_add_clue(i, front + i * TAU / 4 + 0.42)
		_put_spire(front + (i + 0.5) * TAU / 4)
	_put_arch(ARCH, front)
	_put_arch(BROKEN_ARCH, front + PI)
	for side: float in [-1.0, 1.0]:
		_add_guard(front + side * 0.3)
	var spots := _tablet_spots()
	for i in mini(style.story.size(), spots.size()):
		var tablet := RuinTablet.new(self, i)
		tablets.append(tablet)
		footprints.append(Vector3(spots[i].x, spots[i].y, 3.6))
		add_child(tablet)
		var spot := spots[i]
		tablet.position = Vector3(spot.x, isle.ground.height(spot.x, spot.y) - 0.05, spot.y)
		tablet.rotation.y = atan2(spot.x, spot.y) if spot.length() > 1.0 else 0.0


func _physics_process(delta: float) -> void:
	var riders := _riders()
	var is_seen := riders.any(func(rider: Rider) -> bool: return _gap(rider) < SIGHT)
	for guard in guards:
		guard.process_mode = PROCESS_MODE_INHERIT if is_seen else PROCESS_MODE_DISABLED
	for hoop in _hoops:
		hoop.rotate_y(delta * 0.4)
	for rider in riders:
		_greet(rider)
		_watch_fighter(rider, delta)
	if is_fighting:
		_alone = _alone + delta if _fighters.is_empty() else 0.0
		if _alone > GIVE_UP:
			_reset_fight()


## Gracz dotknął kryształu. Zła kolejność gasi wszystkie, a pierwszy dobry budzi strażników.
func light(crystal: RuinCrystal) -> void:
	if is_solved or is_fighting or crystal.is_lit:
		return
	if crystal.sign_id != order[_lit]:
		_darken()
		Sounds.play_on(crystal, &"land", 40.0, 0.0)
		_tell_all("To nie ta kolejność. Policz kropki na kamieniach wokół ruin.", 4.0)
		return
	crystal.is_lit = true
	_lit += 1
	Sounds.play_on(crystal, &"ring", 60.0, -2.0)
	if _lit == order.size():
		_solve()
	elif not are_guards_beaten:
		_wake_guards()


## Co gracz może zrobić z tym kryształem.
func prompt(_crystal: RuinCrystal) -> String:
	return "zapal kryształ"


func may_touch() -> bool:
	return not is_fighting


func read(tablet: RuinTablet) -> void:
	var was_read := tablet.is_read
	tablet.is_read = true
	var found := tablets.filter(func(one: RuinTablet) -> bool: return one.is_read).size()
	var text := (
		"„%s”\nTablica %d z %d" % [style.story[tablet.index], tablet.index + 1, tablets.size()]
	)
	Sounds.play_on(tablet, &"magic", 30.0, -10.0)
	if not was_read and found == tablets.size():
		text += "\n%s" % style.story_end
		for rider in _riders():
			rider.profile.gain_xp(style.story_xp)
		Sounds.announce(self, &"quest_done", -4.0)
	elif not was_read:
		text += "  (znalezione: %d)" % found
	for rider in _riders():
		if rider.global_position.distance_to(tablet.global_position) < NEAR:
			told.emit(rider, text, 9.0)
	if not was_read:
		changed.emit()


func to_save() -> Dictionary:
	var known: Array[int] = []
	for tablet in tablets:
		if tablet.is_read:
			known.append(tablet.index)
	return {
		"beaten": are_guards_beaten,
		"solved": is_solved,
		"looted": vault.chest.is_open,
		"read": known,
	}


func restore(data: Dictionary) -> void:
	var known: Array = data.get("read", [])
	for tablet in tablets:  # liczby z pliku JSON są ułamkowe
		tablet.is_read = known.any(func(index: Variant) -> bool: return index == tablet.index)
	is_solved = data.get("solved", false) == true
	if is_solved or data.get("beaten", false) == true:
		are_guards_beaten = true
		for guard in guards:
			guard.queue_free()
		guards.clear()
	if is_solved:
		for crystal in crystals:
			crystal.is_lit = true
		vault.open(true)
		vault.chest.is_open = data.get("looted", false) == true


## Wita w ruinach raz na wizytę i mówi, co tu robić.
func _greet(rider: Rider) -> void:
	if is_solved or is_fighting or rider in _greeted or rider.mount or not rider.is_on_floor():
		return
	if _gap(rider) < NEAR:
		_greeted.append(rider)
		told.emit(rider, "%s\n%s" % [style.title, _advice()], 5.0)


func _advice() -> String:
	return "Zapal kryształy po kolei. Kolejność znajdziesz na kamieniach."


func _after_fight() -> void:
	_tell_all("Strażnicy pokonani! Zapal pozostałe kryształy.", 4.0)


func _wake_guards() -> void:
	is_fighting = true
	_alone = 0.0
	for guard in guards:
		if _riders().size() == 1:
			guard.max_health = guard.kind.health * Monster.SOLO_HEALTH
		guard.health = guard.max_health
		guard.add_to_group("monster")
		guard.wake()
	_tell_all("Kamienni strażnicy się budzą!", 3.0)


## Kto jest blisko i pieszo, ten walczy. Kto odszedł, odleciał albo wygrał, chowa miecz.
func _watch_fighter(rider: Rider, delta: float) -> void:
	var fighter := rider.fighter
	if not fighter.is_outside:
		_fighters.erase(rider)
	var is_here := (
		is_fighting
		and rider.mount == null
		and rider.sailor.boat == null
		and _gap(rider) < FIGHT_REACH
	)
	if fighter.is_down and rider in _fighters:
		_down[rider] = _down.get(rider, 0.0) + delta
		var has_friend := _riders().any(
			func(other: Rider) -> bool:
				return other != rider and other in _fighters and not other.fighter.is_down
		)
		if _down[rider] > (WAKE_WITH_FRIEND if has_friend else WAKE_ALONE):
			_carry_to_meadow(rider)
		return
	_down.erase(rider)
	if is_here and not fighter.active:
		fighter.enter(true)
		_fighters.append(rider)
	elif not is_here and rider in _fighters:
		_dismiss(rider)


func _dismiss(rider: Rider) -> void:
	_fighters.erase(rider)
	rider.fighter.leave()


## Przegrany budzi się na łące i nic nie traci.
func _carry_to_meadow(rider: Rider) -> void:
	_down.erase(rider)
	_dismiss(rider)
	var meadow := isle.style.clearings[1]
	var side := 1.5 * rider.player_id
	var spot := Vector3(meadow.x + side, 0.0, meadow.y)
	spot.y = isle.ground.height(spot.x, spot.z) + 0.3
	rider.velocity = Vector3.ZERO
	rider.global_position = isle.to_global(spot)
	rider.reset_physics_interpolation()
	told.emit(rider, "Budzisz się na łące. Strażnicy znów zamienili się w posągi.", 4.0)


## Strażnicy wracają na miejsca i zdrowieją, a kryształy gasną.
func _reset_fight() -> void:
	is_fighting = false
	_darken()
	for guard in guards:
		guard.queue_free()
	guards.clear()
	var front := _front()
	for side: float in [-1.0, 1.0]:
		_add_guard(front + side * 0.3)


func _on_guard_died(guard: Monster) -> void:
	guards.erase(guard)
	for rider in _riders():
		if _gap(rider) < HEARING:
			rider.profile.gain_xp(guard.kind.xp)
			rider.profile.bag.coins += randi_range(guard.kind.coins.x, guard.kind.coins.y)
	if guards.is_empty():
		is_fighting = false
		are_guards_beaten = true
		for rider: Rider in _fighters.duplicate():  # leżący wstaje, bo jest już bezpiecznie
			_dismiss(rider)
		_down.clear()
		_after_fight()
		changed.emit()


func _solve() -> void:
	is_solved = true
	vault.open()
	Sounds.announce(self, &"level_up", -6.0)
	_tell_all("Skarbiec się otwiera!", 3.0)
	changed.emit()


## Skarb dostają obaj gracze, nawet gdy jeden akurat nie gra.
func _share_treasure() -> void:
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		var bag := rider.profile.bag
		bag.coins += style.coins
		rider.profile.gain_xp(style.vault_xp)
		if bag.count(style.reward) == 0:
			bag.put(style.reward, 1)
	Sounds.announce(self, &"quest_done", -4.0)
	_tell_all("%s i %d monet! Skarb czeka w plecaku." % [style.reward.title, style.coins], 6.0)
	changed.emit()


func _darken() -> void:
	_lit = 0
	for crystal in crystals:
		crystal.is_lit = false


func _tell_all(text: String, seconds: float) -> void:
	for rider in _riders():
		if _gap(rider) < HEARING:
			told.emit(rider, text, seconds)


func _riders() -> Array[Rider]:
	var found: Array[Rider] = []
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.playing:
			found.append(rider)
	return found


func _gap(rider: Rider) -> float:
	return rider.global_position.distance_to(vault.global_position)


## Kierunek z ruin na łąkę do lądowania: tam stoi brama.
func _front() -> float:
	var meadow := isle.style.clearings[1]
	return (Vector2(meadow.x, meadow.y) - style.place).angle()


## Stawia rzecz w danej odległości i kierunku od środka ruin, przodem do niego albo od niego.
func _put(thing: Node3D, away: float, angle: float, turn: float = 0.0) -> void:
	var spot := style.place + Vector2.from_angle(angle) * away
	thing.position = Vector3(spot.x, isle.ground.height(spot.x, spot.y), spot.y)
	thing.rotation.y = -angle - PI / 2 + turn
	add_child(thing)
	footprints.append(Vector3(spot.x, spot.y, 2.6 if away > 0.0 else 4.5))


func _put_arch(model: PackedScene, angle: float) -> void:
	var arch := Prop.create(model, Vector3.ZERO, Color.WHITE)
	for side: float in [-1.0, 1.0]:
		var leg := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.3, 6.0, 1.1)
		leg.shape = box
		leg.position = Vector3(3.35 * side, 2.0, 0)
		arch.add_child(leg)
	_put(arch, 14.0, angle)
	var key: Node3D = arch.find_child("Ring", true, false)
	if key:
		_hoops.append(key)


func _put_spire(angle: float) -> void:
	var spire := Prop.create(SPIRE, Vector3(1.4, 8.0, 1.4), Color.WHITE)
	_put(spire, 14.0, angle)
	_hoops.append(spire.find_child("Ring", true, false))


## Kamień z rysunkiem: kropki mówią, który po kolei jest ten znak.
func _add_clue(index: int, angle: float) -> void:
	var stone := Prop.create(STONE, Vector3(1.6, 2.6, 0.5), Color.WHITE)
	_put(stone, 11.5, angle, PI)
	var drawing := MeshInstance3D.new()
	drawing.mesh = RuneSign.row([order[index]], 0.85)
	drawing.position = Vector3(0, 1.75, -0.225)
	var dots := MeshInstance3D.new()
	dots.mesh = RuneSign.dots(index + 1, 0.2)
	dots.position = Vector3(0, 0.95, -0.225)
	for part: MeshInstance3D in [drawing, dots]:
		part.rotation.y = PI  # rysunki patrzą na -Z, tam gdzie przód kamienia
		part.material_override = RuneSign.paint()
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stone.add_child(part)


func _add_guard(angle: float) -> void:
	var guard := Monster.create(style.guardian, 2)
	guards.append(guard)
	_put(guard, 10.5, angle)
	guard.remove_from_group("monster")  # posągu nie da się zranić, dopóki śpi
	guard.died.connect(_on_guard_died.bind(guard))


## Dwie tablice stoją w ruinach, a reszta czeka rozrzucona po wyspie, jak najdalej od siebie.
func _tablet_spots() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for side: float in [-1.0, 1.0]:
		spots.append(style.place + Vector2.from_angle(_front() + PI / 2 * side) * 13.5)
	while spots.size() < style.story.size():
		var best := Vector2.INF
		var best_gap := TABLET_ROOM
		for i in 400:
			var spot := Vector2.from_angle(i * 2.4) * sqrt(i / 400.0) * isle.style.radius * 0.9
			var gap := INF
			for other in spots:
				gap = minf(gap, other.distance_to(spot))
			if gap > best_gap and _is_open(spot):
				best_gap = gap
				best = spot
		if best == Vector2.INF:
			break
		spots.append(best)
	return spots


func _is_open(spot: Vector2) -> bool:
	var ground := isle.ground
	if ground.reach(spot.x, spot.y) > 0.8 or ground.water_gap(spot) < 3.0:
		return false
	if ground.normal(spot.x, spot.y).y < 0.92 or ground.height(spot.x, spot.y) > 6.0:
		return false
	for gap in isle.style.clearings:
		if spot.distance_to(Vector2(gap.x, gap.y)) < gap.z * 0.8:
			return false
	return true
