class_name ItemPoolData
extends Resource

@export var entries: Array[PoolEntryResource] = []

# Загружает ItemData по PoolItem
func _load_item(pool_item: PoolItem) -> ItemData:
	if pool_item.item_id == "":
		return null
	var path = "res://resources/itemsdata/" + pool_item.item_id + ".tres"
	var item = load(path)
	if item and item is ItemData:
		var result = item.duplicate()
		if pool_item.rarity > 0:
			result.rarity_level = pool_item.rarity
		return result
	return null

# Взвешенный выбор с учётом фракции и приоритетов
func get_weighted_item(faction_tag: String = "", priority_ids: Array[String] = [], multiplier: float = 1.0) -> ItemData:
	if entries.is_empty():
		print("[ItemPoolData] entries пуст!")
		return null
	
	var candidates: Array = []
	var total_weight: float = 0.0
	
	for entry in entries:
		for pool_item in entry.items:
			# 1. Фильтр по фракции
			var faction_match = faction_tag.is_empty() or pool_item.faction_tags.is_empty() or faction_tag in pool_item.faction_tags
			if not faction_match:
				continue
			
			# 2. Определяем вес: сначала ищем в массиве FactionWeight
			var weight = pool_item.weight
			for fw in pool_item.faction_weights:
				if fw.faction_id == faction_tag:
					weight = fw.weight
					break
			
			# 3. Применяем приоритетный множитель
			if pool_item.item_id in priority_ids:
				weight *= multiplier
			
			candidates.append({
				"pool_item": pool_item,
				"weight": weight
			})
			total_weight += weight
	
	if candidates.is_empty() or total_weight <= 0:
		print("[ItemPoolData] Нет подходящих предметов для faction_tag=", faction_tag)
		return null
	
	# 4. Взвешенный рандом
	var roll = randf() * total_weight
	var accumulated: float = 0.0
	for candidate in candidates:
		accumulated += candidate["weight"]
		if roll <= accumulated:
			var chosen: PoolItem = candidate["pool_item"]
			return _load_item(chosen)
	
	return null
