
extends Node3D
class_name WeaponRig

@export_group("Camera")
@export var camera_path: NodePath = ^"../../HeadPivot/CameraShakePivot/Camera3D"

var camera: Camera3D = null


func _ready() -> void:
	process_priority = -10

	camera = get_node_or_null(camera_path) as Camera3D

	if not camera:
		push_error(
			"[WeaponRig] Camera3D не найдена. Проверь camera_path."
		)
		return

	global_transform = camera.global_transform


func _process(_delta: float) -> void:
	if not is_instance_valid(camera):
		return

	global_transform = camera.global_transform
