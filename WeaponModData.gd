
extends ItemData
class_name WeaponModData


# =============================================================================
# ИДЕНТИФИКАЦИЯ И СОВМЕСТИМОСТЬ
# =============================================================================

@export_group("Component Identity")

@export var slot: String = ""
@export var compatible_slots: Array[String] = []
@export var compatible_weapons: Array[String] = []


# =============================================================================
# ФИЗИЧЕСКИЕ ХАРАКТЕРИСТИКИ
# =============================================================================

@export_group("Physical Properties")

# Вес берётся из ItemData.weight.
# Смещение центра тяжести компонента относительно точки установки.
@export var balance_modifier: float = 0.0


# =============================================================================
# ЭРГОНОМИКА
# =============================================================================

@export_group("Ergonomics")

@export var ergonomics_modifier: float = 0.0
@export var aim_sway_modifier: float = 0.0
@export var aim_inertia_modifier: float = 0.0

# Множители: 1.0 = без изменения.
@export var ads_speed_modifier: float = 1.0
@export var aim_walk_speed_modifier: float = 1.0
@export var reload_speed_modifier: float = 1.0
@export var fix_speed_modifier: float = 1.0


# =============================================================================
# ОТДАЧА
# =============================================================================

@export_group("Recoil")

@export var vertical_recoil_modifier: float = 1.0
@export var horizontal_recoil_modifier: float = 1.0
@export var camera_recoil_modifier: float = 1.0
@export var recoil_angle_modifier: float = 0.0
@export var flatness_modifier: float = 0.0
@export var convergence_modifier: float = 0.0
@export var recoil_damping_modifier: float = 0.0
@export var hand_recoil_damping_modifier: float = 0.0


# =============================================================================
# ТОЧНОСТЬ И БАЛЛИСТИКА
# =============================================================================

@export_group("Ballistics")

@export var accuracy_moa_modifier: float = 0.0
@export var muzzle_velocity_modifier: float = 1.0


# =============================================================================
# ТЕПЛОВЫЕ ХАРАКТЕРИСТИКИ
# =============================================================================

@export_group("Thermal Properties")

@export var heat_generation_modifier: float = 1.0
@export var heat_capacity_modifier: float = 1.0
@export var cooling_rate_modifier: float = 1.0


# =============================================================================
# ПРОЧНОСТЬ И ИЗНОС
# =============================================================================

@export_group("Durability")

@export var durability_modifier: float = 1.0
@export var durability_burn_modifier: float = 1.0


# =============================================================================
# НАДЁЖНОСТЬ
# =============================================================================

@export_group("Reliability")

@export var misfire_chance_modifier: float = 1.0
@export var feed_malfunction_chance_modifier: float = 1.0
@export var ejection_malfunction_chance_modifier: float = 1.0


# =============================================================================
# УСТАРЕВШИЕ ДАННЫЕ — НЕ ИСПОЛЬЗУЮТСЯ НОВОЙ СИСТЕМОЙ
# =============================================================================

@export_group("Legacy Data")

@export var accuracy_mod: int = 0
@export var damage_mod_percent: int = 0
@export var crit_chance_mod: int = 0
@export var spread_mod: int = 0
@export var ap_cost_mod: int = 0
@export var stealth_mod: int = 0
@export var durability_decay_mod: float = 1.0

@export var sokol_accuracy_mod: int = 0
@export var sokol_ap_cost_mod: int = 0
