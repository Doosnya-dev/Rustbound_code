
extends Resource
class_name CharacterOrgans


enum InternalBleedingSeverity {
	NONE,
	MINOR,
	SEVERE
}


# =============================================================================
# СОСТОЯНИЕ ОРГАНОВ
# =============================================================================
# slot_name -> Dictionary:
# {
#     "data": OrganData,
#     "hp_current": int,
#     "is_installed": bool,
#     "is_ruptured": bool,
#     "internal_bleeding_severity": int,
#     "internal_bleed_rate": float,
#     "internal_bleeding_active": bool,
#     "regen_remainder": float
# }
#
# OrganData хранит шаблон органа.
# Здесь хранятся индивидуальные состояния органов персонажа.

var slots: Dictionary = {}


# =============================================================================
# УСТАНОВКА И УДАЛЕНИЕ
# =============================================================================

func install_organ(
	slot_name: String,
	data: OrganData,
	is_installed: bool = true
) -> bool:
	if slot_name.is_empty() or data == null:
		return false

	slots[slot_name] = {
		"data": data,
		"hp_current": maxi(0, data.hp_max),
		"is_installed": is_installed,
		"is_ruptured": false,
		"internal_bleeding_severity": InternalBleedingSeverity.NONE,
		"internal_bleed_rate": 0.0,
		"internal_bleeding_active": false,
		"regen_remainder": 0.0
	}

	return true


func remove_organ(slot_name: String) -> OrganData:
	if not slots.has(slot_name):
		return null

	var entry: Dictionary = slots[slot_name]
	var data: OrganData = entry.get("data", null)

	slots.erase(slot_name)
	return data


func set_organ_installed(slot_name: String, installed: bool) -> bool:
	if not slots.has(slot_name):
		return false

	var entry: Dictionary = slots[slot_name]
	entry["is_installed"] = installed

	if not installed:
		_clear_internal_bleeding(entry)

	return true


func is_organ_installed(slot_name: String) -> bool:
	if not slots.has(slot_name):
		return false

	return bool(slots[slot_name].get("is_installed", false))


# =============================================================================
# ДОСТУП К СОСТОЯНИЮ
# =============================================================================

func has_organ(slot_name: String) -> bool:
	return (
		slots.has(slot_name)
		and is_organ_installed(slot_name)
	)


func get_organ(slot_name: String) -> Dictionary:
	if not slots.has(slot_name):
		return {}

	return slots[slot_name]


func get_organ_data(slot_name: String) -> OrganData:
	if not slots.has(slot_name):
		return null

	return slots[slot_name].get("data", null)


func get_organ_hp(slot_name: String) -> int:
	if not slots.has(slot_name):
		return 0

	return int(slots[slot_name].get("hp_current", 0))


func get_organ_hp_ratio(slot_name: String) -> float:
	if not slots.has(slot_name):
		return 0.0

	var entry: Dictionary = slots[slot_name]
	var data: OrganData = entry.get("data", null)

	if data == null or data.hp_max <= 0:
		return 0.0

	return clampf(
		float(entry.get("hp_current", 0)) / float(data.hp_max),
		0.0,
		1.0
	)


func get_all_slots() -> Array:
	return slots.keys()


func get_slots_in_zone(body_zone: String) -> Array:
	var result: Array = []

	for slot_name in slots:
		var entry: Dictionary = slots[slot_name]
		var data: OrganData = entry.get("data", null)

		if data == null:
			continue

		if not bool(entry.get("is_installed", false)):
			continue

		if data.body_zone == body_zone:
			result.append(slot_name)

	return result


# =============================================================================
# ПОВРЕЖДЕНИЕ И ВОССТАНОВЛЕНИЕ
# =============================================================================

func damage_organ(slot_name: String, damage: int) -> void:
	if not has_organ(slot_name) or damage <= 0:
		return

	var entry: Dictionary = slots[slot_name]

	entry["hp_current"] = maxi(
		0,
		int(entry.get("hp_current", 0)) - damage
	)


func heal_organ(slot_name: String, amount: int) -> void:
	if not has_organ(slot_name) or amount <= 0:
		return

	var entry: Dictionary = slots[slot_name]
	var data: OrganData = entry.get("data", null)

	if data == null:
		return

	entry["hp_current"] = mini(
		maxi(0, data.hp_max),
		int(entry.get("hp_current", 0)) + amount
	)


func is_organ_dead(slot_name: String) -> bool:
	return (
		has_organ(slot_name)
		and get_organ_hp(slot_name) <= 0
	)


# =============================================================================
# РАЗРЫВЫ ОРГАНОВ
# =============================================================================
# Разрыв — отдельное состояние, не равное обычному снижению HP.
# damage может быть равен 0, если повреждение уже рассчитано другим модулем.

func rupture_organ(
	slot_name: String,
	damage: int = 0,
	bleeding_severity: int = InternalBleedingSeverity.SEVERE
) -> Dictionary:
	if not has_organ(slot_name):
		return {
			"success": false,
			"error": "Organ slot not found."
		}

	if damage > 0:
		damage_organ(slot_name, damage)

	var entry: Dictionary = slots[slot_name]
	entry["is_ruptured"] = true

	var bleeding_result: Dictionary = start_internal_bleeding(
		slot_name,
		bleeding_severity
	)

	return {
		"success": true,
		"slot": slot_name,
		"is_ruptured": true,
		"internal_bleeding": bleeding_result
	}


func is_organ_ruptured(slot_name: String) -> bool:
	if not has_organ(slot_name):
		return false

	return bool(slots[slot_name].get("is_ruptured", false))


# =============================================================================
# ВНУТРЕННИЕ КРОВОТЕЧЕНИЯ
# =============================================================================
# Скорость задаётся в OrganData, мл/мин.
# Кровотечение не создаёт WoundData.

func start_internal_bleeding(
	slot_name: String,
	severity: int = InternalBleedingSeverity.SEVERE
) -> Dictionary:
	if not has_organ(slot_name):
		return {
			"success": false,
			"error": "Organ slot not found."
		}

	if (
		severity != InternalBleedingSeverity.MINOR
		and severity != InternalBleedingSeverity.SEVERE
	):
		return {
			"success": false,
			"error": "Invalid internal bleeding severity."
		}

	var entry: Dictionary = slots[slot_name]
	var data: OrganData = entry.get("data", null)

	if data == null:
		return {
			"success": false,
			"error": "Organ data is missing."
		}

	if not data.can_bleed_internally():
		return {
			"success": false,
			"error": "Organ cannot bleed internally."
		}

	var bleed_rate: float = 0.0

	match severity:
		InternalBleedingSeverity.MINOR:
			bleed_rate = data.internal_bleed_rate_minor_ml_min

		InternalBleedingSeverity.SEVERE:
			bleed_rate = data.internal_bleed_rate_severe_ml_min

	if bleed_rate <= 0.0:
		return {
			"success": false,
			"error": "Organ has no configured bleeding rate."
		}

	entry["internal_bleeding_severity"] = severity
	entry["internal_bleed_rate"] = bleed_rate
	entry["internal_bleeding_active"] = true

	return {
		"success": true,
		"slot": slot_name,
		"severity": severity,
		"bleed_rate_ml_min": bleed_rate
	}


func stop_internal_bleeding(slot_name: String) -> bool:
	if not slots.has(slot_name):
		return false

	var entry: Dictionary = slots[slot_name]
	_clear_internal_bleeding(entry)

	return true


func _clear_internal_bleeding(entry: Dictionary) -> void:
	entry["internal_bleeding_active"] = false
	entry["internal_bleeding_severity"] = InternalBleedingSeverity.NONE
	entry["internal_bleed_rate"] = 0.0


func is_internal_bleeding(slot_name: String) -> bool:
	if not has_organ(slot_name):
		return false

	var entry: Dictionary = slots[slot_name]

	return (
		bool(entry.get("internal_bleeding_active", false))
		and float(entry.get("internal_bleed_rate", 0.0)) > 0.0
	)


func get_internal_bleed_rate(slot_name: String) -> float:
	if not is_internal_bleeding(slot_name):
		return 0.0

	return float(slots[slot_name].get("internal_bleed_rate", 0.0))


# Общая скорость внутренней кровопотери всех органов, мл/мин.

func get_total_internal_bleed_rate() -> float:
	var total: float = 0.0

	for slot_name in slots:
		total += get_internal_bleed_rate(slot_name)

	return total


func get_internal_bleeding_records() -> Array[Dictionary]:
	var result: Array[Dictionary] = []

	for slot_name in slots:
		if not is_internal_bleeding(slot_name):
			continue

		var entry: Dictionary = slots[slot_name]
		var data: OrganData = entry.get("data", null)

		result.append({
			"slot": slot_name,
			"organ_id": data.organ_id if data != null else "",
			"severity": int(entry.get(
				"internal_bleeding_severity",
				InternalBleedingSeverity.NONE
			)),
			"bleed_rate_ml_min": get_internal_bleed_rate(slot_name)
		})

	return result


# =============================================================================
# ВЫБОР ОРГАНА ПРИ ПОПАДАНИИ
# =============================================================================
# Учитывает hit_weight органов внутри анатомической зоны.
# Сохраняет вероятность попадания в мягкие ткани.
# Возвращает слот или "".

func roll_organ_hit(
	body_zone: String,
	rng: RandomNumberGenerator = null
) -> String:
	var candidates: Array[Dictionary] = []
	var total_weight: int = 0

	for slot_name in slots:
		if not has_organ(slot_name):
			continue

		var entry: Dictionary = slots[slot_name]
		var data: OrganData = entry.get("data", null)

		if data == null or data.body_zone != body_zone:
			continue

		if data.hit_weight <= 0:
			continue

		candidates.append({
			"slot": slot_name,
			"weight": data.hit_weight
		})

		total_weight += data.hit_weight

	if total_weight <= 0:
		return ""

	var organ_hit_chance: int = mini(70, total_weight)

	var roll_organ: int

	if rng != null:
		roll_organ = rng.randi_range(1, 100)
	else:
		roll_organ = randi_range(1, 100)

	if roll_organ > organ_hit_chance:
		return ""

	var target_roll: int

	if rng != null:
		target_roll = rng.randi_range(1, total_weight)
	else:
		target_roll = randi_range(1, total_weight)

	var accumulated: int = 0

	for candidate in candidates:
		accumulated += int(candidate["weight"])

		if target_roll <= accumulated:
			return str(candidate["slot"])

	return ""


# =============================================================================
# ПРОВЕРКА СМЕРТЕЛЬНЫХ ПОВРЕЖДЕНИЙ
# =============================================================================
# ""         — смертельного повреждения органов нет.
# "instant"  — разрушен критический орган.
# "next_turn" — утрачена функция обоих лёгких или другого жизненно
#              важного органа, требующего отдельной обработки.

func check_lethal() -> String:
	var brain_dead: bool = is_organ_dead("brain")
	var heart_dead: bool = is_organ_dead("heart")

	if brain_dead or heart_dead:
		return "instant"

	var left_lung_dead: bool = (
		is_organ_dead("left_lung")
		or is_organ_dead("lungs_left")
	)

	var right_lung_dead: bool = (
		is_organ_dead("right_lung")
		or is_organ_dead("lungs_right")
	)

	if left_lung_dead and right_lung_dead:
		return "next_turn"

	# Дополнительная проверка критичности из OrganData.
	for slot_name in slots:
		if not has_organ(slot_name):
			continue

		var entry: Dictionary = slots[slot_name]
		var data: OrganData = entry.get("data", null)

		if data == null or get_organ_hp(slot_name) > 0:
			continue

		if data.criticality == "critical":
			return "instant"

	return ""


# =============================================================================
# РЕГЕНЕРАЦИЯ ОРГАНОВ
# =============================================================================
# Вызывается извне с количеством прошедших игровых часов.
# Дробный остаток сохраняется между тиками, чтобы скорость восстановления
# не зависела от частоты вызова функции.

func regen_tick(hours_passed: float) -> void:
	if hours_passed <= 0.0:
		return

	for slot_name in slots:
		if not has_organ(slot_name):
			continue

		var entry: Dictionary = slots[slot_name]
		var data: OrganData = entry.get("data", null)

		if data == null or data.regen_per_hour <= 0.0:
			continue

		var hp: int = int(entry.get("hp_current", 0))
		var max_hp: int = maxi(0, data.hp_max)

		if hp >= max_hp:
			entry["regen_remainder"] = 0.0
			continue

		var accumulated_gain: float = (
			float(entry.get("regen_remainder", 0.0))
			+ data.regen_per_hour * hours_passed
		)

		var hp_gain: int = int(floor(accumulated_gain))

		entry["regen_remainder"] = accumulated_gain - float(hp_gain)

		if hp_gain > 0:
			entry["hp_current"] = mini(max_hp, hp + hp_gain)
