extends Resource
class_name WeaponRuntimeState

@export_group("Weapon Reference")
@export var weapon_data: WeaponData

@export_group("Installed Components")
@export var installed_components: Dictionary = {}

@export_group("Magazine and Chamber")
@export var current_magazine: MagazineData
@export var chambered_ammo_id: String = ""
@export var chamber_is_loaded: bool = false
@export var chamber_contains_case: bool = false
@export var internal_ammo_stack: Array[String] = []
@export var bolt_is_open: bool = false

@export_group("Durability and Wear")
@export var current_durability: float = 100.0
@export var barrel_wear: float = 0.0
@export var component_wear: Dictionary = {}

@export_group("Thermal State")
@export var current_temperature: float = 0.0
@export var component_temperatures: Dictionary = {}

@export_group("Failure State")
@export var active_failures: Array[String] = []
@export var is_jammed: bool = false

@export_group("Fire State")
@export var selected_fire_mode_id: String = ""
@export var burst_shots_remaining: int = 0
@export var cycle_time_remaining: float = 0.0
@export var recoil_bloom: float = 0.0

@export_group("Weapon State")
@export var is_equipped: bool = false
@export var is_reloading: bool = false
@export var is_aiming: bool = false
