extends RefCounted
class_name InventoryState

## Массив всех предметов в инвентаре (ссылка на живые ItemData)
var items: Array[ItemData] = []

# ------------------------------------------------------------
# ДОБАВЛЕНИЕ И УДАЛЕНИЕ
# ------------------------------------------------------------

# Перемещает все предметы из этого инвентаря в другой инвентарь
func move_all_to(target_inventory: InventoryState) -> void:
	for item in items:
		target_inventory.add_item(item)
	items.clear()
	
## Добавляет предмет в инвентарь
func add_item(item: ItemData) -> int:
	# Возвращает количество единиц, которые не удалось добавить (0, если всё добавлено)
	if item.stackable and item.max_stack_size > 1:
		for existing in items:
			if existing.item_id == item.item_id and existing.stack_count < existing.max_stack_size:
				if existing.instance_id != item.instance_id:
					var space = existing.max_stack_size - existing.stack_count
					var to_add = min(space, item.stack_count)
					existing.stack_count += to_add
					item.stack_count -= to_add
					if item.stack_count <= 0:
						return 0
		if item.stack_count > 0:
			# Создаём новый стак с остатком
			items.append(item)
			return 0  # остаток добавлен как новый стак
	else:
		# Нестакаемый предмет, просто добавляем
		items.append(item)
		return 0
	return item.stack_count  # если что-то пошло не так

func remove_full_stack(instance_id: String) -> ItemData:
	for i in range(items.size()):
		var item = items[i]
		if item.instance_id == instance_id:
			items.remove_at(i)   # удаляем весь стак
			return item          # возвращаем предмет со всеми единицами
	return null
# ------------------------------------------------------------
# УДАЛЕНИЕ ПО УНИКАЛЬНОМУ ID (с учётом стакаемости)
# ------------------------------------------------------------
func remove_item_by_instance_id(instance_id: String) -> ItemData:
	for i in range(items.size()):
		var item = items[i]
		if item.instance_id == instance_id:
			# Если предмет стакаемый и стак > 1, просто уменьшаем количество
			if item.stackable and item.stack_count > 1:
				item.stack_count -= 1
				return item  # возвращаем предмет с уменьшенным стаком
			else:
				# Иначе удаляем полностью
				items.remove_at(i)
				return item
	return null

# ------------------------------------------------------------
# ПОИСК И ПРОВЕРКИ
# ------------------------------------------------------------

## Проверяет, есть ли в инвентаре хотя бы один предмет с указанным item_id
func has_item_with_id(item_id: String) -> bool:
	for item in items:
		if item.item_id == item_id:
			return true
	return false

## Возвращает массив всех предметов с заданным item_id
func get_items_by_id(item_id: String) -> Array[ItemData]:
	var result: Array[ItemData] = []
	for item in items:
		if item.item_id == item_id:
			result.append(item)
	return result
