
extends Resource
class_name WeaponFireModeData

enum FireModeType {
	SAFE,
	SINGLE,
	BURST,
	AUTOMATIC
}

@export_group("Fire Mode")

@export var mode_id: String = ""
@export var display_name: String = ""
@export var mode_type: FireModeType = FireModeType.SINGLE

@export_group("Burst Configuration")

# Количество выстрелов за одну очередь.
# Для SINGLE и AUTOMATIC не используется.
@export_range(1, 100) var burst_rounds: int = 3

@export_group("Mechanical Configuration")

# Дополнительный множитель темпа конкретного режима.
@export_range(0.01, 10.0) var fire_rate_multiplier: float = 1.0

# Интервал между выстрелами в очереди.
# 0 означает использование механического темпа оружия.
@export_range(0.0, 10.0) var shot_interval_override: float = 0.0
