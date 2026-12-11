
extends RefCounted
class_name BluntTraumaCalculator


const MIN_MASS: float = 0.000001
const MIN_AREA: float = 0.000001
const MIN_CHEST_THICKNESS: float = 0.000001
const MIN_STIFFNESS: float = 0.000001


## Расчёт импульса и запреградного воздействия.
##
## Все единицы SI:
## mass_kg                 — масса пули, кг.
## velocity_before         — скорость до контакта, м/с.
## velocity_after          — скорость после контакта, м/с.
## surface_normal          — нормаль поверхности.
## effective_coupled_mass  — эффективная масса, участвующая в передаче импульса, кг.
## effective_area_m2       — эффективная площадь воздействия, м².
## reference_area_m2       — опорная площадь, м².
## damping_coefficient     — коэффициент демпфирования.
## stiffness               — относительная жёсткость системы.
## padding_factor          — эффективность амортизации, 0..1.
## chest_mass_kg           — эффективная масса грудной клетки, кг.
## chest_thickness_m       — эффективная толщина грудной клетки, м.
##
## Возвращает физические величины и игровой индекс травмы.


static func calculate(
	mass_kg: float,
	velocity_before: Vector3,
	velocity_after: Vector3,
	surface_normal: Vector3,
	effective_coupled_mass: float,
	effective_area_m2: float,
	reference_area_m2: float,
	damping_coefficient: float,
	stiffness: float,
	padding_factor: float,
	chest_mass_kg: float,
	chest_thickness_m: float
) -> Dictionary:

	if not _valid(mass_kg) or mass_kg <= MIN_MASS:
		return _error("Invalid projectile mass.")

	if not _valid_vector(velocity_before):
		return _error("Invalid incoming velocity.")

	if not _valid_vector(velocity_after):
		return _error("Invalid outgoing velocity.")

	if not _valid_vector(surface_normal):
		return _error("Invalid surface normal.")

	if surface_normal.length_squared() < 0.000001:
		return _error("Surface normal is too small.")

	if not _valid(effective_coupled_mass) or effective_coupled_mass <= MIN_MASS:
		return _error("Invalid effective coupled mass.")

	if not _valid(effective_area_m2) or effective_area_m2 <= MIN_AREA:
		return _error("Invalid effective area.")

	if not _valid(reference_area_m2) or reference_area_m2 <= MIN_AREA:
		return _error("Invalid reference area.")

	if not _valid(damping_coefficient) or damping_coefficient <= 0.0:
		return _error("Invalid damping coefficient.")

	if not _valid(stiffness) or stiffness <= MIN_STIFFNESS:
		return _error("Invalid stiffness.")

	if not _valid(padding_factor):
		return _error("Invalid padding factor.")

	if not _valid(chest_mass_kg) or chest_mass_kg <= MIN_MASS:
		return _error("Invalid chest mass.")

	if not _valid(chest_thickness_m) or chest_thickness_m <= MIN_CHEST_THICKNESS:
		return _error("Invalid chest thickness.")

	padding_factor = clampf(padding_factor, 0.0, 1.0)

	var normal: Vector3 = surface_normal.normalized()

	# Импульс пули до и после столкновения.
	var momentum_before: Vector3 = mass_kg * velocity_before
	var momentum_after: Vector3 = mass_kg * velocity_after

	var delta_momentum: Vector3 = (
		momentum_before - momentum_after
	)

	# Нормальная составляющая переданного импульса.
	var normal_impulse: float = absf(
		delta_momentum.dot(normal)
	)

	var total_impulse: float = delta_momentum.length()

	# Оценка деформационного воздействия.
	#
	# Результат имеет размерность метры.
	var blunt_deformation_m: float = (
		normal_impulse
		/
		(
			effective_coupled_mass
			* damping_coefficient
			* stiffness
		)
		* sqrt(reference_area_m2 / effective_area_m2)
		* (1.0 - padding_factor)
	)

	# Оценка скорости передачи воздействия на грудную клетку.
	var transmitted_velocity_mps: float = (
		normal_impulse
		/
		(
			(effective_coupled_mass + chest_mass_kg)
			* sqrt(stiffness)
		)
	)

	# Игровой индекс травматического воздействия.
	# Размерность — м/с, это не медицинская шкала.
	var trauma_velocity_index: float = (
		transmitted_velocity_mps
		* blunt_deformation_m
		/ chest_thickness_m
	)

	if not _valid(blunt_deformation_m):
		return _error("Blunt deformation calculation failed.")

	if not _valid(transmitted_velocity_mps):
		return _error("Transmitted velocity calculation failed.")

	if not _valid(trauma_velocity_index):
		return _error("Trauma index calculation failed.")

	return {
		"success": true,

		"momentum_before": momentum_before,
		"momentum_after": momentum_after,
		"delta_momentum": delta_momentum,

		"total_impulse_ns": total_impulse,
		"normal_impulse_ns": normal_impulse,

		"blunt_deformation_m": blunt_deformation_m,
		"transmitted_velocity_mps": transmitted_velocity_mps,
		"trauma_velocity_index": trauma_velocity_index
	}


static func _valid(value: float) -> bool:
	return is_finite(value)


static func _valid_vector(value: Vector3) -> bool:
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
