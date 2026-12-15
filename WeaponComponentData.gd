
extends Resource
class_name WeaponComponentData

@export_group("Component Identity")

@export var component_id: String = ""
@export var display_name: String = ""
@export var component_type: String = ""
@export var compatible_slots: Array[String] = []

@export_group("Visual Model")
@export var model_scene: PackedScene

@export_group("Physical Properties")

# Изменение веса компонента в килограммах.
@export var weight: float = 0.0

# Смещение центра тяжести в сантиметрах.
@export var balance: float = 0.0

@export_group("Ergonomics")

@export var ergonomics_modifier: float = 0.0
@export var aim_sway_modifier: float = 0.0
@export var aim_inertia_modifier: float = 0.0
@export var ads_speed_modifier: float = 0.0

@export_group("Recoil")

@export var vertical_recoil_modifier: float = 0.0
@export var horizontal_recoil_modifier: float = 0.0
@export var recoil_damping_modifier: float = 0.0

@export_group("Ballistics")

@export var muzzle_velocity_modifier: float = 0.0
@export var accuracy_moa_modifier: float = 0.0

@export_group("Thermal Properties")

@export var heat_generation_modifier: float = 0.0
@export var heat_capacity_modifier: float = 0.0
@export var cooling_rate_modifier: float = 0.0

@export_group("Durability")

@export var durability_modifier: float = 0.0
@export var durability_burn_modifier: float = 0.0

@export_group("Rail Properties")
@export var rail_free_slide: bool = false
@export_range(0.001, 0.1, 0.001) var rail_snap_step_m: float = 0.01
@export_range(0.001, 1.0, 0.001) var rail_component_length_m: float = 0.0
@export var rail_overlap_check: bool = true
