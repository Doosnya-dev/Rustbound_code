
extends Resource
class_name WeaponFailureData

@export_group("Reliability")

# Базовая надёжность конструкции.
@export_range(0.0, 1.0) var reliability: float = 1.0

# Базовые вероятности неисправностей.
@export_range(0.0, 1.0) var misfire_chance: float = 0.0
@export_range(0.0, 1.0) var feed_malfunction_chance: float = 0.0
@export_range(0.0, 1.0) var ejection_malfunction_chance: float = 0.0

@export_group("Wear Influence")

# Влияние износа на вероятность неисправностей.
@export var wear_failure_multiplier: float = 1.0

@export_group("Heat Influence")

# Влияние температуры на вероятность неисправностей.
@export var heat_failure_multiplier: float = 1.0
