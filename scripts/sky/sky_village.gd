class_name SkyVillage
extends Village
## Mieszkańcy powietrznego miasta: chodzą po platformach, schodach i mostach, a nie po wyspie.

## Gdzie najczęściej spacerują; im więcej wpisów, tym częściej.
const WALKS: Array[StringName] = [
	&"market", &"market", &"market", &"homes", &"homes", &"mayor", &"harbour", &"tower"
]

@onready var city: SkyCity = get_parent()


func ground_at(spot: Vector3) -> float:
	return city.ground_at(spot, SkyLayout.EDGE)


func drift() -> Vector3:
	return city.drift


func way_to(from: Vector3, goal: Vector3) -> Vector3:
	var middle := city.global_position
	return city.layout.way_to(from - middle, goal - middle) + middle


func random_place() -> Vector3:
	for attempt in 20:
		var deck: SkyLayout.Deck = city.layout.decks[WALKS[randi() % WALKS.size()]]
		var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var spot := deck.at + way * deck.radius * 0.9 * sqrt(randf())
		var is_free := func(block: Vector3) -> bool:
			return Vector2(spot.x - block.x, spot.z - block.y).length() > block.z
		if city.layout.height_at(spot, SkyLayout.EDGE) > SkyLayout.VOID and _blocks.all(is_free):
			return spot + city.global_position
	return place_by_fire()


func push_out(point: Vector3) -> Vector3:
	return super(point - city.global_position) + city.global_position


func _settle() -> void:
	_blocks = city.furniture.blocks
	_place_trader()
	_music = Sounds.loop_on(self, culture.music, 70.0, -5.0)


func _place_trader() -> void:
	if trader == null:
		return
	var merchant: Merchant = trader.instantiate()
	var shop := SkyFurniture.SHOP
	merchant.transform = city.furniture.place_of(shop[0], shop[1], shop[2])
	add_child(merchant)
	city.furniture.block(merchant.position, 2.4)
