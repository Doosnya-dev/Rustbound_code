
extends Resource
class_name WeaponAssemblyPartData

@export_group("Component")
@export var component_data: WeaponComponentData

@export_group("Parent Mount")
@export var parent_socket_name: String = ""

@export_group("Rail Mount")
@export var is_rail_mount: bool = false
@export var rail_end_socket_name: String = ""
@export_range(0.0, 1.0, 0.001) var rail_position: float = 0.5

@export_group("Rail Runtime")
@export var rail_free_slide: bool = false
@export_range(0.001, 0.1, 0.001) var rail_snap_step_m: float = 0.01
@export_range(0.001, 1.0, 0.001) var rail_component_length_m: float = 0.0
@export var rail_overlap_check: bool = true

@export_group("Children")
@export var children: Array[WeaponAssemblyPartData] = []
