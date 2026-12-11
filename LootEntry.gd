extends Resource
class_name LootEntry

@export var item_id: String = ""
@export var min_count: int = 1
@export var max_count: int = 1
@export var chance: float = 1.0

func get_item() -> ItemData:
	var res = load("res://resources/itemsdata/" + item_id + ".tres")
	if not res:
		return null
	var item = res.duplicate()
	item.instance_id = str(randi()) + "_" + str(Time.get_unix_time_from_system())
	if item.stackable:
		item.stack_count = randi_range(min_count, max_count)
	return item
