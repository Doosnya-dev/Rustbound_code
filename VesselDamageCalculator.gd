
extends RefCounted
class_name VesselDamageCalculator


const PI_VALUE: float = PI
const MIN_RADIUS_M: float = 0.000001
const MAX_DEFECTS: int = 32


enum DamageType {
	PUNCTURE,
	PARTIAL_RUPTURE,
	TRANSECTION
}


## Рассчитывает геометрические повреждения сосуда.
##
## vessel_data:
## {
##     "id": String,
##     "radius_m": float,
##     "type": String
## }
##
## damage_data:
## {
##     "damage_type": int,
##     "defects": [
##         {
##             "semi_major_axis_m": float,
##             "semi_minor_axis_m": float
##         }
##     ]
## }
##
## Для TRANSECTION площадь двух открытых концов
## рассчитывается автоматически по радиусу сосуда.
##
## Для PUNCTURE и PARTIAL_RUPTURE геометрия дефектов
## передаётся из WoundBallisticsCalculator.
##
## Результат передаётся в PhysiologyManager.
## Этот класс НЕ рассчитывает кровопотерю.


static func calculate_vessel_damage(
	vessel_data: Dictionary,
	damage_data: Dictionary
) -> Dictionary:

	if not vessel_data.has("radius_m"):
		return _error("Vessel radius is missing.")

	var vessel_radius: float = float(vessel_data["radius_m"])

	if not _valid_number(vessel_radius) or vessel_radius <= MIN_RADIUS_M:
		return _error("Invalid vessel radius.")

	var damage_type: int = int(
		damage_data.get("damage_type", DamageType.PUNCTURE)
	)

	if damage_type < DamageType.PUNCTURE \
	or damage_type > DamageType.TRANSECTION:
		return _error("Unknown vessel damage type.")

	var vessel_cross_section_area: float = (
		PI_VALUE * vessel_radius * vessel_radius
	)

	var defects: Array[Dictionary] = []

	if damage_type == DamageType.TRANSECTION:
		# Полное пересечение сосуда:
		# два открытых конца с площадью поперечного сечения.
		var end_area: float = vessel_cross_section_area

		defects.append({
			"defect_index": 0,
			"area_m2": end_area,
			"area_mm2": end_area * 1000000.0,
			"defect_type": "transection_end"
		})

		defects.append({
			"defect_index": 1,
			"area_m2": end_area,
			"area_mm2": end_area * 1000000.0,
			"defect_type": "transection_end"
		})

	else:
		if not damage_data.has("defects"):
			return _error("Defect geometry is missing.")

		var source_defects: Variant = damage_data["defects"]

		if not source_defects is Array:
			return _error("Defects must be an Array.")

		if source_defects.is_empty():
			return _error("No vessel defects supplied.")

		if source_defects.size() > MAX_DEFECTS:
			return _error("Too many defects for one vessel impact.")

		for index in range(source_defects.size()):
			var defect: Variant = source_defects[index]

			if not defect is Dictionary:
				return _error("Invalid defect entry.")

			if not defect.has("semi_major_axis_m"):
				return _error("Defect major axis is missing.")

			if not defect.has("semi_minor_axis_m"):
				return _error("Defect minor axis is missing.")

			var major_axis: float = float(
				defect["semi_major_axis_m"]
			)

			var minor_axis: float = float(
				defect["semi_minor_axis_m"]
			)

			if not _valid_number(major_axis) \
			or not _valid_number(minor_axis):
				return _error("Defect dimensions are invalid.")

			if major_axis <= MIN_RADIUS_M \
			or minor_axis <= MIN_RADIUS_M:
				return _error("Defect dimensions must be positive.")

			# Площадь эллиптического отверстия.
			var defect_area: float = (
				PI_VALUE * major_axis * minor_axis
			)

			# Один дефект не может превышать полную площадь
			# поперечного сечения сосуда в этой модели.
			defect_area = minf(
				defect_area,
				vessel_cross_section_area
			)

			defects.append({
				"defect_index": index,
				"area_m2": defect_area,
				"area_mm2": defect_area * 1000000.0,
				"defect_type": "wound"
			})

	var total_open_area_m2: float = 0.0

	for defect in defects:
		total_open_area_m2 += float(defect["area_m2"])

	# Суммарная площадь открытых дефектов.
	# Не ограничиваем её площадью поперечного сечения:
	# у сосуда может быть несколько независимых отверстий.
	var damage_fraction: float = (
		total_open_area_m2 / vessel_cross_section_area
	)

	return {
		"success": true,

		"vessel_id": str(vessel_data.get("id", "")),
		"vessel_type": str(vessel_data.get("type", "unknown")),

		"damage_type": damage_type,

		"vessel_radius_m": vessel_radius,
		"vessel_cross_section_area_m2": vessel_cross_section_area,

		"defect_count": defects.size(),
		"defects": defects,

		"total_open_area_m2": total_open_area_m2,
		"total_open_area_mm2": total_open_area_m2 * 1000000.0,

		"damage_fraction": damage_fraction,

		"fully_transected": (
			damage_type == DamageType.TRANSECTION
		)
	}


## Удобный метод для создания геометрии одного отверстия.
## Вызывается при формировании результата раневой баллистики.

static func create_elliptical_defect(
	semi_major_axis_m: float,
	semi_minor_axis_m: float
) -> Dictionary:

	if not _valid_number(semi_major_axis_m) \
	or not _valid_number(semi_minor_axis_m):
		return _error("Invalid defect dimensions.")

	if semi_major_axis_m <= MIN_RADIUS_M \
	or semi_minor_axis_m <= MIN_RADIUS_M:
		return _error("Defect dimensions must be positive.")

	return {
		"success": true,
		"semi_major_axis_m": semi_major_axis_m,
		"semi_minor_axis_m": semi_minor_axis_m
	}


static func _valid_number(value: float) -> bool:
	return is_finite(value)


static func _error(message: String) -> Dictionary:
	return {
		"success": false,
		"error": message
	}
