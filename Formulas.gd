extends RefCounted
class_name Formulas

# =============================================================================
# === ПРАВИЛО НАКАЗАНИЯ (ГЛОБАЛЬНОЕ ОКРУГЛЕНИЕ) ===
# =============================================================================
# Игра читает только 4 знака после запятой, затем floor(), затем вычитает 1.
# Исключения: шанс уклонения (округляется вверх), XP-множитель (округляется вверх).

static func punishment_round(value: float) -> int:
	# Читаем 4 знака после запятой
	var truncated: float = floor(value * 10000.0) / 10000.0
	# Округляем вниз и вычитаем 1
	return int(floor(truncated)) - 1

# =============================================================================
# === ПРОИЗВОДНЫЕ ХАРАКТЕРИСТИКИ ПЕРСОНАЖА ===
# =============================================================================

# Максимальное здоровье (HP)
static func max_hp(strength: int, endurance: int, level: int) -> int:
	var base: int = 15 + strength + (2 * endurance)
	for _i in range(2, level + 1):
		base += 4 + int(floor(endurance / 10.0))
	return base

# Класс брони (белая / базовая)
static func armor_class(strength: int, endurance: int) -> float:
	return (endurance + strength) / 15.0

# Шанс уклонения (DC) — округляется ВВЕРХ (исключение)
static func dodge_chance(agility: int, perception: int) -> int:
	var raw: float = (agility / 10.0) + (perception / 25.0)
	return int(ceil(raw))

# Очки действия (AP)
static func action_points(agility: int) -> int:
	return 5 + int(floor(agility / 5.0))

# Переносимый вес
static func carry_weight(strength: int) -> int:
	var raw: float = 25.0 + (25.0 * strength) / 10.0
	return punishment_round(raw)

# Ответная реакция (квадратный корень из Восприятия, floor, без вычитания 1)
static func reaction(perception: int) -> int:
	return int(floor(sqrt(perception)))

# Лёгкий шаг (не может быть меньше 0)
static func light_step(dexterity: int, inventory_weight: float) -> int:
	var raw: float = (dexterity / 5.0) - (inventory_weight / 10.0)
	return max(0, int(floor(raw)))

# Бонус к урону в ближнем бою (минимум 1)
static func melee_damage_bonus(strength: int) -> int:
	return max(1, strength - 5)

# Скорость исцеления (ОЗ в сутки, минимум 1)
static func heal_rate(endurance: int) -> int:
	return max(1, int(floor(endurance / 6.0)))

# Шанс критического удара (%)
static func crit_chance(luck: int) -> float:
	return luck / 2.0

# Очерёдность хода в бою
static func turn_order(perception: int) -> int:
	return 2 * perception

# Сопротивление радиации (макс. 95%)
static func radiation_resistance(endurance: int) -> int:
	var raw: float = 2.0 * (endurance / 3.0)
	return min(95, int(raw))

# Сопротивление ядам и токсинам (макс. 95%)
static func toxin_resistance(endurance: int) -> int:
	var raw: float = 5.0 * (endurance / 3.0)
	return min(95, int(raw))

# Базовое сопротивление жаре (без учёта брони)
static func heat_resistance_base(endurance: int) -> int:
	return int(8.0 * (endurance / 5.0))

# Базовое сопротивление холоду (без учёта брони)
static func cold_resistance_base(endurance: int) -> int:
	return int(8.0 * (endurance / 5.0))

# Лимит напарников
static func companion_limit(charisma: int) -> int:
	return int(floor(charisma / 5.0))

# =============================================================================
# === ПРОГРЕССИЯ И ОПЫТ ===
# =============================================================================

# Опыт, необходимый для достижения уровня n
static func xp_for_level(level: int) -> int:
	if level <= 1:
		return 0
	var n: int = level
	return int((n * (n - 1)) / 2.0) * 1000

# Очки навыков, получаемые при повышении уровня
static func skill_points_per_level(intelligence: int) -> int:
	var raw: float = 5.0 + (2.0 * intelligence) / 10.0
	return punishment_round(raw)

# Стоимость повышения навыка на 1% (в очках навыков)
static func skill_upgrade_cost(current_value: int) -> int:
	if current_value < 100:
		return 1
	elif current_value < 150:
		return 2
	elif current_value < 175:
		return 3
	elif current_value < 250:
		return 4
	else:
		return 5

# Множитель получаемого опыта (округляется ВВЕРХ)
static func xp_multiplier(wisdom: int) -> float:
	var raw: float = wisdom / PI
	return ceil(raw)

# =============================================================================
# === ВОЗРАСТНЫЕ МОДИФИКАТОРЫ ===
# =============================================================================

# Возвращает множитель опыта в зависимости от возраста (16-25)
static func age_xp_bonus_percent(age: int) -> int:
	if age < 16 or age > 25:
		return 0
	return (age - 16)  # 1% за каждый год, макс. 9% в 25 лет

# Возвращает штраф к навыкам в процентах (16-25)
static func age_skill_penalty_percent(age: int) -> int:
	if age < 16 or age > 25:
		return 0
	return (age - 16)  # -1% за каждый год, макс. -9% в 25 лет

# Возвращает бонус ко ВСЕМ атрибутам в процентах (26-40)
static func age_attribute_bonus_percent(age: int) -> float:
	if age < 26 or age > 40:
		return 0.0
	# ~0.7142857% за год, в 40 лет будет ровно 10%
	var years: int = age - 25
	return years * 0.7142857

# Возвращает штраф к физическим атрибутам в процентах (41-65)
static func age_physical_penalty_percent(age: int) -> int:
	if age < 41 or age > 65:
		return 0
	return (age - 40)  # -1% за каждый год, макс. -24% в 65 лет
# =============================================================================
# === РАДИАЦИЯ ===
# =============================================================================

# Суточный вывод радиации (мкЗв)
static func radiation_decay_per_day(current_level: int, extra_water_liters: float) -> int:
	var base_rate: float = 0.005           # 0.5% в сутки
	var water_bonus: float = 0.01 * extra_water_liters
	var decay: float = current_level * (base_rate + water_bonus)
	return max(0, int(round(decay)))
	
# =============================================================================
# === ТОЧНОСТЬ И ПРИЦЕЛИВАНИЕ (СОФТКАПЫ, СОКОЛ) ===
# =============================================================================

# Абсолютный кап точности
const ABSOLUTE_MAX_HIT_CHANCE: float = 95.0

# Бонус от Восприятия с софткапом
static func perception_accuracy_bonus(perception: int) -> float:
	if perception <= 20:
		return float(perception)
	elif perception <= 35:
		return 20.0 + (perception - 20) * 0.5
	else:
		return 27.5 + (perception - 35) * 0.2

# Применяет бонус к точности с убывающей отдачей (diminishing returns)
static func apply_accuracy_bonus(current_chance: float, bonus_percent: float) -> float:
	if bonus_percent <= 0:
		return current_chance
	var factor: float = 1.0 - (current_chance / ABSOLUTE_MAX_HIT_CHANCE)
	var effective_bonus: float = bonus_percent * factor
	return min(current_chance + effective_bonus, ABSOLUTE_MAX_HIT_CHANCE)

# Шанс попадания в режиме "Сокол"
static func sokol_hit_chance(normal_chance: float, perception: int, weapon_bonus: int, mod_bonus: int) -> float:
	var perception_bonus_outside: float = perception_accuracy_bonus(perception)
	var sokol_perception_bonus: float = perception_bonus_outside * 1.5 + 10.0
	var total_bonus: float = sokol_perception_bonus + weapon_bonus + mod_bonus
	var final_chance: float = normal_chance + total_bonus
	return min(final_chance, ABSOLUTE_MAX_HIT_CHANCE)

# Стоимость ОД выстрела в "Соколе"
static func sokol_ap_cost(base_ap: int, weapon_mult: float, mod_reduction: int, agility: int) -> int:
	var cost: float = base_ap * weapon_mult - mod_reduction - (agility / 10.0)
	return max(1, int(ceil(cost)))

# =============================================================================
# === ОКРУЖАЮЩАЯ СРЕДА (ПОГОДА, ВРЕМЯ СУТОК) ===
# =============================================================================

# Штраф точности от времени суток
static func get_time_of_day_accuracy_penalty(time_of_day: String, has_night_vision: bool) -> int:
	match time_of_day:
		"day":
			return 0
		"evening":
			return -10
		"night":
			return -20 if has_night_vision else -40
		_:
			return 0

# Модификаторы погоды (возвращает словарь с штрафами и бонусами)
static func get_weather_modifiers(weather_type: String, weather_rank: int = 0) -> Dictionary:
	var result: Dictionary = {
		"accuracy_penalty": 0,
		"detection_penalty": 0,
		"stealth_bonus": 0,
		"movement_speed_mult": 1.0,
		"food_mult": 1.0,
		"water_mult": 1.0
	}
	
	match weather_type:
		"rain":
			if weather_rank == 1:  # слабый
				result.accuracy_penalty = -5
				result.detection_penalty = -5
				result.stealth_bonus = 5
				result.water_mult = 1.1
			elif weather_rank == 2:  # сильный
				result.accuracy_penalty = -15
				result.detection_penalty = -15
				result.stealth_bonus = 15
				result.water_mult = 1.2
		"fog":
			result.accuracy_penalty = -20
			result.detection_penalty = -20
			result.stealth_bonus = 10
		"sandstorm":
			if weather_rank == 1:
				result.accuracy_penalty = -15
				result.detection_penalty = -20
				result.movement_speed_mult = 0.8
			elif weather_rank == 2:
				result.accuracy_penalty = -30
				result.detection_penalty = -40
				result.movement_speed_mult = 0.5
			elif weather_rank == 3:
				result.accuracy_penalty = -50
				result.detection_penalty = -80
				result.movement_speed_mult = 0.0
		"radstorm":
			if weather_rank == 1:
				result.accuracy_penalty = -10
				result.detection_penalty = -15
				result.movement_speed_mult = 0.9
			elif weather_rank == 2:
				result.accuracy_penalty = -20
				result.detection_penalty = -30
				result.movement_speed_mult = 0.7
			elif weather_rank == 3:
				result.accuracy_penalty = -40
				result.detection_penalty = -60
				result.movement_speed_mult = 0.0
	
	return result

# Урон от песчаной бури (за ход)
static func get_sandstorm_damage(weather_rank: int, heat_resist: int) -> int:
	if weather_rank == 1:
		return 0
	elif weather_rank == 2:
		var base: int = randi() % 3 + 1  # 1d3
		return max(1, base - (heat_resist / 10.0))
	elif weather_rank == 3:
		var base: int = randi() % 6 + 1  # 1d6
		return max(1, base - (heat_resist / 10.0))
	return 0

# Доза радиации от радиоактивной бури (за ход, в мкЗв)
static func get_radstorm_dose(weather_rank: int) -> int:
	match weather_rank:
		1: return 50
		2: return 200
		3: return 500
		_: return 0

# =============================================================================
# === ЦВЕТНЫЕ КРИТЫ ===
# =============================================================================

# Определяет уровень цветного крита на основе сырого шанса крита
static func get_crit_level(raw_crit_chance: float) -> int:
	if raw_crit_chance <= 100.0:
		return 0
	var excess: float = raw_crit_chance - 100.0
	var level: int = 1
	var needed: float = 100.0
	while excess > 0:
		var effective: float = excess * (1.0 - level / 5.0)
		if effective >= needed:
			level += 1
			excess -= needed / (1.0 - (level - 1) / 5.0)
			needed = 100.0
		else:
			break
	return level

# Множитель урона для цветного крита (на основе базового множителя оружия)
static func get_crit_damage_multiplier(crit_level: int, base_crit_mult: float) -> float:
	match crit_level:
		0: return 1.0
		1: return base_crit_mult
		2: return base_crit_mult * 1.5
		3: return base_crit_mult * 2.0
		4: return base_crit_mult * 2.5
		5: return base_crit_mult * 3.0
		_: return base_crit_mult

# Игнорирование DT/DR в зависимости от уровня крита
static func get_crit_armor_ignore(crit_level: int) -> float:
	match crit_level:
		0, 1: return 0.0
		2: return 0.5   # 50%
		3: return 0.5
		4, 5: return 1.0 # 100%
		_: return 0.0
# =============================================================================
# === ЗАЩИТА (РЕЗИСТЫ) С УБЫВАЮЩЕЙ ОТДАЧЕЙ ===
# =============================================================================
# Рассчитывает итоговый резист с убывающей отдачей (кап 67%)
# Принимает массив резистов в долях (0.0 до 1.0)
static func calculate_diminishing_resist(resists: Array) -> float:
	var product: float = 1.0
	for r in resists:
		product *= (1.0 - r)
	var total: float = 1.0 - product
	return min(total, 0.67)
# =============================================================================
# === ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ ДЛЯ ОРУЖИЯ ===
# =============================================================================
# Возвращает эффективную дальность оружия в клетках (для расчёта штрафов точности)
static func get_effective_range(weapon: WeaponData) -> int:
	match weapon.weapon_type:
		"pistols": return 8
		"smg": return 10
		"shotguns": return 5
		"rifles": return 15
		"marksman": return 25
		"heavy_weapons": return 20
		"energy": return 18
		"throwing": return 6
		"melee", "unarmed": return 1
		_: return 10
# =============================================================================
# === УДАЧА ===
# =============================================================================

# Шанс выжить при смертельном ударе ("Монетка")
static func luck_survival_chance(luck: int) -> float:
	return 1.0 + (luck / 5.0)

# Множитель шанса появления / качества лута
static func luck_loot_multiplier(luck: int) -> float:
	return 1.0 + (luck / 100.0)
