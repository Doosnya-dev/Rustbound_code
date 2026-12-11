class_name TierData
extends Resource

@export var tier: int = 3
@export var display_name: String = "T3"

# Множители для оружия
@export var damage_mult: float = 1.0
@export var accuracy_mult: float = 1.0
@export var crit_chance_mult: float = 1.0
@export var durability_mult: float = 1.0
@export var weight_mult: float = 1.0

# Множители для брони
@export var dt_mult: float = 1.0
@export var dr_mult: float = 1.0
# Можно добавить другие
