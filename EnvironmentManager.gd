extends Node

# =============================================================================
# === ЕДИНЫЙ МЕНЕДЖЕР ОКРУЖЕНИЯ (ПРОКСИ) ===
# =============================================================================
# Предоставляет удобный доступ к TimeManager и WeatherManager

# =============================================================================
# === ВРЕМЯ ===
# =============================================================================

# Продвинуть время на указанное количество часов
func advance_time(hours: int, activity_level: String = "idle") -> void:
	var tm = get_node_or_null("/root/TimeManager")
	if tm and tm.has_method("advance_time"):
		tm.advance_time(hours, activity_level)

# Получить текущий час (0-23)
func get_hour() -> int:
	var tm = get_node_or_null("/root/TimeManager")
	if tm:
		return tm.hour
	return 8

# Получить текущий день
func get_day() -> int:
	var tm = get_node_or_null("/root/TimeManager")
	if tm:
		return tm.day
	return 1

# =============================================================================
# === ПОГОДА ===
# =============================================================================

# Установить погоду
func set_weather(weather_type: String, rank: int = 0) -> void:
	var wm = get_node_or_null("/root/WeatherManager")
	if wm and wm.has_method("set_weather"):
		wm.set_weather(weather_type, rank)

# Получить текущий тип погоды
func get_weather_type() -> String:
	var wm = get_node_or_null("/root/WeatherManager")
	if wm:
		return wm.current_weather_type
	return "clear"

# Получить ранг погоды
func get_weather_rank() -> int:
	var wm = get_node_or_null("/root/WeatherManager")
	if wm:
		return wm.current_weather_rank
	return 0

# Случайная погода для региона
func randomize_weather(region: String = "wasteland") -> void:
	var wm = get_node_or_null("/root/WeatherManager")
	if wm and wm.has_method("randomize_weather"):
		wm.randomize_weather(region)

# =============================================================================
# === ВРЕМЯ СУТОК (определяется по часу) ===
# =============================================================================

func get_time_of_day() -> String:
	var hour = get_hour()
	if hour >= 6 and hour < 18:
		return "day"
	elif hour >= 18 and hour < 21:
		return "evening"
	return "night"

# =============================================================================
# === ИНФОРМАЦИЯ ДЛЯ UI ===
# =============================================================================

func get_environment_description() -> String:
	var time_str = get_time_of_day()
	var weather_str = get_weather_type()
	var rank = get_weather_rank()
	var desc = ""
	match weather_str:
		"clear": desc = "Ясно"
		"rain": desc = "Дождь" + (" (сильный)" if rank == 2 else "")
		"fog": desc = "Туман"
		"sandstorm": desc = "Песчаная буря"
		"radstorm": desc = "Радиоактивная буря"
	if weather_str != "clear" and rank > 0:
		desc += " (ранг %d)" % rank
	return "%s, %s" % [desc, time_str]
