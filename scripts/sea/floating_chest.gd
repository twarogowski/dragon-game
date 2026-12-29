class_name FloatingChest
extends Drifter
## Skrzynia na wodzie. Podnosi ją jeden gracz, a zawartość dostaje każdy, kto gra.

signal collected(coins: int, potion: Item)

var coins: int = 0
var potion: Item


## Piraci gubią skrzynię za rufą.
static func drop(ship: Ship, new_coins: int) -> FloatingChest:
	var chest := FloatingChest.new()
	chest.coins = new_coins
	ship.get_parent().add_child(chest)
	chest.global_position = ship.to_global(Vector3(0, 0, ship.kind.length * 0.5 + 3.0))
	return chest


func _ready() -> void:
	super()
	add_to_group("floating_chest")
	for part: PackedScene in [Chest.BASE, Chest.LID]:
		var view: Node3D = part.instantiate()
		Prop.paint_model(view, Color.WHITE)
		add_child(view)
		if part == Chest.LID:
			view.position = Vector3(0, 0.56, 0.43)
	scale = Vector3.ONE * 1.5


func _collect(_rider: Rider) -> void:
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.playing:
			var bag := rider.profile.bag
			bag.coins += coins
			if potion:
				bag.put(potion, bag.count(potion) + 1)
	Sounds.announce(get_parent(), &"coins", -4.0)
	collected.emit(coins, potion)
