extends Node

signal interacted(action_id: String, interactor: Node)

@export var actions: Array[Dictionary] = []

func get_actions() -> Array[Dictionary]:
	if actions.is_empty():
		return [
			{"id": "equip", "label": "Надеть шлем", "hold_time": 0.5},
			{"id": "take", "label": "Взять", "hold_time": 0.0}
		]
	return actions

func trigger_action(action_index: int, interactor: Node) -> void:
	var list := get_actions()
	if action_index >= 0 and action_index < list.size():
		interacted.emit(list[action_index].get("id", "take"), interactor)
