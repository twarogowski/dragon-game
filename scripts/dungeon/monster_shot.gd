class_name MonsterShot
extends Node3D
## Pocisk potwora: leci prosto, więc wystarczy zejść mu z drogi. Zatrzymuje go ściana i tarcza.

const SPEED := 8.0
const REACH := 18.0
const RADIUS := 0.75

var kind: MonsterKind

var _way: Vector3
var _far: float = 0.0


static func fire(monster: Monster, target: Rider) -> void:
	var shot := MonsterShot.new()
	shot.kind = monster.kind
	var from := monster.global_position + Vector3.UP * 0.9
	var way := target.global_position + Vector3.UP * 0.9 - from
	shot._way = Vector3(way.x, 0, way.z).normalized()
	monster.get_parent().add_child(shot)
	shot.global_position = from + shot._way * (monster.girth() + 0.4)
	Sounds.play_on(monster, &"whoosh", 40.0, -4.0)


func _ready() -> void:
	var ball := MeshInstance3D.new()
	ball.mesh = SphereMesh.new()
	ball.mesh.radius = 0.2
	ball.mesh.height = 0.4
	ball.mesh.radial_segments = 12
	ball.mesh.rings = 6
	ball.material_override = SpellWave.glow(kind.shot_color.lightened(0.35), 1.0)
	add_child(ball)
	var flame := WallTorch.make_flame(kind.shot_color, 1.0)
	flame.position.y = 0.15
	add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = kind.shot_color
	light.omni_range = 5.0
	add_child(light)


func _physics_process(delta: float) -> void:
	var step := _way * SPEED * delta
	var ray := PhysicsRayQueryParameters3D.create(global_position, global_position + step * 2.0, 1)
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		ray.exclude += [rider.get_rid()]
	for monster: Monster in get_tree().get_nodes_in_group("monster"):
		ray.exclude += [monster.get_rid()]
	var hits_wall := not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	global_position += step
	_far += SPEED * delta
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		var way := rider.global_position + Vector3.UP * 0.9 - global_position
		if rider.fighter.active and not rider.fighter.is_down and way.length() < RADIUS:
			rider.fighter.take_hit(global_position - _way, kind.damage, kind.effect)
			hits_wall = true
	if hits_wall or _far > REACH:
		DustBurst.at(self, global_position, 0.6, kind.shot_color)
		queue_free()
