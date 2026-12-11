
extends Node

# =============================================================================
# ИГРОВОЕ ВРЕМЯ
# =============================================================================

var hour: int = 8
var day: int = 1
var month: int = 1
var year: int = 2197

# 9 игровых часов = 2 реальных часа.
# 1 игровой час = 800 реальных секунд (13 минут 20 секунд).
@export var real_seconds_per_game_hour: float = 800.0

# =============================================================================
# ТАЙМЕР И АККУМУЛЯТОР
# =============================================================================

const REALTIME_TICK_SECONDS: float = 1.0
const DAYS_PER_MONTH: int = 30
const MONTHS_PER_YEAR: int = 12

var _timer: Timer
var _accumulator: float = 0.0

# =============================================================================
# СИГНАЛЫ
# =============================================================================

# Вызывается каждую реальную секунду.
# Передаёт количество прошедших игровых часов (дробное значение).
signal game_time_tick(delta_game_hours: float)

# Вызывается при наступлении нового игрового часа.
signal hour_passed(hour: int, day: int)

# Вызывается при наступлении нового игрового дня.
signal day_passed(day: int)

# =============================================================================
# ИНИЦИАЛИЗАЦИЯ
# =============================================================================

func _ready() -> void:
	_timer = Timer.new()
	_timer.wait_time = REALTIME_TICK_SECONDS
	_timer.timeout.connect(_on_second_tick)
	add_child(_timer)
	_timer.start()

	_update_weather_time()


# =============================================================================
# РЕАЛЬНОЕ ВРЕМЯ -> ИГРОВОЕ ВРЕМЯ
# =============================================================================

func _on_second_tick() -> void:
	if real_seconds_per_game_hour <= 0.0:
		return

	var delta_game_hours: float = (
		REALTIME_TICK_SECONDS / real_seconds_per_game_hour
	)

	# Передаём дробное игровое время всем подписанным системам.
	game_time_tick.emit(delta_game_hours)

	# Отслеживаем пересечение границы игрового часа.
	_accumulator += delta_game_hours

	while _accumulator >= 1.0:
		_accumulator -= 1.0
		_advance_hour()


# =============================================================================
# ПРОДВИЖЕНИЕ ИГРОВОГО ЧАСА
# =============================================================================

func _advance_hour() -> void:
	hour += 1

	if hour >= 24:
		hour = 0
		_advance_day()

	_update_weather_time()

	# Почасовое забывание отношений.
	var relation_manager = get_node_or_null("/root/RelationManager")

	if relation_manager and relation_manager.has_method("apply_decay"):
		relation_manager.apply_decay()

	hour_passed.emit(hour, day)


# =============================================================================
# КАЛЕНДАРЬ
# =============================================================================

func _advance_day() -> void:
	day += 1

	if day > DAYS_PER_MONTH:
		day = 1
		month += 1

		if month > MONTHS_PER_YEAR:
			month = 1
			year += 1

	day_passed.emit(day)


# =============================================================================
# ПОГОДА
# =============================================================================

func _update_weather_time() -> void:
	var weather_manager = get_node_or_null("/root/WeatherManager")

	if weather_manager and weather_manager.has_method("update_time_of_day"):
		weather_manager.update_time_of_day(hour)


# =============================================================================
# РУЧНОЕ ПРОДВИЖЕНИЕ ВРЕМЕНИ
# Для ожидания, сна и игровых событий.
# =============================================================================

func advance_time(hours: int, activity_level: String = "idle") -> void:
	if hours <= 0:
		return

	for i in range(hours):
		# Ручное продвижение тоже сообщает системам
		# о полном прошедшем игровом часе.
		game_time_tick.emit(1.0)
		_advance_hour()


# =============================================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# =============================================================================

func get_time_string() -> String:
	return "%02d:00" % hour


func get_date_string() -> String:
	return "%02d.%02d.%04d" % [day, month, year]


func get_total_game_hours() -> int:
	return (
		year * MONTHS_PER_YEAR * DAYS_PER_MONTH * 24
		+ (month - 1) * DAYS_PER_MONTH * 24
		+ (day - 1) * 24
		+ hour
	)


func get_delta_game_hours() -> float:
	if real_seconds_per_game_hour <= 0.0:
		return 0.0

	return REALTIME_TICK_SECONDS / real_seconds_per_game_hour
