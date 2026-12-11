
extends Resource
class_name OrganData


# =============================================================================
# ИДЕНТИФИКАЦИЯ
# =============================================================================
@export var organ_id: String = ""
@export var organ_slot: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""

# biological, cybernetic, synthetic, polymer, bionic
@export var organ_type: String = "biological"


# =============================================================================
# АНАТОМИЯ
# =============================================================================
@export var body_zone: String = "torso"
@export var hit_weight: int = 10

@export var allowed_races: Array[String] = []


# =============================================================================
# HP И ВОССТАНОВЛЕНИЕ
# =============================================================================
@export var hp_max: int = 100
@export var regen_per_hour: float = 0.0


# =============================================================================
# ВНУТРЕННИЕ КРОВОТЕЧЕНИЯ
# =============================================================================
# Скорость внутренней кровопотери в миллилитрах в минуту.
# Эти значения задаются индивидуально для каждого органа.
# 0.0 означает, что данный орган не создаёт кровопотерю
# соответствующей степени.

@export_group("Internal Bleeding")

@export_range(0.0, 5000.0, 0.1)
var internal_bleed_rate_minor_ml_min: float = 5.0

@export_range(0.0, 5000.0, 0.1)
var internal_bleed_rate_severe_ml_min: float = 80.0


# =============================================================================
# СМЕРТЬ И КРИТИЧНОСТЬ
# =============================================================================
# critical = смерть мгновенно при 0 (мозг, сердце)
# vital = смерть через ход или эффекты (лёгкие)
# major = тяжёлые последствия (печень, почки)
# minor = терпимо (селезёнка, аппендикс)

@export var criticality: String = "minor"


# =============================================================================
# ГНИЕНИЕ (ДЛЯ ИЗВЛЕЧЁННЫХ)
# =============================================================================
@export var decay_rate_mod: float = 1.0


# =============================================================================
# ИЗВЛЕЧЕНИЕ / ПЕРЕСАДКА
# =============================================================================
@export var extractable: bool = true
@export var transplantable: bool = true


# =============================================================================
# ЭФФЕКТЫ
# =============================================================================
# Список ID дебаффов, которые накладываются при падении HP ниже порога.
# Формат: [{"threshold": 50, "debuff_id": "liver_damage_mid"}, ...]

@export var damage_debuffs: Array[Dictionary] = []
@export var zero_debuff_id: String = ""


# =============================================================================
# ОБЩИЕ ПОЛЯ
# =============================================================================
@export var weight: float = 0.5
@export var base_value: int = 100
@export var icon: Texture2D = null
@export var stackable: bool = false
@export var max_stack_size: int = 1
@export var inventory_width: int = 1
@export var inventory_height: int = 1


# =============================================================================
# ХЕЛПЕРЫ
# =============================================================================
func is_critical() -> bool:
	return criticality == "critical"


func is_vital() -> bool:
	return criticality == "vital"


func can_regen() -> bool:
	return regen_per_hour > 0.0


func can_bleed_internally() -> bool:
	return internal_bleed_rate_minor_ml_min > 0.0 \
		or internal_bleed_rate_severe_ml_min > 0.0


func get_debuff_for_hp(hp_ratio: float) -> String:
	var result: String = ""
	var hp_percent: int = int(hp_ratio * 100.0)

	for entry in damage_debuffs:
		var threshold: int = int(entry.get("threshold", 0))

		if hp_percent <= threshold:
			result = str(entry.get("debuff_id", ""))

	return result
