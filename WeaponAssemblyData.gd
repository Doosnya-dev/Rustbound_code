
extends Resource
class_name WeaponAssemblyData

@export_group("Assembly Identity")
@export var assembly_id: String = ""
@export var display_name: String = ""

@export_group("Assembly Root")
@export var root_part: WeaponAssemblyPartData
