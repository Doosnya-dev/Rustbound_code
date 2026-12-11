
extends ItemData
class_name AmmoData

# =============================================================================
# КАЛИБР И ТИП БОЕПРИПАСА
# =============================================================================

@export_group("Ammo Identity")

@export var caliber: String = ""
@export var ammo_type: String = ""


# =============================================================================
# ФИЗИЧЕСКИЕ ПАРАМЕТРЫ СНАРЯДА
# =============================================================================

@export_group("Projectile Physics")

# Масса одного снаряда в граммах
@export var mass_grams: float = 8.0

# Эталонная начальная скорость в м/с
@export var muzzle_velocity: float = 700.0

# Длина эталонного ствола в мм
@export var reference_barrel_mm: int = 400

# Баллистический коэффициент
@export var ballistic_coefficient: float = 0.3

# Количество снарядов за один выстрел
@export var projectile_count: int = 1


# =============================================================================
# СЕРДЕЧНИК И ФОРМА
# =============================================================================

@export_group("Projectile Construction")

@export var core_material: String = "lead"
@export var core_multiplier: float = 1.0

@export var bullet_shape: String = "spitzer"
@export var bullet_type: String = "fmj"


# =============================================================================
# ФРАГМЕНТАЦИЯ
# =============================================================================

@export_group("Fragmentation")

@export_range(0.0, 100.0) var fragmentation_base: float = 0.0
@export var fragmentation_speed_threshold: float = 700.0


# =============================================================================
# ВЛИЯНИЕ НА ОТДАЧУ И ОРУЖИЕ
# =============================================================================

@export_group("Weapon Interaction")

# Модификатор импульса отдачи
@export var ammo_recoil_modifier: float = 1.0

# Модификатор кучности
@export var ammo_accuracy_modifier: float = 1.0

# Модификатор громкости выстрела
@export var ammo_sound_modifier: float = 1.0

# Влияние боеприпаса на нагрев оружия
@export var heat_modifier: float = 1.0

# Влияние на износ оружия
@export var durability_burn_modifier: float = 1.0


# =============================================================================
# НАДЁЖНОСТЬ
# =============================================================================

@export_group("Reliability")

@export_range(0.0, 1.0) var misfire_chance: float = 0.0
@export_range(0.0, 1.0) var feed_malfunction_chance: float = 0.0
@export_range(0.0, 1.0) var ejection_malfunction_chance: float = 0.0

# Производственное качество боеприпаса
@export var is_factory: bool = true


# =============================================================================
# ПОВРЕЖДЕНИЯ И СПЕЦИАЛЬНЫЕ СВОЙСТВА
# =============================================================================

@export_group("Damage Properties")

@export_range(0.0, 100.0) var bleed_modifier: float = 1.0

@export var is_tracer: bool = false
@export var is_incendiary: bool = false
@export var is_explosive: bool = false
@export var is_armor_piercing: bool = false

@export var elemental_damage_type: String = ""
@export var elemental_damage_value: float = 0.0


# =============================================================================
# РАДИАЦИЯ И ХРАНЕНИЕ
# =============================================================================

@export_group("Radiation and Storage")

@export var radiation_from_inventory: int = 0
@export var requires_special_container: bool = false


# =============================================================================
# LEGACY DATA
# СТАРЫЕ ПОЛЯ ДЛЯ СОВМЕСТИМОСТИ С ПРЕДЫДУЩЕЙ СИСТЕМОЙ
# =============================================================================

@export_group("Legacy Data")

@export var accuracy_bonus: int = 0
@export var jam_chance_modifier: int = 0
@export var durability_damage_modifier: float = 1.0
