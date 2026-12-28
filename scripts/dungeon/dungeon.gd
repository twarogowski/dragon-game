class_name Dungeon
extends Node3D
## Podziemia: przy każdym wejściu układa komnaty od nowa, a po wyjściu je sprząta.
## Naprawdę wiszą daleko poza światem: pod wyspami jest dno morza, które wypycha wszystko w górę,
## a z daleka kamera nie rysuje ani wysp, ani nieba.

signal entered
signal left
signal announced(text: String, seconds: float)

const VIEW := 85.0  # tak daleko widać w lochu
const DEFEAT_PAUSE := 3.0
const DROP_HEIGHT := 0.15
const CHEST_HEARTS := 2

@export var sun: DirectionalLight3D
@export var cameras: Array[ChaseCamera] = []
@export var save_game: SaveGame
## Zero losuje układ przy każdym wejściu. Inna liczba daje zawsze ten sam, np. w testach.
@export var fixed_seed: int = 0

var kind: DungeonKind
var gate: DungeonGate
var plan: DungeonPlan
var rooms: Array[DungeonRoom] = []
var boss: Monster
var is_won: bool = false
## Klucz do wrót strażnika jest wspólny.
var has_key: bool = false
var party: Array[Rider] = []

var _parts: Node3D
var _far: Array[float] = []
var _defeat: float = 0.0


func is_active() -> bool:
	return kind != null


func enter(new_gate: DungeonGate) -> void:
	if is_active():
		return
	gate = new_gate
	kind = gate.kind
	is_won = false
	has_key = false
	_defeat = 0.0
	party.clear()
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.playing:
			party.append(rider)
	var layout_seed := fixed_seed if fixed_seed else randi()
	_build(DungeonPlan.create(layout_seed, _room_count(layout_seed), party.size()), layout_seed)
	for i in party.size():
		var side := 0.0 if party.size() == 1 else -1.4 + 2.8 * i
		var way := _first_way()
		var spot := rooms[0].global_position + Vector3(-way.z, DROP_HEIGHT, way.x) * side
		spot.y = global_position.y + DROP_HEIGHT
		_move(party[i], Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)), spot))
		party[i].fighter.step_sound = kind.step_sound
		party[i].fighter.enter()
	_look_around(true)
	Sounds.play_on(party[0], &"stone_door", 40.0, 0.0)
	announced.emit(kind.title, 3.0)
	entered.emit()


## Wszyscy wracają przed bramę. Skarby i doświadczenie zostają.
func leave() -> void:
	if not is_active():
		return
	for i in party.size():
		party[i].fighter.leave()
		_move(party[i], gate.doorstep(i))
	kind = null
	boss = null
	rooms.clear()
	_parts.queue_free()
	_parts = null
	_look_around(false)
	save_game.save_soon()
	left.emit()


func room_of(cell: Vector2i) -> DungeonRoom:
	return rooms[plan.cells.keys().find(cell)]


func room_at(point: Vector3) -> DungeonRoom:
	for room in rooms:
		if room.contains(point, 1.0):
			return room
	return null


func _physics_process(delta: float) -> void:
	if not is_active():
		return
	if party.all(func(rider: Rider) -> bool: return rider.fighter.is_down):
		if _defeat == 0.0:
			announced.emit("Wracacie na powierzchnię. Skarby zostają!", DEFEAT_PAUSE)
		_defeat += delta
		if _defeat > DEFEAT_PAUSE:
			leave()


func _room_count(layout_seed: int) -> int:
	return kind.room_count.x + posmod(layout_seed, kind.room_count.y - kind.room_count.x + 1)


func _first_way() -> Vector3:
	var side := rooms[0].doors[0]
	return Vector3(side.x, 0, side.y)


## Co robić teraz: tekst w rogu ekranu.
func advice() -> String:
	if is_won:
		return "Wyjście czeka!"
	return "Macie klucz!\nOtwórzcie wrota." if has_key else kind.goal


func _build(new_plan: DungeonPlan, layout_seed: int) -> void:
	plan = new_plan
	_parts = Node3D.new()
	add_child(_parts)
	rooms.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = layout_seed
	var decks: Dictionary[DungeonPlan.Kind, Array] = {}
	var own_cell := _cell_for_own_room(rng)
	for cell in plan.cells:
		var what := plan.cells[cell]
		var is_own := cell == own_cell and what == DungeonPlan.Kind.ROOM
		var scene := kind.own_room if is_own else _draw_room(what, decks, rng)
		var room: DungeonRoom = scene.instantiate()
		room.cell = cell
		for next: Vector2i in plan.links[cell]:
			room.doors.append(next - cell)
		room.position = Vector3(cell.x, 0, cell.y) * DungeonRoom.CELL
		room.dress(kind)
		_parts.add_child(room)
		if plan.secret - cell in room.doors:
			room.hidden_door = plan.secret - cell
		_turn_to_door(room, what)
		room.build(kind)
		rooms.append(room)
		_wake_life(room)
	# Przed walką ze strażnikiem można odzyskać siły.
	var lair := room_of(plan.boss)
	for along: float in [-3.6, 3.6]:
		_leave_heart(lair.to_global(lair.by_wall(lair.doors[0], along, 1.8)))
	_add_exit(rooms[0], rooms[0].by_wall(-rooms[0].doors[0], 0.0, 2.6))
	DungeonFitter.fit(self)


func _cell_for_own_room(rng: RandomNumberGenerator) -> Vector2i:
	var free: Array[Vector2i] = []
	for cell in plan.cells:
		if plan.cells[cell] == DungeonPlan.Kind.ROOM:
			free.append(cell)
	if kind.own_room == null or free.is_empty():
		return plan.boss
	return free[rng.randi() % free.size()]


## Losuje komnatę danego rodzaju. Powtarza się dopiero, gdy pokażą się wszystkie inne.
func _draw_room(
	what: DungeonPlan.Kind, decks: Dictionary[DungeonPlan.Kind, Array], rng: RandomNumberGenerator
) -> PackedScene:
	if decks.get(what, []).is_empty():
		var deck: Array[PackedScene] = []
		match what:
			DungeonPlan.Kind.START:
				deck = [kind.start_room]
			DungeonPlan.Kind.BOSS:
				deck = [kind.boss_room]
			DungeonPlan.Kind.SECRET:
				deck = [kind.secret_room]
			DungeonPlan.Kind.PUZZLE:
				deck = kind.puzzle_rooms.duplicate()
			DungeonPlan.Kind.DUO:
				deck = kind.duo_rooms.duplicate()
			_:
				deck = kind.rooms.duplicate()
		decks[what] = deck
	return decks[what].pop_at(rng.randi() % decks[what].size())


## Skarb ze skrzyni dostaje każdy grający. Skrzynia także leczy.
func open_loot(loot: Chest.Loot) -> void:
	for rider in party:
		rider.fighter.heal(CHEST_HEARTS)
	if loot == Chest.Loot.SWORD:
		_give_swords()
		return
	var coins := randi_range(kind.chest_coins.x, kind.chest_coins.y)
	var potion: Item = kind.potions.pick_random() if not kind.potions.is_empty() else null
	for rider in party:
		rider.profile.bag.coins += coins
		if potion:
			rider.profile.bag.put(potion, rider.profile.bag.count(potion) + 1)
	if loot == Chest.Loot.KEY:
		has_key = true
		announced.emit("Klucz do wrót strażnika!", 4.0)
	elif potion:
		announced.emit("%d monet i %s" % [coins, potion.title.to_lower()], 3.0)
	else:
		announced.emit("Monety: %d" % coins, 3.0)


## Każdy dostaje najsłabszy miecz, którego jeszcze nie ma, i od razu bierze go do ręki.
func _give_swords() -> void:
	var found: Array[String] = []
	for rider in party:
		var bag := rider.profile.bag
		var missing := kind.swords.filter(func(item: Item) -> bool: return bag.count(item) == 0)
		if missing.is_empty():
			bag.coins += kind.secret_coins
			continue
		var sword: Item = missing[0]
		bag.put(sword, 1)
		var old: Item = bag.worn.get(Item.Slot.SWORD)
		if old == null or old.sword_power < sword.sword_power:
			bag.wear(sword)
		if sword.title not in found:
			found.append(sword.title)
	announced.emit(" i ".join(found) + "!" if not found.is_empty() else "Mnóstwo monet!", 4.0)


## Komnata strażnika ma tron na północy; obracamy jej wnętrze tyłem do wejścia.
func _turn_to_door(room: DungeonRoom, what: DungeonPlan.Kind) -> void:
	if what != DungeonPlan.Kind.BOSS:
		return
	var door := room.doors[0]
	var turn := Basis(Vector3.UP, atan2(door.x, door.y))
	for thing in room.get_children():
		if thing is Node3D:
			thing.transform = Transform3D(turn) * thing.transform


func _wake_life(room: DungeonRoom) -> void:
	for spot: MonsterSpot in room.find_children("*", "MonsterSpot"):
		if spot.only_for_two and party.size() < 2:
			continue
		var monster := Monster.create(spot.kind, party.size())
		monster.transform = _parts.global_transform.affine_inverse() * spot.global_transform
		monster.position.y += DROP_HEIGHT
		_parts.add_child(monster)
		if monster.kind.is_boss:
			boss = monster


func _add_exit(room: DungeonRoom, spot: Vector3) -> void:
	var way_out := DungeonExit.new()
	way_out.dungeon = self
	room.add_child(way_out)
	way_out.position = spot


## Wywołuje je każdy pokonany potwór, także przywołany.
func reward(monster: Monster) -> void:
	for rider in party:
		rider.profile.gain_xp(monster.kind.xp)
		rider.profile.bag.coins += randi_range(monster.kind.coins.x, monster.kind.coins.y)
	if randf() < monster.kind.heart_chance:
		_leave_heart(monster.global_position)
	if monster == boss:
		_win()


func _leave_heart(spot: Vector3) -> void:
	var heart := HeartDrop.new()
	_parts.add_child(heart)
	heart.global_position = Vector3(spot.x, global_position.y, spot.z)


func _win() -> void:
	is_won = true
	boss = null
	var lair := room_of(plan.boss)
	# Bez strażnika przywołane potwory też się rozpadają.
	for monster: Monster in get_tree().get_nodes_in_group("monster"):
		if lair.contains(monster.global_position):
			monster.take_hit(monster.max_health)
	for rider in party:
		rider.profile.gain_xp(kind.reward_xp)
		rider.profile.bag.coins += kind.reward_coins
	_add_exit(lair, Vector3.ZERO)
	Sounds.announce(self, &"quest_done", -4.0)
	announced.emit(kind.finish_text, 5.0)


func _move(rider: Rider, place: Transform3D) -> void:
	rider.velocity = Vector3.ZERO
	rider.global_transform = place
	rider.reset_physics_interpolation()


## Pod ziemią gaśnie słońce, a kamery widzą blisko i w mroku.
func _look_around(underground: bool) -> void:
	sun.visible = not underground
	if _far.is_empty():
		for camera in cameras:
			_far.append(camera.far)
	for i in cameras.size():
		cameras[i].far = VIEW if underground else _far[i]
		cameras[i].environment = _gloom() if underground else null
		cameras[i].snap()


func _gloom() -> Environment:
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = kind.fog
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = kind.ambient
	air.ambient_light_energy = kind.ambient_energy
	air.fog_enabled = true
	air.fog_light_color = kind.fog
	air.fog_density = 0.03
	return air
