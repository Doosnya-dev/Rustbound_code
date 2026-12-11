
extends RefCounted
class_name EnvironmentAtmosphere

const R_DRY_AIR: float = 287.058
const R_WATER_VAPOR: float = 461.495
const GAMMA_AIR: float = 1.4

const MIN_TEMPERATURE_K: float = 173.15
const MAX_VAPOR_PRESSURE_RATIO: float = 0.99


## Рассчитывает физические характеристики воздуха.
##
## temperature_celsius — температура воздуха, °C
## relative_humidity — относительная влажность, 0.0–1.0
## weather_pressure_pa — атмосферное давление, Па
##
## Возвращает Dictionary с результатами или ошибкой.
static func calculate(
	temperature_celsius: float,
	relative_humidity: float,
	weather_pressure_pa: float
) -> Dictionary:

	# Проверка входных данных.
	if not is_finite(temperature_celsius):
		return _error("Invalid temperature")

	if not is_finite(relative_humidity):
		return _error("Invalid relative humidity")

	if not is_finite(weather_pressure_pa):
		return _error("Invalid atmospheric pressure")

	if relative_humidity < 0.0 or relative_humidity > 1.0:
		return _error("Relative humidity must be between 0 and 1")

	if weather_pressure_pa <= 0.0:
		return _error("Atmospheric pressure must be greater than zero")

	# Температура в Кельвинах.
	var temperature_k: float = max(
		MIN_TEMPERATURE_K,
		temperature_celsius + 273.15
	)

	# Давление насыщенного водяного пара.
	var saturation_pressure_pa: float

	if temperature_celsius >= 0.0:
		saturation_pressure_pa = 610.78 * exp(
			17.27 * temperature_celsius /
			(temperature_celsius + 237.3)
		)
	else:
		saturation_pressure_pa = 610.78 * exp(
			21.875 * temperature_celsius /
			(temperature_celsius + 265.5)
		)

	# Парциальное давление водяного пара.
	var vapor_pressure_pa: float = min(
		relative_humidity * saturation_pressure_pa,
		weather_pressure_pa * MAX_VAPOR_PRESSURE_RATIO
	)

	vapor_pressure_pa = max(0.0, vapor_pressure_pa)

	# Давление сухого воздуха.
	var dry_air_pressure_pa: float = (
		weather_pressure_pa - vapor_pressure_pa
	)

	# Плотность влажного воздуха.
	var air_density: float = (
		dry_air_pressure_pa / (R_DRY_AIR * temperature_k)
		+
		vapor_pressure_pa / (R_WATER_VAPOR * temperature_k)
	)

	# Скорость звука.
	# Используется согласованное игровое приближение
	# из текущей баллистической модели.
	var speed_of_sound: float = sqrt(
		GAMMA_AIR
		* R_DRY_AIR
		* (1.0 + 0.378 * vapor_pressure_pa / weather_pressure_pa)
		* temperature_k
	)

	return {
		"valid": true,

		"temperature_k": temperature_k,

		"weather_pressure_pa": weather_pressure_pa,
		"saturation_pressure_pa": saturation_pressure_pa,
		"vapor_pressure_pa": vapor_pressure_pa,
		"dry_air_pressure_pa": dry_air_pressure_pa,

		"relative_humidity": relative_humidity,

		"air_density": air_density,
		"speed_of_sound": speed_of_sound
	}


static func _error(message: String) -> Dictionary:
	return {
		"valid": false,
		"error": message
	}
