
extends RefCounted
class_name WoundBallisticsCalculator


const MIN_VALUE: float = 0.000001


## Рассчитывает взаимодействие пули с последовательностью тканевых сегментов.
##
## projectile_data:
## {
##     "mass_kg": float,
##     "diameter_m": float
## }
##
## segments: Array[Dictionary]
## Каждый сегмент:
## {
##     "length_m": float,
##     "mu": float,
##     "state_multiplier": float,
##     "expansion_factor": float,
##     "alpha": float,
##     "tissue_energy_density_j_m3": float,
##     "organ_slot": String,  # необязательно
##     "body_zone": String    # необязательно
## }
##
## initial_velocity_mps — скорость пули перед первым сегментом.
##
## mu:
##     Эмпирический коэффициент затухания скорости на единицу длины.
##     Единица измерения — 1/м.
##
## state_multiplier:
##     Поправка на состояние ткани.
##
## expansion_factor:
##     Коэффициент увеличения постоянного канала.
##
## alpha:
##     Коэффициент индекса кавитации.
##
## tissue_energy_density_j_m3:
##     Эффективная плотность энергии повреждения ткани, Дж/м³.
##
## Важно:
##     Это расчётная игровая модель, не медицинская диагностика.
##     Трассировку через анатомию выполняет внешний модуль.


static func calculate_wound(
	projectile_data: Dictionary,
	segments: Array,
	initial_velocity_mps: float
) -> Dictionary:

	if not projectile_data.has("mass_kg"):
		return _error("Projectile mass is missing.")

	if not projectile_data.has("diameter_m"):
		return _error("Projectile diameter is missing.")

	var mass_kg: float = float(projectile_data["mass_kg"])
	var diameter_m: float = float(projectile_data["diameter_m"])

	if not _valid_number(mass_kg) or mass_kg <= MIN_VALUE:
		return _error("Invalid projectile mass.")

	if not _valid_number(diameter_m) or diameter_m <= MIN_VALUE:
		return _error("Invalid projectile diameter.")

	if not _valid_number(initial_velocity_mps) or initial_velocity_mps <= 0.0:
		return _error("Invalid initial velocity.")

	if segments.is_empty():
		return _error("No anatomical segments supplied.")

	var current_velocity_mps: float = initial_velocity_mps
	var total_energy_deposited_j: float = 0.0
	var total_path_length_m: float = 0.0

	var segment_results: Array[Dictionary] = []

	for index in range(segments.size()):
		var segment: Dictionary = segments[index]

		var validation: Dictionary = _validate_segment(segment, index)

		if not validation["success"]:
			return validation

		var length_m: float = float(segment["length_m"])
		var mu: float = float(segment["mu"])
		var state_multiplier: float = float(segment["state_multiplier"])
		var expansion_factor: float = float(segment["expansion_factor"])
		var alpha: float = float(segment["alpha"])
		var tissue_energy_density: float = float(
			segment["tissue_energy_density_j_m3"]
		)

		var velocity_before_mps: float = current_velocity_mps

		# Затухание скорости внутри тканевого сегмента:
		#
		# V_out = V_in * exp(-mu * M_state * L)
		#
		# mu имеет размерность 1/м.
		var attenuation_exponent: float = (
			mu * state_multiplier * length_m
		)

		var velocity_after_mps: float = (
			velocity_before_mps
			* exp(-attenuation_exponent)
		)

		# Изменение кинетической энергии пули:
		#
		# DeltaE = 0.5 * m * (V_in² - V_out²)
		#
		# Масса пули в рамках этого расчёта постоянна.
		var energy_before_j: float = (
			0.5 * mass_kg * pow(velocity_before_mps, 2.0)
		)

		var energy_after_j: float = (
			0.5 * mass_kg * pow(velocity_after_mps, 2.0)
		)

		var energy_deposited_j: float = maxf(
			0.0,
			energy_before_j - energy_after_j
		)

		# Радиус постоянного канала:
		#
		# R_perm = d / 2 * K_expand
		var permanent_radius_m: float = (
			diameter_m * 0.5 * expansion_factor
		)

		# Индекс кавитации — игровой показатель,
		# а не непосредственный размер полости.
		var cavity_index: float = alpha * energy_deposited_j

		# Временная зона растяжения:
		#
		# R_stretch = sqrt(
		#     R_perm² + DeltaE / (PI * L * u_tissue)
		# )
		#
		# u_tissue — эффективная плотность энергии,
		# Дж/м³, а не модуль Юнга.
		var stretch_radius_m: float = permanent_radius_m

		if length_m > MIN_VALUE and tissue_energy_density > MIN_VALUE:
			var additional_radius_squared: float = (
				energy_deposited_j
				/ (
					PI
					* length_m
					* tissue_energy_density
				)
			)

			stretch_radius_m = sqrt(
				pow(permanent_radius_m, 2.0)
				+ additional_radius_squared
			)

		var segment_result: Dictionary = {
			"segment_index": index,

			"length_m": length_m,

			"velocity_before_mps": velocity_before_mps,
			"velocity_after_mps": velocity_after_mps,

			"energy_before_j": energy_before_j,
			"energy_after_j": energy_after_j,
			"energy_deposited_j": energy_deposited_j,

			"permanent_radius_m": permanent_radius_m,
			"stretch_radius_m": stretch_radius_m,

			"cavity_index": cavity_index,

			"attenuation_exponent": attenuation_exponent
		}

		# Сохраняем привязку сегмента к органу и телесной зоне.
		# Оба поля необязательны для обычных тканевых сегментов.
		if segment.has("organ_slot"):
			segment_result["organ_slot"] = str(
				segment["organ_slot"]
			)

		if segment.has("body_zone"):
			segment_result["body_zone"] = str(
				segment["body_zone"]
			)

		segment_results.append(segment_result)

		current_velocity_mps = velocity_after_mps
		total_energy_deposited_j += energy_deposited_j
		total_path_length_m += length_m

	return {
		"success": true,

		"initial_velocity_mps": initial_velocity_mps,
		"residual_velocity_mps": current_velocity_mps,

		"total_energy_deposited_j": total_energy_deposited_j,
		"total_path_length_m": total_path_length_m,

		"segment_count": segment_results.size(),
		"segments": segment_results
	}


static func _validate_segment(
	segment: Dictionary,
	index: int
) -> Dictionary:

	var required_fields: Array[String] = [
		"length_m",
		"mu",
		"state_multiplier",
		"expansion_factor",
		"alpha",
		"tissue_energy_density_j_m3"
	]

	for field in required_fields:
		if not segment.has(field):
			return _error(
				"Segment %d is missing field: %s" % [index, field]
			)

	for field in required_fields:
		var value: float = float(segment[field])

		if not _valid_number(value):
			return _error(
				"Segment %d has invalid value: %s" % [index, field]
			)

	if float(segment["length_m"]) <= 0.0:
		return _error("Segment %d has invalid length." % index)

	if float(segment["mu"]) < 0.0:
		return _error("Segment %d has negative attenuation." % index)

	if float(segment["state_multiplier"]) < 0.0:
		return _error("Segment %d has negative state multiplier." % index)

	if float(segment["expansion_factor"]) <= 0.0:
		return _error("Segment %d has invalid expansion factor." % index)

	if float(segment["alpha"]) < 0.0:
		return _error("Segment %d has negative alpha." % index)

	if float(segment["tissue_energy_density_j_m3"]) <= 0.0:
		return _error(
			"Segment %d has invalid tissue energy density." % index
		)

	return {"success": true}


static func _valid_number(value: float) -> bool:
	return is_finite(value)


static func _error(message: String) -> Dictionary:
	return {
		"success": false,
		"error": message
	}
