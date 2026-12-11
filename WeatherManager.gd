extends Node

# =============================================================================
# === ТЕКУЩАЯ ПОГОДА ===
# =============================================================================
var current_weather_type: String = "clear"   # "clear", "rain", "fog", "sandstorm", "radstorm"
var current_weather_rank: int = 0            # 0 = нет, 1-3 = сила

# =============================================================================
# === ВРЕМЯ СУТОК (вызывается из TimeManager) ===
# =============================================================================
func update_time_of_day(hour: int) -> void:
	var time_of_day: String = "day"
	if hour >= 6 and hour < 18:
		time_of_day = "day"
	elif hour >= 18 and hour < 21:
		time_of_day = "evening"
	else:
		time_of_day = "night"
	
	_notify_player_data(time_of_day)

# =============================================================================
# === УСТАНОВКА ПОГОДЫ (вызывается при смене региона или случайно) ===
# =============================================================================
func set_weather(weather_type: String, rank: int = 0) -> void:
	current_weather_type = weather_type
	current_weather_rank = rank
	_notify_player_data()

# =============================================================================
# === СЛУЧАЙНАЯ ПОГОДА (для тестов или регионов) ===
# =============================================================================
func randomize_weather(region: String = "wasteland") -> void:
	# Заглушка: позже добавим вероятности для каждого региона
	current_weather_type = "clear"
	current_weather_rank = 0
	_notify_player_data()

# =============================================================================
# === УВЕДОМЛЕНИЕ PlayerData ===
# =============================================================================
func _notify_player_data(time_of_day: String = "") -> void:
	var state = PlayerManager.get_my_state()
	if not state or not state.has_method("update_environment"):
		return
	
	if time_of_day == "":
		var tm = get_node_or_null("/root/TimeManager")
		if tm:
			var hour = tm.hour
			if hour >= 6 and hour < 18:
				time_of_day = "day"
			elif hour >= 18 and hour < 21:
				time_of_day = "evening"
			else:
				time_of_day = "night"
		else:
			time_of_day = "day"
	
	state.update_environment(time_of_day, current_weather_type, current_weather_rank)
