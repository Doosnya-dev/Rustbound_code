
extends RefCounted
class_name PenetrationSolver


const MIN_MASS_G: float = 0.000001
const MIN_DIAMETER_MM: float = 0.000001
const MIN_COS_ANGLE: float = 0.000001


## Расчёт пробития по эмпирической модели де Марра
## с оценкой остаточной скорости по Recht-Ipson.
##
## Единицы входных параметров:
## mass_g                  — масса пули в граммах.
## velocity_mps            — скорость встречи, м/с.
## diameter_mm             — диаметр пули, мм.
## armor_thickness_mm      — реальная толщина брони, мм.
## incidence_angle_deg     — угол встречи, градусы.
## k_eng                   — эмпирический коэффициент де Марра.
## pair_efficiency         — коэффициент пары материал × сердечник.
## local_integrity         — локальная целостность участка брони, 0..1.
## kv_res                  — коэффициент остаточной скорости.
##
## ВАЖНО:
## K_eng должен быть откалиброван именно под эту систему единиц
## и эту форму эмпирической формулы.
##
## Возвращает Dictionary с результатами расчёта.


static func resolve_penetration(
	mass_g: float,
	velocity_mps: float,
	diameter_mm: float,
	armor_thickness_mm: float,
	incidence_angle_deg: float,
	k_eng: float,
	pair_efficiency: float = 1.0,
	local_integrity: float = 1.0,
	kv_res: float = 0.95
) -> Dictionary:

	if not _valid_number(mass_g) or mass_g <= MIN_MASS_G:
		return _error("Invalid projectile mass.")

	if not _valid_number(velocity_mps) or velocity_mps <= 0.0:
		return _error("Invalid impact velocity.")

	if not _valid_number(diameter_mm) or diameter_mm <= MIN_DIAMETER_MM:
		return _error("Invalid projectile diameter.")

	if not _valid_number(armor_thickness_mm) or armor_thickness_mm < 0.0:
		return _error("Invalid armor thickness.")

	if not _valid_number(incidence_angle_deg):
		return _error("Invalid incidence angle.")

	if incidence_angle_deg < 0.0 or incidence_angle_deg > 90.0:
		return _error("Incidence angle must be between 0 and 90 degrees.")

	if not _valid_number(k_eng) or k_eng <= 0.0:
		return _error("Invalid de Marr coefficient.")

	if not _valid_number(pair_efficiency) or pair_efficiency < 0.0:
		return _error("Invalid material/core efficiency.")

	if not _valid_number(local_integrity):
		return _error("Invalid local armor integrity.")

	if not _valid_number(kv_res):
		return _error("Invalid residual velocity coefficient.")

	local_integrity = clampf(local_integrity, 0.0, 1.0)
	kv_res = clampf(kv_res, 0.0, 1.0)

	var angle_rad: float = deg_to_rad(incidence_angle_deg)
	var angle_cos: float = cos(angle_rad)

	# При практически касательном попадании
	# расчёт пробития по этой модели не выполняется.
	if angle_cos <= MIN_COS_ANGLE:
		return {
			"success": true,
			"penetrated": false,
			"reason": "Grazing impact.",
			"penetration_capacity_mm": 0.0,
			"effective_armor_mm": armor_thickness_mm,
			"residual_velocity_mps": 0.0,
			"ballistic_limit_velocity_mps": velocity_mps
		}

	# Локальная эффективная толщина брони.
	#
	# pair_efficiency учитывает взаимодействие материала
	# и сердечника пули.
	#
	# local_integrity учитывает локальное состояние участка.
	var effective_armor_mm: float = (
		armor_thickness_mm
		* pair_efficiency
		* local_integrity
	)

	# Формула де Марра:
	#
	# b_mm = sqrt(m_g) * V^1.4
	#        / (K_eng * d_mm^0.75)
	#        * cos(theta)^1.4
	#
	# Результат — расчётная пробивная способность в мм.
	var penetration_capacity_mm: float = (
		sqrt(mass_g)
		* pow(velocity_mps, 1.4)
		/ (
			k_eng
			* pow(diameter_mm, 0.75)
		)
		* pow(angle_cos, 1.4)
	)

	if not _valid_number(penetration_capacity_mm):
		return _error("Penetration capacity calculation failed.")

	# Нулевая эффективная толщина означает отсутствие
	# сопротивления в рамках этой модели.
	if effective_armor_mm <= 0.0:
		return {
			"success": true,
			"penetrated": true,
			"reason": "No effective armor resistance.",
			"penetration_capacity_mm": penetration_capacity_mm,
			"effective_armor_mm": effective_armor_mm,
			"ballistic_limit_velocity_mps": 0.0,
			"residual_velocity_mps": velocity_mps,
			"velocity_loss_mps": 0.0
		}

	# Обратная формула де Марра:
	#
	# V_bl = (
	#   b_eff * K_eng * d^0.75
	#   / (sqrt(m) * cos(theta)^1.4)
	# )^(1/1.4)
	#
	# Это оценка баллистического предела скорости.
	var ballistic_limit_velocity_mps: float = pow(
		(
			effective_armor_mm
			* k_eng
			* pow(diameter_mm, 0.75)
		)
		/
		(
			sqrt(mass_g)
			* pow(angle_cos, 1.4)
		),
		1.0 / 1.4
	)

	if not _valid_number(ballistic_limit_velocity_mps):
		return _error("Ballistic limit calculation failed.")

	# Если скорость встречи не превышает баллистический предел,
	# пробитие не происходит.
	var penetrated: bool = (
		velocity_mps > ballistic_limit_velocity_mps
	)

	var residual_velocity_mps: float = 0.0

	if penetrated:
		# Эмпирическая оценка остаточной скорости.
		#
		# kv_res — дополнительный коэффициент потери скорости.
		# Он требует отдельной калибровки, чтобы не учитывать
		# потери энергии дважды.
		var velocity_difference_squared: float = maxf(
			0.0,
			pow(velocity_mps, 2.0)
			- pow(ballistic_limit_velocity_mps, 2.0)
		)

		residual_velocity_mps = (
			kv_res * sqrt(velocity_difference_squared)
		)

	return {
		"success": true,
		"penetrated": penetrated,

		"penetration_capacity_mm": penetration_capacity_mm,
		"effective_armor_mm": effective_armor_mm,

		"ballistic_limit_velocity_mps": ballistic_limit_velocity_mps,
		"residual_velocity_mps": residual_velocity_mps,
		"velocity_loss_mps": velocity_mps - residual_velocity_mps,

		"impact_velocity_mps": velocity_mps,
		"incidence_angle_deg": incidence_angle_deg,

		"pair_efficiency": pair_efficiency,
		"local_integrity": local_integrity,
		"kv_res": kv_res
	}


static func _valid_number(value: float) -> bool:
	return is_finite(value)


static func _error(message: String) -> Dictionary:
	return {
		"success": false,
		"error": message
	}
