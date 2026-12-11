
extends Node
class_name ArmorController

# =============================================================================
# ARMOR CONTROLLER
# Физическая обработка попадания по послойной броне.
#
# ArmorData:
#   хранит надетую броню, материал, PC, прочность и DR.
#
# ArmorController:
#   обрабатывает рикошет, пробитие и износ.
#
# ArmorImpactSolver:
#   рассчитывает рикошет.
#
# PenetrationSolver:
#   рассчитывает пробитие и остаточную скорость.
#
# BluntTraumaCalculator:
#   получает физические данные для расчёта запреградного воздействия.
# =============================================================================

const LAYER_OUTER: int = 4
const LAYER_INNER: int = 1

const MIN_VELOCITY: float = 0.000001
const MIN_MASS: float = 0.000001
const MIN_DIAMETER: float = 0.000001


# Профили материалов задаются отдельно от ArmorData.
#
# Ключ — значение ArmorData.material.
#
# Обязательные параметры:
# thickness_mm
# k_eng
#
# Дополнительные параметры:
# pair_efficiency
# kv_res
# ricochet_critical_angle_deg
# tangent_retention
# normal_retention
# pair_data
#
# Значения должны соответствовать конкретному материалу и боеприпасу.
@export var material_profiles: Dictionary = {}


# =============================================================================
# ОСНОВНОЙ ФИЗИЧЕСКИЙ РАСЧЁТ
# =============================================================================

func resolve_ballistic_impact(
	state: PlayerState,
	body_zone: String,
	impact_data: Dictionary
) -> Dictionary:

	var result: Dictionary = {
		"success": false,
		"valid": false,
		"error": "",

		"body_zone": body_zone,

		"ricochet": false,
		"penetrated": false,
		"stopped": false,

		"stopped_by_layer": 0,

		"initial_velocity": Vector3.ZERO,
		"remaining_velocity": Vector3.ZERO,

		"initial_speed_mps": 0.0,
		"remaining_speed_mps": 0.0,

		"mass_g": 0.0,
		"diameter_mm": 0.0,

		"layers_hit": [],
		"layers_penetrated": [],
		"layer_results": [],

		"blunt_context": {},

		"armor_wear": int(impact_data.get("armor_wear", 0))
	}

	if state == null:
		return _error_result(result, "PlayerState is null.")

	if body_zone.is_empty():
		return _error_result(result, "Body zone is empty.")

	if not state.equipped is Dictionary:
		return _error_result(result, "Equipment data is invalid.")

	if not impact_data.has("mass_g"):
		return _error_result(result, "Projectile mass is missing.")

	if not impact_data.has("diameter_mm"):
		return _error_result(result, "Projectile diameter is missing.")

	if not impact_data.has("incoming_velocity"):
		return _error_result(result, "Incoming velocity is missing.")

	if not impact_data.has("surface_normal"):
		return _error_result(result, "Surface normal is missing.")

	var mass_g: float = float(impact_data["mass_g"])
	var diameter_mm: float = float(impact_data["diameter_mm"])

	var velocity: Vector3 = impact_data["incoming_velocity"]
	var normal: Vector3 = impact_data["surface_normal"]

	if mass_g <= MIN_MASS or not is_finite(mass_g):
		return _error_result(result, "Invalid projectile mass.")

	if diameter_mm <= MIN_DIAMETER or not is_finite(diameter_mm):
		return _error_result(result, "Invalid projectile diameter.")

	if not _valid_vector(velocity):
		return _error_result(result, "Invalid incoming velocity.")

	if not _valid_vector(normal):
		return _error_result(result, "Invalid surface normal.")

	if velocity.length() <= MIN_VELOCITY:
		return _error_result(result, "Projectile velocity is too small.")

	if normal.length_squared() <= MIN_VELOCITY:
		return _error_result(result, "Surface normal is too small.")

	normal = normal.normalized()

	if velocity.normalized().dot(normal) >= 0.0:
		return _error_result(
			result,
			"Surface normal must face the incoming projectile."
		)

	var mass_kg: float = mass_g / 1000.0

	result["initial_velocity"] = velocity
	result["remaining_velocity"] = velocity
	result["initial_speed_mps"] = velocity.length()
	result["remaining_speed_mps"] = velocity.length()
	result["mass_g"] = mass_g
	result["diameter_mm"] = diameter_mm

	var zone_layers: Dictionary = state.equipped.get(body_zone, {})

	var profiles: Dictionary = material_profiles

	if impact_data.has("material_profiles"):
		if impact_data["material_profiles"] is Dictionary:
			profiles = impact_data["material_profiles"]

	var current_velocity: Vector3 = velocity

	var armor_wear: int = maxi(
		0,
		int(impact_data.get("armor_wear", 0))
	)

	var layer_results: Array[Dictionary] = []

	var layers_hit: Array[int] = []
	var layers_penetrated: Array[int] = []

	var encountered_armor: bool = false

	# -------------------------------------------------------------------------
	# ПРОХОД ПО СЛОЯМ СНАРУЖИ ВНУТРЬ
	# -------------------------------------------------------------------------

	for layer in range(LAYER_OUTER, LAYER_INNER - 1, -1):

		var item: Variant = zone_layers.get(layer, null)

		if not item is ArmorData:
			continue

		var armor: ArmorData = item as ArmorData
		var zone_data: Dictionary = armor.get_zone_data(body_zone)

		if zone_data.is_empty():
			continue

		var durability: int = int(
			zone_data.get("durability", 100)
		)

		if durability <= 0:
			continue

		var pc: int = armor.get_zone_pc(body_zone)

		if pc <= 0:
			continue

		encountered_armor = true
		layers_hit.append(layer)

		var material: String = armor.get_material(body_zone)

		if material.is_empty():
			return _error_result(
				result,
				"Armor material is missing at layer %d." % layer
			)

		if not profiles.has(material):
			return _error_result(
				result,
				"Material profile is missing: %s." % material
			)

		var profile: Dictionary = profiles[material]

		if not profile.has("thickness_mm"):
			return _error_result(
				result,
				"Material profile %s has no thickness_mm." % material
			)

		if not profile.has("k_eng"):
			return _error_result(
				result,
				"Material profile %s has no k_eng." % material
			)

		var thickness_mm: float = float(profile["thickness_mm"])
		var k_eng: float = float(profile["k_eng"])

		if thickness_mm <= 0.0 or not is_finite(thickness_mm):
			return _error_result(
				result,
				"Invalid armor thickness for material %s." % material
			)

		if k_eng <= 0.0 or not is_finite(k_eng):
			return _error_result(
				result,
				"Invalid penetration coefficient for material %s." % material
			)

		# Прочность влияет на локальную целостность участка.
		var local_integrity: float = clampf(
			float(durability) / 100.0,
			0.0,
			1.0
		)

		var pair_efficiency: float = float(
			profile.get("pair_efficiency", 1.0)
		)

		var kv_res: float = float(
			profile.get("kv_res", 0.95)
		)

		var current_speed: float = current_velocity.length()

		if current_speed <= MIN_VELOCITY:
			break

		# ---------------------------------------------------------------------
		# УГОЛ ПОПАДАНИЯ
		# ---------------------------------------------------------------------

		var incidence_angle_deg: float = rad_to_deg(
			acos(
				clampf(
					absf(current_velocity.normalized().dot(normal)),
					0.0,
					1.0
				)
			)
		)

		# ---------------------------------------------------------------------
		# РИКОШЕТ
		# ---------------------------------------------------------------------

		var pair_data: Dictionary = profile.get(
			"pair_data",
			impact_data.get("pair_data", {})
		)

		var impact_result: Dictionary = ArmorImpactSolver.resolve_impact(
			current_velocity,
			normal,
			profile,
			pair_data
		)

		if not bool(impact_result.get("success", false)):
			return _error_result(
				result,
				"ArmorImpactSolver failed at layer %d: %s"
				% [
					layer,
					str(impact_result.get("error", "Unknown error"))
				]
			)

		var layer_result: Dictionary = {
			"layer": layer,
			"material": material,
			"durability_before": durability,
			"thickness_mm": thickness_mm,
			"incidence_angle_deg": incidence_angle_deg,
			"velocity_before": current_velocity,
			"speed_before_mps": current_speed,
			"ricochet": false,
			"penetrated": false,
			"stopped": false,
			"velocity_after": Vector3.ZERO,
			"speed_after_mps": 0.0
		}

		# Износ применяется к каждому реально поражённому слою.
		if armor_wear > 0:
			_apply_durability_loss(
				armor,
				body_zone,
				armor_wear
			)

		if bool(impact_result.get("should_ricochet", false)):

			var ricochet_velocity: Vector3 = impact_result.get(
				"velocity_after",
				Vector3.ZERO
			)

			layer_result["ricochet"] = true
			layer_result["velocity_after"] = ricochet_velocity
			layer_result["speed_after_mps"] = ricochet_velocity.length()

			layer_results.append(layer_result)

			result["ricochet"] = true
			result["penetrated"] = false
			result["stopped"] = false
			result["stopped_by_layer"] = layer

			result["remaining_velocity"] = ricochet_velocity
			result["remaining_speed_mps"] = ricochet_velocity.length()

			result["layers_hit"] = layers_hit
			result["layer_results"] = layer_results

			result["blunt_context"] = _build_blunt_context(
				mass_kg,
				current_velocity,
				ricochet_velocity,
				normal
			)

			result["success"] = true
			result["valid"] = true

			return result

		# ---------------------------------------------------------------------
		# ПРОБИТИЕ
		# ---------------------------------------------------------------------

		var penetration_result: Dictionary = (
			PenetrationSolver.resolve_penetration(
				mass_g,
				current_speed,
				diameter_mm,
				thickness_mm,
				incidence_angle_deg,
				k_eng,
				pair_efficiency,
				local_integrity,
				kv_res
			)
		)

		if not bool(penetration_result.get("success", false)):
			return _error_result(
				result,
				"PenetrationSolver failed at layer %d: %s"
				% [
					layer,
					str(penetration_result.get("error", "Unknown error"))
				]
			)

		var penetrated: bool = bool(
			penetration_result.get("penetrated", false)
		)

		if penetrated:

			var residual_speed: float = float(
				penetration_result.get("residual_velocity_mps", 0.0)
			)

			if not is_finite(residual_speed) or residual_speed < 0.0:
				return _error_result(
					result,
					"Invalid residual velocity at layer %d." % layer
				)

			var direction: Vector3 = current_velocity.normalized()

			var residual_velocity: Vector3 = (
				direction * residual_speed
			)

			layer_result["penetrated"] = true
			layer_result["velocity_after"] = residual_velocity
			layer_result["speed_after_mps"] = residual_speed
			layer_result["penetration_result"] = penetration_result

			layers_penetrated.append(layer)
			layer_results.append(layer_result)

			current_velocity = residual_velocity

			if residual_speed <= MIN_VELOCITY:
				result["stopped"] = true
				result["stopped_by_layer"] = layer
				break

		else:

			layer_result["stopped"] = true
			layer_result["velocity_after"] = Vector3.ZERO
			layer_result["speed_after_mps"] = 0.0
			layer_result["penetration_result"] = penetration_result

			layer_results.append(layer_result)

			result["stopped"] = true
			result["stopped_by_layer"] = layer

			current_velocity = Vector3.ZERO
			break

	# -------------------------------------------------------------------------
	# ИТОГ
	# -------------------------------------------------------------------------

	result["layers_hit"] = layers_hit
	result["layers_penetrated"] = layers_penetrated
	result["layer_results"] = layer_results

	result["remaining_velocity"] = current_velocity
	result["remaining_speed_mps"] = current_velocity.length()

	if not encountered_armor:
		result["penetrated"] = true
		result["stopped"] = false
		result["remaining_velocity"] = velocity
		result["remaining_speed_mps"] = velocity.length()

	elif not result["ricochet"] and not result["stopped"]:
		result["penetrated"] = true

	if result["stopped"]:
		result["penetrated"] = false

		result["blunt_context"] = _build_blunt_context(
			mass_kg,
			velocity,
			Vector3.ZERO,
			normal
		)

	result["success"] = true
	result["valid"] = true

	return result


# =============================================================================
# КОНТЕКСТ ДЛЯ ЗАПРЕГРАДНОЙ ТРАВМЫ
# =============================================================================

static func _build_blunt_context(
	mass_kg: float,
	velocity_before: Vector3,
	velocity_after: Vector3,
	surface_normal: Vector3
) -> Dictionary:

	return {
		"mass_kg": mass_kg,
		"velocity_before": velocity_before,
		"velocity_after": velocity_after,
		"surface_normal": surface_normal.normalized()
	}


# =============================================================================
# СОВМЕСТИМОСТЬ СО СТАРЫМ DAMAGE MANAGER
# =============================================================================

# Старый вызов с incoming_penetration и incoming_damage
# больше не может выполнять физический расчёт.
#
# Метод оставлен, чтобы старые вызовы не приводили к ошибке
# отсутствующего метода. Он намеренно возвращает ошибку.
func resolve_impact(
	state: PlayerState,
	body_zone: String,
	damage_type: String,
	incoming_penetration: float,
	incoming_damage: float,
	armor_wear: int = 0,
	rng: RandomNumberGenerator = null
) -> Dictionary:

	return {
		"valid": false,
		"success": false,
		"error": "Legacy armor calculation is disabled. Use resolve_ballistic_impact().",
		"body_zone": body_zone,
		"damage_type": damage_type,
		"initial_penetration": incoming_penetration,
		"initial_damage": incoming_damage
	}


# =============================================================================
# СОПРОТИВЛЕНИЕ УРОНУ
# =============================================================================

static func get_zone_damage_reduction(
	state: PlayerState,
	body_zone: String,
	damage_type: String
) -> float:

	if state == null:
		return 0.0

	return clampf(
		state.get_zone_dr(body_zone, damage_type),
		0.0,
		1.0
	)


# =============================================================================
# ИЗНОС БРОНИ
# =============================================================================

static func _apply_durability_loss(
	armor: ArmorData,
	body_zone: String,
	amount: int
) -> void:

	if armor == null or amount <= 0:
		return

	for i in range(armor.covered_zones.size()):

		var entry: Dictionary = armor.covered_zones[i]

		if entry.get("zone", "") != body_zone:
			continue

		var durability: int = int(
			entry.get("durability", 100)
		)

		entry["durability"] = maxi(
			0,
			durability - amount
		)

		armor.covered_zones[i] = entry
		return


# =============================================================================
# ИНФОРМАЦИЯ О ЗАЩИТЕ
# =============================================================================

static func get_zone_protection(
	state: PlayerState,
	body_zone: String
) -> Dictionary:

	var result: Dictionary = {
		"body_zone": body_zone,
		"total_pc": 0,
		"layers": []
	}

	if state == null:
		return result

	if not state.equipped is Dictionary:
		return result

	var zone_layers: Dictionary = state.equipped.get(
		body_zone,
		{}
	)

	var total_pc: int = 0

	for layer in range(LAYER_OUTER, LAYER_INNER - 1, -1):

		var item: Variant = zone_layers.get(layer, null)

		if not item is ArmorData:
			continue

		var armor: ArmorData = item as ArmorData
		var zone_data: Dictionary = armor.get_zone_data(body_zone)

		if zone_data.is_empty():
			continue

		var durability: int = int(
			zone_data.get("durability", 100)
		)

		var pc: int = 0

		if durability > 0:
			pc = armor.get_zone_pc(body_zone)

		var active: bool = bool(
			zone_data.get("is_active", false)
		)

		var battery: int = int(
			zone_data.get("battery_charge", 0)
		)

		var active_bonus: int = 0

		if active and battery > 0:
			active_bonus = int(
				zone_data.get("active_bonus_pc", 0)
			)

		total_pc += pc

		result["layers"].append({
			"layer": layer,
			"pc": pc,
			"active_bonus_pc": active_bonus,
			"durability": durability,
			"material": armor.get_material(body_zone)
		})

	result["total_pc"] = total_pc

	return result


# =============================================================================
# ВАЛИДАЦИЯ
# =============================================================================

static func _valid_vector(value: Vector3) -> bool:
	return (
		is_finite(value.x)
		and is_finite(value.y)
		and is_finite(value.z)
	)


static func _error_result(
	result: Dictionary,
	message: String
) -> Dictionary:

	result["success"] = false
	result["valid"] = false
	result["error"] = message

	return result
