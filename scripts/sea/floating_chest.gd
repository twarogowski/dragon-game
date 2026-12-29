class_name FloatingChest
extends Node3D
## Skrzynia unosząca się na wodzie. Wystarczy podpłynąć albo przelecieć tuż nad nią,
## a monety dostaje każdy, kto gra.

signal collected(coins: int)

const REACH := 5.0
const TIME := 300.0  # potem tonie, jeśli nikogo przy niej nie ma

var coins: int = 0

var _time: float = 0.0
var _is_open: bool = false


static func drop(ship: Ship, new_coins: int) -> FloatingChest:
	var chest := FloatingChest.new()
	chest.coins = new_coins
	ship.get_parent().add_child(chest)
	chest.global_position = ship.to_global(Vector3(0, 0, ship.kind.length * 0.5 + 3.0))
	return chest


func _ready() -> void:
	add_to_group("floating_chest")
	for part: PackedScene in [Chest.BASE, Chest.LID]:
		var view: Node3D = part.instantiate()
		Prop.paint_model(view, Color.WHITE)
		add_child(view)
		if part == Chest.LID:
			view.position = Vector3(0, 0.56, 0.43)
	scale = Vector3.ONE * 1.5
	var beam := MeshInstance3D.new()  # słup światła, żeby skrzynię było widać z daleka
	var tube := CylinderMesh.new()
	tube.top_radius = 0.5
	tube.bottom_radius = 0.35
	tube.height = 14.0
	tube.radial_segments = 10
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	tube.material = SpellWave.glow(Color("ffd76a"), 0.22)
	beam.mesh = tube
	beam.position.y = 7.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)


func _physics_process(delta: float) -> void:
	_time += delta
	var sea := Sea.of(get_tree())
	var spot := Vector3(global_position.x, 0, global_position.z)
	global_position.y = sea.height(spot) - 0.35
	rotation = Vector3(sin(_time * 1.3) * 0.12, _time * 0.15, sin(_time * 1.7) * 0.12)
	var best := INF
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.playing:
			best = minf(best, rider.global_position.distance_to(global_position))
	if best < REACH:
		_open()
	elif _time > TIME and best > 60.0:
		queue_free()


func _open() -> void:
	if _is_open:
		return
	_is_open = true
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.playing:
			rider.profile.bag.coins += coins
	Sounds.announce(get_parent(), &"coins", -4.0)
	DustBurst.at(self, global_position + Vector3.UP * 1.2, 1.2, Color("ffd76a"))
	collected.emit(coins)
	queue_free()
