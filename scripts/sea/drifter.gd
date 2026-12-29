class_name Drifter
extends Node3D
## Rzecz unosząca się na falach. Zbiera ją gracz, który podpłynie albo przeleci tuż nad nią.

const TIME := 300.0  # potem tonie, jeśli nikogo przy niej nie ma

var reach: float = 5.0
var sink: float = 0.35  # tyle zanurza się w wodzie
var shine: Color = Color("ffd76a")

var _time: float = 0.0
var _is_taken: bool = false


func _ready() -> void:
	add_to_group("drifter")
	var beam := MeshInstance3D.new()  # słup światła, żeby było ją widać z daleka
	var tube := CylinderMesh.new()
	tube.top_radius = 0.5
	tube.bottom_radius = 0.35
	tube.height = 14.0
	tube.radial_segments = 10
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	tube.material = SpellWave.glow(shine, 0.22)
	beam.mesh = tube
	beam.position.y = 7.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)


func _physics_process(delta: float) -> void:
	_time += delta
	var spot := Vector3(global_position.x, 0, global_position.z)
	global_position.y = Sea.of(get_tree()).height(spot) - sink
	rotation = Vector3(sin(_time * 1.3) * 0.12, _time * 0.15, sin(_time * 1.7) * 0.12)
	var best: Rider = null
	var best_gap := INF
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		var gap := rider.global_position.distance_to(global_position)
		if rider.playing and gap < best_gap:
			best = rider
			best_gap = gap
	if best_gap < reach and not _is_taken:
		_is_taken = true
		DustBurst.at(self, global_position + Vector3.UP * 1.2, 1.2, shine)
		_collect(best)
		queue_free()
	elif _time > TIME and best_gap > 60.0:
		queue_free()


func _collect(_rider: Rider) -> void:
	pass
