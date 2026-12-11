
extends Node
class_name DamageManager


signal wound_created(wound: WoundData)
signal vessel_damage_registered(result: Dictionary)
signal impact_processed(result: Dictionary)


var wound_manager: WoundManager = WoundManager.new()


func process_impact(
	state: PlayerState,
	impact: Dictionary
) -> Dictionary:

	if state == null:
		return _error("PlayerState is null.")

	if state.is_dead:
		return _error("Actor is dead.")

	if not impact.has("armor_result"):
		return _error("Armor result is missing.")

	var armor_result: Dictionary = impact["armor_result"]

	if not armor_result.get("success", false):
		return _error("Armor calculation failed.")

	var penetrated: bool = bool(
		armor_result.get("penetrated", false)
	)

	var result: Dictionary = {
		"success": true,
		"penetrated": penetrated,
		"armor_result": armor_result,
		"wound_result": {},
		"blunt_result": {},
		"vessel_results": [],
		"organ_results": [],
		"created_wound": false
	}

	# --------------------------------------------------
	# 1. Раневая баллистика
	# --------------------------------------------------

	if penetrated:
		if not impact.has("projectile_data"):
			return _error("Projectile data is missing.")

		if not impact.has("segments"):
			return _error("Anatomical segments are missing.")

		var wound_result: Dictionary = (
			WoundBallisticsCalculator.calculate_wound(
				impact["projectile_data"],
				impact["segments"],
				float(impact.get("initial_velocity_mps", 0.0))
			)
		)

		if not wound_result.get("success", false):
			return _error(
				"Wound ballistics failed: %s"
				% wound_result.get("error", "Unknown error")
			)

		result["wound_result"] = wound_result

	# --------------------------------------------------
	# 2. Запреградная и тупая травма
	# --------------------------------------------------

	if impact.has("blunt_data"):
		var blunt_data: Dictionary = impact["blunt_data"]

		var required_blunt_fields: Array[String] = [
			"mass_kg",
			"velocity_before",
			"velocity_after",
			"surface_normal",
			"effective_coupled_mass",
			"effective_area_m2",
			"reference_area_m2",
			"damping_coefficient",
			"stiffness",
			"padding_factor",
			"chest_mass_kg",
			"chest_thickness_m"
		]

		for field in required_blunt_fields:
			if not blunt_data.has(field):
				return _error(
					"Blunt data is missing field: %s" % field
				)

		var blunt_result: Dictionary = (
			BluntTraumaCalculator.calculate(
				float(blunt_data["mass_kg"]),
				blunt_data["velocity_before"],
				blunt_data["velocity_after"],
				blunt_data["surface_normal"],
				float(blunt_data["effective_coupled_mass"]),
				float(blunt_data["effective_area_m2"]),
				float(blunt_data["reference_area_m2"]),
				float(blunt_data["damping_coefficient"]),
				float(blunt_data["stiffness"]),
				float(blunt_data["padding_factor"]),
				float(blunt_data["chest_mass_kg"]),
				float(blunt_data["chest_thickness_m"])
			)
		)

		if not blunt_result.get("success", false):
			return _error(
				"Blunt trauma calculation failed: %s"
				% blunt_result.get("error", "Unknown error")
			)

		result["blunt_result"] = blunt_result

	# --------------------------------------------------
	# 3. Повреждения сосудов
	# --------------------------------------------------

	var vessel_results: Array[Dictionary] = []
	var vessel_hits: Array = impact.get("vessel_hits", [])

	for vessel_hit_variant in vessel_hits:
		if not vessel_hit_variant is Dictionary:
			return _error("Invalid vessel hit entry.")

		var vessel_hit: Dictionary = vessel_hit_variant

		if not vessel_hit.has("vessel_data"):
			return _error("Vessel data is missing.")

		if not vessel_hit.has("damage_data"):
			return _error("Vessel damage data is missing.")

		var vessel_result: Dictionary = (
			VesselDamageCalculator.calculate_vessel_damage(
				vessel_hit["vessel_data"],
				vessel_hit["damage_data"]
			)
		)

		if not vessel_result.get("success", false):
			return _error(
				"Vessel damage calculation failed: %s"
				% vessel_result.get("error", "Unknown error")
			)

		var registration_result: Dictionary = (
			PhysiologyManager.register_vessel_damage(
				state,
				vessel_result,
				float(vessel_hit.get("pressure_pa", 0.0)),
				float(vessel_hit.get("external_pressure_pa", 0.0)),
				float(vessel_hit.get("clot_factor", 0.0)),
				float(vessel_hit.get("tourniquet_occlusion", 0.0)),
				bool(vessel_hit.get("pressure_tracks_systolic", true))
			)
		)

		if not registration_result.get("success", false):
			return _error(
				"Vessel registration failed: %s"
				% registration_result.get("error", "Unknown error")
			)

		var vessel_entry: Dictionary = {
			"geometry": vessel_result,
			"registration": registration_result
		}

		vessel_results.append(vessel_entry)
		vessel_damage_registered.emit(vessel_entry)

	result["vessel_results"] = vessel_results


	# --------------------------------------------------
	# 4. Повреждения органов
	# --------------------------------------------------

	var organ_results: Array[Dictionary] = []
	var organ_hits: Array = impact.get("organ_hits", [])

	if not organ_hits.is_empty():
		if state.organs == null:
			return _error("CharacterOrgans is missing.")

		for organ_hit_variant in organ_hits:
			if not organ_hit_variant is Dictionary:
				return _error("Invalid organ hit entry.")

			var organ_hit: Dictionary = organ_hit_variant

			# OrganHitbox.get_hit_data() возвращает organ_slot.
			# slot_name оставлен для совместимости со старыми вызовами.
			var slot_name: String = str(
				organ_hit.get(
					"organ_slot",
					organ_hit.get("slot_name", "")
				)
			)

			# Случайный выбор органа разрешён только
			# при явном запросе старой зональной системы.
			if slot_name.is_empty():
				if bool(organ_hit.get("use_zone_roll", false)):
					var roll_zone: String = str(
						organ_hit.get(
							"body_zone",
							impact.get("body_zone", "")
						)
					)
					slot_name = state.organs.roll_organ_hit(roll_zone)
				else:
					return _error(
						"Organ hit has no organ_slot."
					)

			if slot_name.is_empty():
				continue

			if not state.organs.has_organ(slot_name):
				return _error(
					"Organ slot is not installed: %s" % slot_name
				)

			var organ_data: OrganData = (
				state.organs.get_organ_data(slot_name)
			)

			if organ_data == null:
				return _error(
					"Organ data is missing for slot: %s" % slot_name
				)

			var body_zone: String = str(
				organ_hit.get(
					"body_zone",
					organ_data.body_zone
				)
			)

			if body_zone != organ_data.body_zone:
				return _error(
					"Organ body_zone mismatch for %s: hitbox='%s', data='%s'"
					% [
						slot_name,
						body_zone,
						organ_data.body_zone
					]
				)

			# damage — исходный урон до множителя хитбокса.
			var base_damage: float = maxf(
				0.0,
				float(organ_hit.get("damage", 0.0))
			)

			var hit_multiplier: float = maxf(
				0.0,
				float(organ_hit.get("hit_multiplier", 1.0))
			)

			var organ_damage: int = roundi(
				base_damage * hit_multiplier
			)

			if organ_damage <= 0:
				continue

			var hp_before: int = (
				state.organs.get_organ_hp(slot_name)
			)

			state.organs.damage_organ(
				slot_name,
				organ_damage
			)

			var hp_after: int = (
				state.organs.get_organ_hp(slot_name)
			)

			var organ_entry: Dictionary = {
				"organ_slot": slot_name,
				"organ_id": organ_data.organ_id,
				"body_zone": body_zone,
				"base_damage": base_damage,
				"hit_multiplier": hit_multiplier,
				"damage": organ_damage,
				"hp_before": hp_before,
				"hp_after": hp_after,
				"is_destroyed": hp_after <= 0
			}

			organ_results.append(organ_entry)

		result["organ_results"] = organ_results

		var lethal_result: String = state.organs.check_lethal()

		if not lethal_result.is_empty():
			result["organ_lethal_state"] = lethal_result


	# --------------------------------------------------
	# 5. Создание наружной раны через WoundManager
	# --------------------------------------------------

	if penetrated:
		var wound_creation_result: Dictionary = (
			wound_manager.create_wound_from_impact(
				state,
				impact
			)
		)

		if not wound_creation_result.get("success", false):
			return _error(
				"Wound creation failed: %s"
				% wound_creation_result.get(
					"error",
					"Unknown error"
				)
			)

		var wound: WoundData = wound_creation_result["wound"]

		result["created_wound"] = true
		result["wound"] = wound

		wound_created.emit(wound)

	# --------------------------------------------------
	# 6. Завершение обработки
	# --------------------------------------------------

	result["success"] = true

	impact_processed.emit(result)

	return result


static func _error(message: String) -> Dictionary:
	return {
		"success": false,
		"error": message
	}
