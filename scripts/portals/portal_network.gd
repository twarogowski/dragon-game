class_name PortalNetwork
extends Node
## Łączy portale: budzi je przy graczach, wybiera im cele i przenosi tych, którzy przez nie przejdą.

signal woken(portal: Portal)
signal travelled(rider: Rider, from: Portal, to: Portal)

const WAKE_ON_FOOT := 24.0
const WAKE_IN_FLIGHT := 45.0
const TALK_ON_FOOT := 14.0  # z tak bliska można zmienić cel
const TALK_IN_FLIGHT := 90.0
const WATCH := 60.0
const LONGEST_STEP := 5.0  # większy skok w jednym kroku to przeniesienie, a nie przejście
const CHEST := Vector3(0, 1.1, 0)

var portals: Array[Portal] = []

## Portal, przy którym jest gracz, i miejsce gracza względem niego w poprzednim kroku.
var _seen_at: Dictionary[Rider, Portal] = {}
var _seen_spot: Dictionary[Rider, Vector3] = {}


func _init() -> void:
	add_to_group("portal_network")


func _ready() -> void:
	for portal in portals:
		portal.woke_up.connect(_on_woke_up.bind(portal))


## Sieć w tym świecie albo null, na przykład w testach samych komnat.
static func of(tree: SceneTree) -> PortalNetwork:
	return tree.get_first_node_in_group("portal_network") as PortalNetwork


func _physics_process(_delta: float) -> void:
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.playing and not rider.fighter.is_underground() and rider.sailor.boat == null:
			_watch(rider)
		else:
			_forget(rider)


## Obudzony portal, któremu gracz może zmienić cel, także z grzbietu lecącego smoka, albo null.
static func beside(rider: Rider) -> Portal:
	var network := of(rider.get_tree())
	return network.near(rider) if network else null


func near(rider: Rider) -> Portal:
	if (
		rider.fighter.is_underground()
		or rider.sailor.boat
		or (rider.mount and not rider.mount.is_flying())
	):
		return null
	var portal := _nearest(rider.global_position)
	if portal == null or portal.state != Portal.State.OPEN:
		return null
	var reach := TALK_IN_FLIGHT if rider.mount else TALK_ON_FOOT
	return portal if portal.global_position.distance_to(rider.global_position) < reach else null


## Obudzone portale, do których można przejść z podanego.
func targets_of(portal: Portal) -> Array[Portal]:
	return portals.filter(
		func(other: Portal) -> bool: return other != portal and other.state == Portal.State.OPEN
	)


## Ustawia w kręgu następne miejsce.
func turn(portal: Portal) -> void:
	var goals := targets_of(portal)
	if goals.size() > 1:
		Sounds.play_on(portal, &"portal_turn", 60.0, -4.0)
	if not goals.is_empty():
		portal.point_at(goals[(goals.find(portal.target) + 1) % goals.size()])


## Który portal dokąd prowadzi. Same nazwy, bo miejsca zawsze wynikają ze świata.
func to_save() -> Dictionary:
	var saved := {}
	for portal in portals:
		if portal.state != Portal.State.ASLEEP:
			saved[String(portal.name)] = String(portal.target.name) if portal.target else ""
	return saved


func restore(data: Dictionary) -> void:
	for portal in portals:
		if data.has(String(portal.name)):
			portal.open_now()
	for portal in portals:
		var goals := targets_of(portal)
		if portal.state != Portal.State.OPEN or goals.is_empty():
			continue
		var wanted: String = str(data.get(String(portal.name), ""))
		var found := goals.filter(func(p: Portal) -> bool: return String(p.name) == wanted)
		portal.point_at(goals[0] if found.is_empty() else found[0])
	for portal in portals:
		if portal.state == Portal.State.OPEN:
			await portal.take_photo()


func _watch(rider: Rider) -> void:
	var body: Node3D = rider.mount if rider.mount else rider
	var here := body.global_position + CHEST
	var portal := _nearest(here)
	if portal == null or portal.global_position.distance_to(here) > WATCH:
		_forget(rider)
		return
	var is_flying := rider.mount != null and rider.mount.is_flying()
	var reach := WAKE_IN_FLIGHT if is_flying else WAKE_ON_FOOT
	if portal.state == Portal.State.ASLEEP and portal.global_position.distance_to(here) < reach:
		portal.wake()
		portal.take_photo()
		woken.emit(portal)
	# Liczy się miejsce względem kręgu, bo krąg miasta płynie razem z nim.
	var spot := portal.to_local(here)
	var before: Vector3 = _seen_spot.get(rider, spot)
	var is_same: bool = _seen_at.get(rider) == portal
	_seen_at[rider] = portal
	_seen_spot[rider] = spot
	if is_same and portal.is_crossed(before, spot) and before.distance_to(spot) < LONGEST_STEP:
		if portal.state == Portal.State.OPEN and portal.target:
			_send(rider, portal, before, spot)


func _send(rider: Rider, from: Portal, before: Vector3, spot: Vector3) -> void:
	var to := from.target
	var body: CharacterBody3D = rider.mount if rider.mount else rider
	var is_flying := rider.mount != null and rider.mount.is_flying()
	# Kto wleciał lewą stroną kręgu, ten wyleci lewą, nawet gdy wchodził od tyłu.
	var side := spot.x if spot.z < before.z else -spot.x
	var fast := Vector2(body.velocity.x, body.velocity.z).length()
	body.global_transform = to.exit_place(
		Vector3(side, spot.y - CHEST.y, 0), is_flying, rider.mount != null
	)
	body.velocity = -body.global_basis.z * fast
	body.reset_physics_interpolation()
	if rider.mount:
		rider.global_transform = rider.mount.seat.global_transform.orthonormalized()
		rider.reset_physics_interpolation()
	elif rider.dragon.autopilot.is_active:
		rider.dragon.autopilot.cancel()  # leciał do miejsca, w którym gracza już nie ma
	var city := SkyCity.of(get_tree())
	if city:
		city.rescue.forget(rider)
	for isle: SkyIsle in get_tree().get_nodes_in_group("sky_isle"):
		isle.rescue.forget(rider)
	_forget(rider)
	if not _is_someone_else_at(to, rider):
		to.point_at(from)  # żeby łatwo było wrócić
	for portal: Portal in [from, to]:
		Sounds.play_on(portal, &"portal_pass", 70.0)
	travelled.emit(rider, from, to)


func _is_someone_else_at(portal: Portal, me: Rider) -> bool:
	return get_tree().get_nodes_in_group("rider").any(
		func(other: Rider) -> bool:
			var gap := other.global_position.distance_to(portal.global_position)
			return other != me and other.playing and gap < TALK_IN_FLIGHT
	)


func _on_woke_up(portal: Portal) -> void:
	for one in portals:
		if one.state == Portal.State.OPEN and one.target == null:
			var goals := targets_of(one)
			if not goals.is_empty():
				one.point_at(portal if one != portal else goals[0])


func _nearest(point: Vector3) -> Portal:
	var best: Portal = null
	for portal in portals:
		var gap := portal.global_position.distance_squared_to(point)
		if best == null or gap < best.global_position.distance_squared_to(point):
			best = portal
	return best


func _forget(rider: Rider) -> void:
	_seen_at.erase(rider)
	_seen_spot.erase(rider)
