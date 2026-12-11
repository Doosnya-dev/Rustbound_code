
extends RefCounted
class_name ArmorImpactSolver


const MIN_VECTOR_LENGTH_SQUARED: float = 0.000001


## Рассчитывает геометрию столкновения и возможность рикошета.
##
## incoming_velocity:
##     Скорость пули относительно поверхности брони.
##
## surface_normal:
##     Нормаль поверхности, направленная навстречу пуле.
##     При корректном столкновении incoming_velocity.dot(normal) < 0.
##
## material_data:
##     {
##         "ricochet_critical_angle_deg": float,
##         "ricochet_tangent_retention": float, # 0.65–0.90
##         "ricochet_normal_retention": float   # 0.05–0.25
##     }
##
## pair_data:
##     {
##         "angle_modifier_deg": float
##     }
##
## Положительный angle_modifier_deg уменьшает склонность к рикошету.
## Отрицательный — увеличивает.
##
## Возвращает Dictionary с результатами расчёта.
static func resolve_impact(
	incoming_velocity: Vector3,
	surface_normal: Vector3,
	material_data: Dictionary,
	pair_data: Dictionary = {}
) -> Dictionary:

	if not _is_finite_vector(incoming_velocity):
		return _error("Incoming velocity contains invalid values.")

	if not _is_finite_vector(surface_normal):
		return _error("Surface normal contains invalid values.")

	if incoming_velocity.length_squared() <= MIN_VECTOR_LENGTH_SQUARED:
		return _error("Incoming velocity is too small.")

	if surface_normal.length_squared() <= MIN_VECTOR_LENGTH_SQUARED:
		return _error("Surface normal is too small.")

	if not material_data.has("ricochet_critical_angle_deg"):
		return _error("Material has no ricochet critical angle.")

	var velocity_speed: float = incoming_velocity.length()
	var normal: Vector3 = surface_normal.normalized()
	var direction: Vector3 = incoming_velocity / velocity_speed

	# Нормаль должна быть направлена навстречу пуле.
	var direction_dot: float = direction.dot(normal)

	if direction_dot >= 0.0:
		return _error(
			"Surface normal is not facing the incoming projectile."
		)

	# Угол встречи:
	# 0° — перпендикулярное попадание.
	# 90° — скользящее попадание.
	var incidence_angle_rad: float = acos(
		clampf(absf(direction_dot), 0.0, 1.0)
	)

	var incidence_angle_deg: float = rad_to_deg(
		incidence_angle_rad
	)

	var critical_angle_deg: float = float(
		material_data["ricochet_critical_angle_deg"]
	)

	var pair_modifier_deg: float = float(
		pair_data.get("angle_modifier_deg", 0.0)
	)

	if not is_finite(critical_angle_deg):
		return _error("Invalid critical angle.")

	if not is_finite(pair_modifier_deg):
		return _error("Invalid pair angle modifier.")

	# Положительный модификатор повышает порог рикошета,
	# поэтому рикошет становится менее вероятным.
	var effective_critical_angle_deg: float = clampf(
		critical_angle_deg + pair_modifier_deg,
		0.0,
		90.0
	)

	var should_ricochet: bool = (
		incidence_angle_deg >= effective_critical_angle_deg
	)

	# Разложение входящей скорости на нормальную и касательную.
	var normal_velocity: Vector3 = (
		incoming_velocity.dot(normal) * normal
	)

	var tangent_velocity: Vector3 = (
		incoming_velocity - normal_velocity
	)

	var result_velocity: Vector3 = incoming_velocity

	var tangent_retention: float = float(
		material_data.get("ricochet_tangent_retention", 0.78)
	)

	var normal_retention: float = float(
		material_data.get("ricochet_normal_retention", 0.15)
	)

	if not is_finite(tangent_retention):
		return _error("Invalid tangent retention.")

	if not is_finite(normal_retention):
		return _error("Invalid normal retention.")

	tangent_retention = clampf(
		tangent_retention,
		0.0,
		1.0
	)

	normal_retention = clampf(
		normal_retention,
		0.0,
		1.0
	)

	if should_ricochet:
		# Нормальная составляющая меняет направление.
		# Касательная сохраняет направление, но теряет скорость.
		result_velocity = (
			tangent_retention * tangent_velocity
			- normal_retention * normal_velocity
		)

	# Защита от численно некорректного результата.
	if not _is_finite_vector(result_velocity):
		return _error("Calculated ricochet velocity is invalid.")

	var speed_after: float = result_velocity.length()

	return {
		"success": true,
		"should_ricochet": should_ricochet,

		"incidence_angle_deg": incidence_angle_deg,
		"critical_angle_deg": critical_angle_deg,
		"pair_modifier_deg": pair_modifier_deg,
		"effective_critical_angle_deg": effective_critical_angle_deg,

		"incoming_velocity": incoming_velocity,
		"normal_velocity": normal_velocity,
		"tangent_velocity": tangent_velocity,

		"velocity_after": result_velocity,
		"speed_before": velocity_speed,
		"speed_after": speed_after,

		"speed_loss": velocity_speed - speed_after,
		"normal": normal
	}


static func _is_finite_vector(value: Vector3) -> bool:
	return (
		is_finite(value.x)
		and is_finite(value.y)
		and is_finite(value.z)
	)


static func _error(message: String) -> Dictionary:
	return {
		"success": false,
		"error": message
	}
