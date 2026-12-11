extends RefCounted
class_name ItemGenerator

# Генерирует тир со случайными весами
static func generate_tier(quality_bias: float = 0.0) -> int:
	var weights = [25, 30, 25, 15, 5]  # T0..T4
	if quality_bias > 0:
		weights[3] += int(quality_bias * 10)
		weights[4] += int(quality_bias * 5)
		weights[0] -= int(quality_bias * 10)
		weights[1] -= int(quality_bias * 5)
	elif quality_bias < 0:
		weights[0] += int(abs(quality_bias) * 10)
		weights[1] += int(abs(quality_bias) * 5)
		weights[3] -= int(abs(quality_bias) * 5)
		weights[4] -= int(abs(quality_bias) * 5)
	for i in range(weights.size()):
		weights[i] = max(0, weights[i])
	var total = 0
	for w in weights:
		total += w
	if total <= 0:
		return 3
	var roll = randi() % total
	var cum = 0
	for i in range(weights.size()):
		cum += weights[i]
		if roll < cum:
			return i
	return 3

# Создаёт экземпляр предмета с заданным тиром и прочностью
static func create_item_with_tier(template: ItemData, tier: int, item_type: String = "weapon") -> ItemData:
	if not template:
		return null
	var new_item = template.duplicate()
	new_item.instance_id = str(randi()) + "_" + str(Time.get_unix_time_from_system())
	new_item.tier = tier

	var tier_data = TierDataLibrary.get_tier(tier)  # переименуй на TierDataLibrary

	var max_durability = 100
	if new_item is WeaponData:
		var w = new_item as WeaponData
		max_durability = int(w.max_durability * tier_data.durability_mult)
	elif new_item is ArmorData:
		var a = new_item as ArmorData
		# если у брони нет max_durability, зададим по умолчанию
		if a.has_method("get") and a.get("max_durability") != null:
			max_durability = int(a.max_durability * tier_data.durability_mult)
		else:
			max_durability = int(100 * tier_data.durability_mult)
	# Если предмет не оружие и не броня, можно задать общую прочность
	else:
		max_durability = int(100 * tier_data.durability_mult)

	new_item.current_durability = int(max_durability * randf_range(0.7, 1.0))
	return new_item
