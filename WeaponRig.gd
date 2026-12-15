
extends Node3D
class_name WeaponRig

@export_group("Hand Anchor")
@export var weapon_anchor_path: NodePath = ^"../../BaseMannequin/GeneralSkeleton/Weapon_root_R"

@export_group("Anchor Offset")
@export var anchor_position_offset: Vector3 = Vector3.ZERO
@export var anchor_rotation_offset: Vector3 = Vector3.ZERO

var weapon_anchor: Node3D = null


func _ready() -> void:
	process_priority = -10

	weapon_anchor = get_node_or_null(
		weapon_anchor_path
	) as Node3D

	if weapon_anchor == null:
		push_error(
			"[WeaponRig] Weapon_root_R не найден. Путь: %s"
			% weapon_anchor_path
		)
		return

	_update_rig_transform()


func _process(_delta: float) -> void:
	if not is_instance_valid(weapon_anchor):
		return

	_update_rig_transform()


func _update_rig_transform() -> void:
	var anchor_transform: Transform3D = weapon_anchor.global_transform

	var offset_transform := Transform3D(
		Basis.from_euler(anchor_rotation_offset),
		anchor_position_offset
	)

	global_transform = anchor_transform * offset_transform
