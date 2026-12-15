extends ItemData
class_name WeaponData

# =============================================================================
# ИДЕНТИФИКАЦИЯ И СЦЕНА
# =============================================================================

@export_group("Weapon Identity")
@export var weapon_type: String = ""
@export var two_handed: bool = false

@export_group("Weapon Scene")
@export var weapon_scene: PackedScene


# =============================================================================
# КОНСТРУКЦИЯ И МОДУЛЬНОСТЬ
# =============================================================================

@export_group("Weapon Construction")
@export var is_modular: bool = false
@export var base_root_type: String = ""
@export var attachment_slots: Array[String] = []
@export var has_gas_block: bool = true
@export var supported_calibers: Array[String] = []
@export var base_caliber: String = ""
@export var compatible_ammo_types: Array[String] = []
@export var compatible_magazines: Array[String] = []
@export var assembly_data: WeaponAssemblyData
@export var assembly_variants: Array[WeaponAssemblyData] = []

# =============================================================================
# БАЗОВЫЕ ПАРАМЕТРЫ КОНСТРУКЦИИ
# =============================================================================

@export_group("Base Construction")
@export var barrel_length_mm: float = 0.0
@export var has_rifling: bool = true
@export var balance: float = 0.0
@export var durability: float = 100.0


# =============================================================================
# БАЛЛИСТИКА И ТОЧНОСТЬ
# =============================================================================

@export_group("Ballistics")
@export var accuracy_moa: float = 0.0
@export var base_muzzle_velocity: float = 0.0
@export var sighting_range: float = 0.0
@export var projectile_count: int = 1


# =============================================================================
# ОТДАЧА
# =============================================================================

@export_group("Recoil")
@export var vertical_recoil: float = 0.0
@export var horizontal_recoil: float = 0.0
@export var camera_recoil: float = 0.0
@export var recoil_angle: float = 0.0
@export_range(0.0, 1.0) var flatness: float = 0.0
@export var convergence: float = 0.0
@export var recoil_damping: float = 0.0
@export var hand_recoil_damping: float = 0.0


# =============================================================================
# ЭРГОНОМИКА И УПРАВЛЕНИЕ
# =============================================================================

@export_group("Ergonomics")
@export_range(0.0, 100.0) var ergonomics: float = 0.0
@export var aim_sway: float = 0.0
@export var aim_inertia: float = 0.0
@export var ads_speed: float = 0.0
@export var aim_walk_speed: float = 0.0
@export var reload_speed: float = 0.0
@export var fix_speed: float = 0.0


# =============================================================================
# СКОРОСТРЕЛЬНОСТЬ И РЕЖИМЫ СТРЕЛЬБЫ
# =============================================================================

@export_group("Fire Rate")
@export var cyclic_rate: float = 0.0
@export var fire_mode_data: Array[WeaponFireModeData] = []


# =============================================================================
# ТЕПЛОВАЯ МОДЕЛЬ И НЕИСПРАВНОСТИ
# =============================================================================

@export_group("Thermal Profile")
@export var thermal_profile: WeaponThermalProfileData

@export_group("Failure Profile")
@export var failure_profile: WeaponFailureData


# =============================================================================
# КОМПОНЕНТЫ
# =============================================================================

@export_group("Available Components")
@export var compatible_mods: Array[WeaponModData] = []


# =============================================================================
# ЭНЕРГЕТИЧЕСКОЕ ОРУЖИЕ И ОСОБЫЕ КОНСТРУКЦИИ
# =============================================================================

@export_group("Special Construction")
@export var energy_per_shot: float = 0.0
@export var force_duplex: bool = false


# =============================================================================
# СТАРЫЕ ДАННЫЕ — СОХРАНЕНЫ ДЛЯ СОВМЕСТИМОСТИ
# =============================================================================

@export_group("Legacy Data")
@export var damage_min: int = 1
@export var damage_max: int = 1
@export var damage_type: String = "physical"
@export var crit_multiplier: float = 2.0
@export var weapon_accuracy: int = 0
@export var base_crit_chance: int = 0
@export var recoil: float = 2.0
@export var max_recoil_penalty: float = 40.0
@export var fire_modes: Array[String] = []
@export var burst_rounds: int = 3
@export var auto_rounds: int = 5
@export var ap_cost_single: int = 1
@export var ap_cost_burst: int = 2
@export var ap_cost_auto: int = 3
@export var required_skill_id: String = ""
@export var required_skill_value: int = 0
@export var required_strength: int = 0
@export var recoil_damage_if_weak: String = ""
@export var min_rank_to_fire: int = 1
@export var magazine_size: int = 30
@export var reload_ap_cost: int = 2
@export var base_sound_level: int = 100
@export var max_durability: int = 100
@export var rank_stats: Array[WeaponRankData] = []
@export var current_rank: int = 0
@export var sokol_accuracy_bonus: int = 0
@export var sokol_ap_cost_mult: float = 1.0
@export var installed_mods: Dictionary = {}
@export var current_barrel_wear: int = 100
@export var barrel_wear_min: int = 15
@export var durability_loss_per_shot: float = 1.0
@export var current_magazine: MagazineData = null


# =============================================================================
# МЕХАНИЧЕСКАЯ КОНСТРУКЦИЯ
# =============================================================================

enum ReloadType {
	DETACHABLE_MAGAZINE,
	REVOLVER_CYLINDER,
	TUBULAR_MAGAZINE,
	INTERNAL_MAGAZINE,
	SINGLE_LOAD
}

enum ActionType {
	MANUAL,
	SEMI_AUTOMATIC,
	AUTOMATIC,
	PUMP_ACTION
}

@export_group("Reload System")
@export var reload_type: ReloadType = ReloadType.DETACHABLE_MAGAZINE
@export var action_type: ActionType = ActionType.SEMI_AUTOMATIC

@export_group("Internal Magazine")
@export var internal_magazine_capacity: int = 5
