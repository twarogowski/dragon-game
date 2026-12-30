class_name SkyStop
extends Usable
## Miejsce, w którym wsiada się do kosza albo łapie linę.

var prompt: Callable
var action: Callable
var ready_when: Callable = func(_rider: Rider) -> bool: return true


func _init(new_prompt: Callable, new_action: Callable) -> void:
	prompt = new_prompt
	action = new_action
	reach = 2.6


func prompt_for(rider: Rider) -> String:
	return prompt.call(rider)


func can_use(rider: Rider) -> bool:
	return ready_when.call(rider)


func use(rider: Rider) -> void:
	action.call(rider)
