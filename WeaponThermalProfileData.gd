
extends Resource
class_name WeaponThermalProfileData

@export_group("Heat Generation")

# Базовое количество тепла за выстрел.
@export var heat_generation: float = 0.0

@export_group("Thermal Capacity")

# Тепловая ёмкость конструкции.
@export var heat_capacity: float = 0.0

# Температура, при которой начинается критическое тепловое воздействие.
@export var critical_temperature: float = 0.0

@export_group("Cooling")

# Скорость охлаждения.
@export var cooling_rate: float = 0.0

@export_group("Thermal Thresholds")

@export_range(0.0, 1.0) var warning_threshold: float = 0.7
@export_range(0.0, 1.0) var danger_threshold: float = 0.9
@export_range(0.0, 1.0) var critical_threshold: float = 1.0
