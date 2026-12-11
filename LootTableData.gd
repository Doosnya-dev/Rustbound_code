extends Resource
class_name LootTableData

@export var entries: Array[LootEntry] = []

func generate() -> Array[ItemData]:
	var items: Array[ItemData] = []
	for entry in entries:
		if randf() <= entry.chance:
			var item = entry.get_item()
			if item:
				items.append(item)
	return items
