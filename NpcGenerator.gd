extends Node

# Словари пулов: ключ диапазона -> ItemPoolData
var weapon_pools: Dictionary = {}
var armor_pools: Dictionary = {}
var consumable_pools: Dictionary = {}
var junk_pools: Dictionary = {}
var mod_pools: Dictionary = {}
var magazine_pools: Dictionary = {}

func _ready():
	_load_pools()

func _load_pools():
	weapon_pools["1_3"] = load("res://pools/WeaponPool_Rank_1_3.tres")
	weapon_pools["4_6"] = load("res://pools/WeaponPool_Rank_4_6.tres")
	weapon_pools["7_9"] = load("res://pools/WeaponPool_Rank_7_9.tres")
	weapon_pools["10"] = load("res://pools/WeaponPool_Rank_10.tres")
	
	armor_pools["1_3"] = load("res://pools/ArmorPool_Rank_1_3.tres")
	armor_pools["4_6"] = load("res://pools/ArmorPool_Rank_4_6.tres")
	armor_pools["7_9"] = load("res://pools/ArmorPool_Rank_7_9.tres")
	armor_pools["10"] = load("res://pools/ArmorPool_Rank_10.tres")
	
	consumable_pools["1_3"] = load("res://pools/ConsumablePool_Rank_1_3.tres")
	consumable_pools["4_6"] = load("res://pools/ConsumablePool_Rank_4_6.tres")
	consumable_pools["7_9"] = load("res://pools/ConsumablePool_Rank_7_9.tres")
	consumable_pools["10"] = load("res://pools/ConsumablePool_Rank_10.tres")
	
	junk_pools["1_3"] = load("res://pools/JunkPool_Rank_1_3.tres")
	junk_pools["4_6"] = load("res://pools/JunkPool_Rank_4_6.tres")
	junk_pools["7_9"] = load("res://pools/JunkPool_Rank_7_9.tres")
	junk_pools["10"] = load("res://pools/JunkPool_Rank_10.tres")
	
	magazine_pools["1_3"] = load("res://pools/MagazinePool_Rank_1_3.tres")
	magazine_pools["4_6"] = load("res://pools/MagazinePool_Rank_4_6.tres")
	magazine_pools["7_9"] = load("res://pools/MagazinePool_Rank_7_9.tres")
	magazine_pools["10"] = load("res://pools/MagazinePool_Rank_10.tres")
	
	mod_pools["1_3"] = load("res://pools/ModPool_Rank_1_3.tres")
	mod_pools["4_6"] = load("res://pools/ModPool_Rank_4_6.tres")
	mod_pools["7_9"] = load("res://pools/ModPool_Rank_7_9.tres")
	mod_pools["10"] = load("res://pools/ModPool_Rank_10.tres")

func _get_pool_key(region_level: int) -> String:
	if region_level <= 3:
		return "1_3"
	elif region_level <= 6:
		return "4_6"
	elif region_level <= 9:
		return "7_9"
	else:
		return "10"

# Основной метод генерации NPC
func generate_npc(region_level: int, faction_tag: String = "") -> Dictionary:
	# Загружаем конфиг фракции
	var config: NpcStatsConfig = null
	if faction_tag != "":
		var config_path = "res://resources/npc_data/" + faction_tag + "_config.tres"
		config = load(config_path)
	
	# Если конфиг не найден, используем default
	if not config:
		if faction_tag != "":
			print("[NpcGenerator] Конфиг для фракции '" + faction_tag + "' не найден. Использую default_config.tres")
		config = load("res://resources/npc_data/default_config.tres")
	
	# Уровень
	var level = config.base_level + (region_level - 1) * config.level_per_rank
	
	# Атрибуты
	var attrs = {
		"strength": randi_range(config.strength_min, config.strength_max),
		"dexterity": randi_range(config.dexterity_min, config.dexterity_max),
		"endurance": randi_range(config.endurance_min, config.endurance_max),
		"perception": randi_range(config.perception_min, config.perception_max),
		"charisma": randi_range(config.charisma_min, config.charisma_max),
		"intelligence": randi_range(config.intelligence_min, config.intelligence_max),
		"wisdom": randi_range(config.wisdom_min, config.wisdom_max),
		"luck": randi_range(config.luck_min, config.luck_max)
	}
	attrs["strength"] += (region_level - 1) * config.bonus_strength_per_rank
	attrs["dexterity"] += (region_level - 1) * config.bonus_dexterity_per_rank
	attrs["endurance"] += (region_level - 1) * config.bonus_endurance_per_rank
	attrs["perception"] += (region_level - 1) * config.bonus_perception_per_rank
	attrs["charisma"] += (region_level - 1) * config.bonus_charisma_per_rank
	attrs["intelligence"] += (region_level - 1) * config.bonus_intelligence_per_rank
	attrs["wisdom"] += (region_level - 1) * config.bonus_wisdom_per_rank
	attrs["luck"] += (region_level - 1) * config.bonus_luck_per_rank
	for key in attrs:
		attrs[key] = clampi(attrs[key], 8, 50)
	
	# Навыки
	var skills = {
		"explosives": randi_range(config.skill_explosives_min, config.skill_explosives_max),
		"heavy_weapons": randi_range(config.skill_heavy_weapons_min, config.skill_heavy_weapons_max),
		"marksman": randi_range(config.skill_marksman_min, config.skill_marksman_max),
		"melee": randi_range(config.skill_melee_min, config.skill_melee_max),
		"pistols": randi_range(config.skill_pistols_min, config.skill_pistols_max),
		"rifles": randi_range(config.skill_rifles_min, config.skill_rifles_max),
		"shotguns": randi_range(config.skill_shotguns_min, config.skill_shotguns_max),
		"smg": randi_range(config.skill_smg_min, config.skill_smg_max),
		"throwing": randi_range(config.skill_throwing_min, config.skill_throwing_max),
		"unarmed": randi_range(config.skill_unarmed_min, config.skill_unarmed_max)
	}
	for key in skills:
		skills[key] += (region_level - 1) * config.bonus_skill_per_rank
	
	# Перки
	var perks = []
	var max_perks = int(region_level / 2) + 1
	for i in range(max_perks):
		if randf() < config.perk_chance and not config.available_perks.is_empty():
			perks.append(config.available_perks[randi() % config.available_perks.size()])
	
	# Особенности
	var traits = []
	if randf() < config.trait_chance and not config.available_traits.is_empty():
		traits.append(config.available_traits[randi() % config.available_traits.size()])
	
	# Экипировка
	var pool_key = _get_pool_key(region_level)
	
	var weapon = null
	if weapon_pools.has(pool_key) and weapon_pools[pool_key] != null:
		var weapon_template = weapon_pools[pool_key].get_weighted_item(faction_tag, config.priority_gear_ids, config.priority_gear_multiplier)
		if weapon_template:
			var tier = generate_tier()
			weapon = create_item_with_tier(weapon_template, tier, "weapon")
		else:
			print("[NpcGenerator] Не удалось получить шаблон оружия для ключа " + pool_key)
	else:
		print("[NpcGenerator] Оружейный пул для ключа " + pool_key + " не найден!")
	
	var armor = []
	if armor_pools.has(pool_key) and armor_pools[pool_key] != null:
		for i in range(randi() % 2 + 1):
			var a = armor_pools[pool_key].get_weighted_item(faction_tag, config.priority_gear_ids, config.priority_gear_multiplier)
			if a:
				armor.append(a)
	else:
		print("[NpcGenerator] Броневой пул для ключа " + pool_key + " не найден!")
	
	var consumables = []
	if consumable_pools.has(pool_key) and consumable_pools[pool_key] != null:
		var c = consumable_pools[pool_key].get_weighted_item(faction_tag, config.priority_gear_ids, config.priority_gear_multiplier)
		if c:
			consumables.append(c)
	else:
		print("[NpcGenerator] Расходниковый пул для ключа " + pool_key + " не найден!")
	
	var junk = []
	if junk_pools.has(pool_key) and junk_pools[pool_key] != null:
		var j = junk_pools[pool_key].get_weighted_item(faction_tag, config.priority_gear_ids, config.priority_gear_multiplier)
		if j:
			junk.append(j)
	else:
		print("[NpcGenerator] Хламовый пул для ключа " + pool_key + " не найден!")
	
	# Генерация предпочтений
	var preferences = _generate_preferences(region_level, faction_tag)
	
	# Генерация торгового ассортимента
	var trade_pool = _generate_trade_pool(region_level, faction_tag)
	var caps_amount = randi_range(50, 200) * region_level
	var markup = _get_faction_markup(faction_tag)
	
	return {
		"level": level,
		"attributes": attrs,
		"skills": skills,
		"perks": perks,
		"traits": traits,
		"weapon": weapon,
		"armor": armor,
		"consumables": consumables,
		"junk": junk,
		"preferences": preferences,
		"faction_id": faction_tag,
		"trade_item_pool": trade_pool,
		"base_caps": caps_amount,
		"trade_markup": markup
	}

# =============================================================================
# ГЕНЕРАЦИЯ ТИРОВ И ПРЕДМЕТОВ
# =============================================================================

func generate_tier(quality_bias: float = 0.0) -> int:
	var weights = [25, 30, 25, 15, 5]  # T0, T1, T2, T3, T4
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
	# Нормализуем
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

func create_item_with_tier(template: ItemData, tier: int, item_type: String = "weapon") -> ItemData:
	if not template:
		return null
	var new_item = template.duplicate()
	new_item.instance_id = str(randi()) + "_" + str(Time.get_unix_time_from_system())
	new_item.tier = tier
	
	var tier_data = TierDataLibrary.get_tier(tier)  # было TierDatabase
	
	# Определяем максимальную прочность
	var max_durability = 100
	if new_item is WeaponData:
		var w = new_item as WeaponData
		max_durability = int(w.max_durability * tier_data.durability_mult)
	elif new_item is ArmorData:
		var a = new_item as ArmorData
		if a.has_method("get") and a.get("max_durability") != null:
			max_durability = int(a.max_durability * tier_data.durability_mult)
		else:
			max_durability = int(100 * tier_data.durability_mult)
	# Прочность от 70% до 100%
	new_item.current_durability = int(max_durability * randf_range(0.7, 1.0))
	return new_item

# Генерирует случайные предпочтения для NPC
func _generate_preferences(rank: int, faction: String = "") -> Array[Dictionary]:
	var prefs: Array[Dictionary] = []
	
	# ---- БАЗОВЫЕ (ВНЕШНИЕ) ТЕГИ ----
	var race_tags = [
		"race_shark", "race_dragon", "race_cat", "race_dog", "race_fox",
		"race_gecko", "race_rat", "race_snake", "race_wolf",
		"race_xenomorph", "race_deathclaw_sentient"
	]
	var gender_tags = ["gender_male", "gender_female"]
	var trans_tags = ["trans_masc_partial", "trans_masc_full", "trans_fem_partial", "trans_fem_full"]
	var age_tags = ["age_young", "age_mid", "age_old"]
	
	# Пул с приоритетом: расы × 2 (чаще попадают в кап), пол/транс × 1, возраст × 1
	var base_pool: Array[String] = []
	for t in race_tags:
		base_pool.append(t)
		base_pool.append(t)
	for t in gender_tags:
		base_pool.append(t)
	for t in trans_tags:
		base_pool.append(t)
	for t in age_tags:
		base_pool.append(t)
	
	base_pool.shuffle()
	
	var used_tags: Array[String] = []
	
	# +3 (обожает) — 3 тега
	var pos3 = _pick_unique_tags(base_pool, used_tags, 3)
	for t in pos3:
		prefs.append({"tag": t, "weight": 3})
	
	# -3 (ненавидит) — 3 тега
	var neg3 = _pick_unique_tags(base_pool, used_tags, 3)
	for t in neg3:
		prefs.append({"tag": t, "weight": -3})
	
	# ±2 — 4 тега, случайный знак
	var mid_tags = _pick_unique_tags(base_pool, used_tags, 4)
	for t in mid_tags:
		var sign = 1 if randf() < 0.5 else -1
		prefs.append({"tag": t, "weight": 2 * sign})
	
	# ---- ВТОРИЧНЫЕ ТЕГИ (SPECIAL, перки, черты) ----
	var rel_mgr = get_node_or_null("/root/RelationManager")
	if rel_mgr:
		var all_tags = rel_mgr.get_all_possible_tags()
		var secondary_pool: Array[String] = []
		for t in all_tags:
			if t in race_tags or t in gender_tags or t in trans_tags or t in age_tags:
				continue
			if t in used_tags:
				continue
			secondary_pool.append(t)
		
		var secondary_count = randi() % 4 + 1 + rank
		secondary_count = clamp(secondary_count, 1, 12)
		
		secondary_pool.shuffle()
		for i in range(min(secondary_count, secondary_pool.size())):
			var tag = secondary_pool[i]
			var weight = randi_range(-3, 3)
			if weight != 0:
				prefs.append({"tag": tag, "weight": weight})
	
	# ---- ФРАКЦИОННЫЕ БОНУСЫ ----
	if faction != "":
		match faction:
			"raiders":
				prefs.append({"tag": "perk_runner", "weight": 2})
				prefs.append({"tag": "strength_high", "weight": 2})
			"scientists":
				prefs.append({"tag": "intelligence_high", "weight": 2})
			"trade_fed":
				prefs.append({"tag": "charisma_high", "weight": 2})
	
	return prefs

func _pick_unique_tags(pool: Array[String], used: Array[String], count: int) -> Array[String]:
	var result: Array[String] = []
	var attempts = 0
	var max_attempts = pool.size() * 3
	while result.size() < count and attempts < max_attempts:
		var tag = pool[randi() % pool.size()]
		if tag not in used and tag not in result:
			result.append(tag)
		attempts += 1
	used.append_array(result)
	return result

func _generate_trade_pool(region_level: int, faction_tag: String) -> Array[String]:
	var pool: Array[String] = []
	var pool_key = _get_pool_key(region_level)
	
	var count = randi() % 4 + 2
	for i in range(count):
		var item = null
		var roll = randf()
		if roll < 0.35 and junk_pools.has(pool_key):
			item = junk_pools[pool_key].get_weighted_item(faction_tag)
		elif roll < 0.65 and consumable_pools.has(pool_key):
			item = consumable_pools[pool_key].get_weighted_item(faction_tag)
		elif roll < 0.85 and magazine_pools.has(pool_key):
			item = magazine_pools[pool_key].get_weighted_item(faction_tag)
		elif armor_pools.has(pool_key):
			item = armor_pools[pool_key].get_weighted_item(faction_tag)
		
		if item:
			var folder = ""
			if item is WeaponData:
				folder = "weapons/"
			elif item is ArmorData:
				folder = "armors/"
			elif item is ConsumableData:
				folder = "consumables/"
			elif item is AmmoData:
				folder = "ammo/"
			elif item is MagazineData:
				folder = "weaponmod/"
			elif item is JunkData:
				folder = "junk/"
			
			if folder != "":
				pool.append(folder + item.item_id)
	
	return pool

func _get_faction_markup(faction_tag: String) -> float:
	match faction_tag:
		"trade_fed":
			return 0.85
		"enclave":
			return 1.3
		"raiders":
			return 1.5
		"iron_syndicate":
			return 1.2
		"ss":
			return 1.1
		_:
			return 1.0
