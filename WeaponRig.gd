extends Node3D
class_name WeaponRig


@export_group("References")
@export var player_path: NodePath = ^"../.."
@export var camera_path: NodePath = ^"../../HeadPivot/CameraShakePivot/Camera3D"


@export_group("Body Anchor")
@export var body_anchor_offset: Vector3 = Vector3(0.0, 1.15, -0.12)
@export var anchor_position_offset: Vector3 = Vector3.ZERO
@export var anchor_rotation_offset: Vector3 = Vector3.ZERO


@export_group("View Following")
@export_range(1.0, 200.0, 1.0)
var look_spring: float = 55.0

@export_range(0.1, 50.0, 0.1)
var look_damping: float = 14.8

@export_range(0.1, 1.5, 0.01)
var max_look_pitch: float = 1.45


var player_body: Node3D = null
var camera: Camera3D = null

var _view_angles: Vector2 = Vector2.ZERO
var _view_angular_velocity: Vector2 = Vector2.ZERO
var _initialized: bool = false


func _ready() -> void:
	process_priority = -10

	player_body = get_node_or_null(player_path) as Node3D
	camera = get_node_or_null(camera_path) as Camera3D

	if player_body == null:
		push_error("[WeaponRig] Player не найден: %s" % player_path)
		return

	if camera == null:
		push_error("[WeaponRig] Camera3D не найдена: %s" % camera_path)
		return

	_view_angles = _get_target_view_angles()
	_initialized = true

	_update_rig_transform()


func _process(delta: float) -> void:
	if not is_instance_valid(player_body):
		return

	if not is_instance_valid(camera):
		return

	_update_view_following(delta)
	_update_rig_transform()


func _get_target_view_angles() -> Vector2:
	var body_basis: Basis = player_body.global_basis.orthonormalized()

	var view_direction: Vector3 = (
		-camera.global_basis.z
	).normalized()

	var local_direction: Vector3 = (
		body_basis.inverse() * view_direction
	).normalized()

	var yaw: float = atan2(
		-local_direction.x,
		-local_direction.z
	)

	var pitch: float = asin(
		clampf(local_direction.y, -1.0, 1.0)
	)

	pitch = clampf(
		pitch,
		-max_look_pitch,
		max_look_pitch
	)

	return Vector2(yaw, pitch)


func _update_view_following(delta: float) -> void:
	var target_angles: Vector2 = _get_target_view_angles()

	var angle_error := Vector2(
		angle_difference(_view_angles.x, target_angles.x),
		target_angles.y - _view_angles.y
	)

	var safe_delta: float = minf(delta, 0.05)

	var acceleration: Vector2 = (
		angle_error * look_spring
		- _view_angular_velocity * look_damping
	)

	_view_angular_velocity += acceleration * safe_delta
	_view_angles += _view_angular_velocity * safe_delta

	_view_angles.y = clampf(
		_view_angles.y,
		-max_look_pitch,
		max_look_pitch
	)


func _update_rig_transform() -> void:
	var body_basis: Basis = player_body.global_basis.orthonormalized()

	var view_basis: Basis = (
		Basis(Vector3.UP, _view_angles.x)
		* Basis(Vector3.RIGHT, _view_angles.y)
	)

	var offset_basis: Basis = Basis.from_euler(
		anchor_rotation_offset
	)

	var final_basis: Basis = (
		body_basis
		* view_basis
		* offset_basis
	).orthonormalized()

	var local_anchor: Vector3 = (
		body_anchor_offset
		+ anchor_position_offset
	)

	var anchor_position: Vector3 = (
		player_body.global_position
		+ body_basis * local_anchor
	)

	global_transform = Transform3D(
		final_basis,
		anchor_position
	)
