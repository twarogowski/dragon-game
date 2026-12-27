class_name CharacterSheet
extends Resource
## Zestaw cech jakiejś postaci. Nowa rasa albo typ smoka to nowy plik .tres.

@export var title: String
@export var attributes: Array[Attribute] = []


func find(id: StringName) -> Attribute:
	for attribute in attributes:
		if attribute.id == id:
			return attribute
	return null
