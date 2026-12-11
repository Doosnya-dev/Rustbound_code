extends ItemData
class_name ArmorData

# =============================================================================
# ПОКРЫТИЕ ЗОН
# =============================================================================
# Формат записи:
# {
#     "zone": "thorax",              # ключ зоны
#     "pc": 6,                       # protection class (0-9)
#     "material": "composite",       # строка-справочник
#     "durability": 100,             # % текущей прочности зоны
#     "dr": {                        # % сопротивления по типам урона
#         "physical_pierce": 40,
#         "physical_cut": 35,
#         "physical_blunt": 30,
#         "fire": 30,
#         "energy": 35,
#         "toxic": 20,
#         "radiation": 25,
#         "electric": 40,
#         "psychic": 15
#     },
#     "is_active": false,            # активная защита на зоне
#     "active_bonus_pc": 0,          # +pc против энергии если активно
#     "battery_charge": 0            # 0-100% заряда (если активно)
# }
@export var covered_zones: Array[Dictionary] = []
@export var set_id: String = ""
# =============================================================================
# СЛОЙ И БЛОКИРОВКИ
# =============================================================================
@export var clothing_layer: int = 4
@export var additional_zones: Array[String] = []
@export var blocks_slots: Array[Dictionary] = []

# =============================================================================
# ЭКЗОСКЕЛЕТ
# =============================================================================
@export var is_exoskeleton: bool = false

# =============================================================================
# ТРЕБОВАНИЯ
# =============================================================================
@export var required_strength: int = 0
@export var required_endurance: int = 0
@export var required_skill_id: String = ""
@export var required_skill_value: int = 0

# =============================================================================
# ВЛИЯНИЕ НА ПЕРСОНАЖА
# =============================================================================
@export var stealth_penalty: int = 0
@export var dexterity_penalty: int = 0
@export var movement_ap_penalty: int = 0
@export var carry_weight_bonus: int = 0
@export var heat_resist_mod: int = 0
@export var cold_resist_mod: int = 0

# =============================================================================
# ВСТРОЕННОЕ ОРУЖИЕ
# =============================================================================
@export var built_in_weapon: WeaponData = null
@export var special_attack_id: String = ""
@export var special_attack_ap_cost: int = 0
@export var special_attack_cooldown: int = 0

# =============================================================================
# ХЕЛПЕРЫ
# =============================================================================
func get_zone_data(zone: String) -> Dictionary:
	for entry in covered_zones:
		if entry.get("zone", "") == zone:
			return entry
	return {}

func has_zone(zone: String) -> bool:
	return not get_zone_data(zone).is_empty()

func get_zone_pc(zone: String) -> int:
	var data = get_zone_data(zone)
	if data.is_empty():
		return 0
	return data.get("pc", 0)

func get_zone_dr(zone: String, damage_type: String) -> int:
	var data = get_zone_data(zone)
	if data.is_empty():
		return 0
	var dr_dict = data.get("dr", {})
	return dr_dict.get(damage_type, 0)

func get_zone_durability(zone: String) -> int:
	var data = get_zone_data(zone)
	if data.is_empty():
		return 0
	return data.get("durability", 0)

func get_material(zone: String) -> String:
	var data = get_zone_data(zone)
	if data.is_empty():
		return ""
	return data.get("material", "")

# =============================================================================
# АКТИВНАЯ ЗАЩИТА — УПРАВЛЕНИЕ
# =============================================================================
func get_active_zones() -> Array:
	var result: Array = []
	for entry in covered_zones:
		if entry.get("is_active", false):
			result.append(entry.get("zone", ""))
	return result

func has_active_protection() -> bool:
	return not get_active_zones().is_empty()

func consume_battery(zone: String, amount: int) -> bool:
	for entry in covered_zones:
		if entry.get("zone", "") == zone and entry.get("is_active", false):
			var charge = entry.get("battery_charge", 0)
			if charge < amount:
				return false
			entry["battery_charge"] = max(0, charge - amount)
			return true
	return false

func get_battery_charge(zone: String) -> int:
	for entry in covered_zones:
		if entry.get("zone", "") == zone:
			return entry.get("battery_charge", 0)
	return 0
