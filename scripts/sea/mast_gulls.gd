class_name MastGulls
extends Wildlife
## Mewy krążące nad kutrem rybackim. Lecą tam, gdzie płynie statek.

const BIRD: PackedScene = preload("res://assets/models/bird.glb")

var ship: Ship


static func create(over: Ship, near: Island) -> MastGulls:
	var gulls := MastGulls.new()
	gulls.name = "Gulls"
	gulls.ship = over
	gulls.island = near
	gulls.model = BIRD
	gulls.habitat = Habitat.AIR
	gulls.count = 5
	gulls.pace = 6.0
	gulls.size = 1.5
	gulls.main_colors = PackedColorArray([Color("f7f8fa"), Color("e8ebf0")])
	gulls.second_color = Color("f0a02a")
	gulls.coat = "feathers"
	gulls.second_coat = "feathers"
	gulls.flight_radius = Vector2(5, 11)
	gulls.flight_height = Vector2(9, 14)
	gulls.voice = &"gull"
	gulls.voice_reach = 90.0
	gulls.top_level = true
	return gulls


func _find_place() -> Vector3:
	return ship.global_position


func _fly(animal: Dictionary) -> void:
	animal.home = ship.global_position
	super(animal)
