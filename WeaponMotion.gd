
extends Node3D
class_name WeaponMotion

@export_group("References")
@export var weapon_rig_path: NodePath = ^"../WeaponRig"
@export var weapon_instance_path: NodePath = ^"../WeaponInstance"

@export_group("Weapon Position")
@export var hip_position: Vector3 = Vector3.ZERO
@export var aim_position: Vector3 = Vector3.ZERO

@export var hip_rotation: Vector3 = Vector3.ZERO
@export var aim_rotation: Vector3 = Vector3.ZERO

@export_group("Free Aim")
@export var free_aim_sensitivity: float = 0.0012
@export var free_aim_limit_yaw: float = 0.22
@export var free_aim_limit_pitch: float = 0.16
@export var free_aim_return_speed: float = 7.0

@export_group("Weapon Inertia")
@export var position_spring: float = 12.0
@export var rotation_spring: float = 10.0
@export var mouse_inertia_strength: float = 0.65

@export_group("Weapon Sway")
@export var sway_strength: float = 0.012
@export var breathing_strength: float = 0.0015
@export var breathing_speed: float = 1.4

@export_group("Recoil")
@export var recoil_position_recovery: float = 10.0
@export var recoil_rotation_recovery: float = 8.0

var weapon_rig: WeaponRig = null
var weapon_instance: Node3D = null

var is_aiming: bool = false

var free_aim_rotation: Vector2 = Vector2.ZERO
var mouse_sway: Vector2 = Vector2.ZERO

var recoil_position: Vector3 = Vector3.ZERO
var recoil_rotation: Vector3 = Vector3.ZERO

var _current_position: Vector3 = Vector3.ZERO
var _current_rotation: Vector3 = Vector3.ZERO

var _breathing_time: float = 0.0
var _initialized: bool = false


func _ready() -> void:
	weapon_rig = get_node_or_null(
		weapon_rig_path
	) as WeaponRig

	weapon_instance = get_node_or_null(
		weapon_instance_path
	) as Node3D

	if weapon_rig == null:
		push_error("[WeaponMotion] WeaponRig не найден.")

	if weapon_instance == null:
		push_error("[WeaponMotion] WeaponInstance не найден.")


func _process(delta: float) -> void:
	if weapon_rig == null or weapon_instance == null:
		return

	_breathing_time += delta * breathing_speed

	_update_free_aim(delta)
	_update_recoil(delta)
	_update_weapon_transform(delta)


func add_look_input(mouse_delta: Vector2) -> void:
	free_aim_rotation.x -= (
		mouse_delta.x
		* free_aim_sensitivity
		* mouse_inertia_strength
	)

	free_aim_rotation.y += (
		mouse_delta.y
		* free_aim_sensitivity
		* mouse_inertia_strength
	)

	free_aim_rotation.x = clampf(
		free_aim_rotation.x,
		-free_aim_limit_yaw,
		free_aim_limit_yaw
	)

	free_aim_rotation.y = clampf(
		free_aim_rotation.y,
		-free_aim_limit_pitch,
		free_aim_limit_pitch
	)

	mouse_sway.x = clampf(
		-mouse_delta.x * sway_strength,
		-0.035,
		0.035
	)

	mouse_sway.y = clampf(
		-mouse_delta.y * sway_strength,
		-0.035,
		0.035
	)


func set_aiming(value: bool) -> void:
	is_aiming = value


func add_recoil(
	position_kick: Vector3,
	rotation_kick: Vector3
) -> void:
	var multiplier: float = 0.55 if is_aiming else 1.0

	recoil_position += position_kick * multiplier
	recoil_rotation += rotation_kick * multiplier


func _update_free_aim(delta: float) -> void:
	var return_multiplier: float = 1.5 if is_aiming else 1.0

	free_aim_rotation = free_aim_rotation.lerp(
		Vector2.ZERO,
		clampf(
			delta * free_aim_return_speed * return_multiplier,
			0.0,
			1.0
		)
	)

	mouse_sway = mouse_sway.lerp(
		Vector2.ZERO,
		clampf(delta * 8.0, 0.0, 1.0)
	)


func _update_recoil(delta: float) -> void:
	recoil_position = recoil_position.lerp(
		Vector3.ZERO,
		clampf(
			delta * recoil_position_recovery,
			0.0,
			1.0
		)
	)

	recoil_rotation = recoil_rotation.lerp(
		Vector3.ZERO,
		clampf(
			delta * recoil_rotation_recovery,
			0.0,
			1.0
		)
	)


func _update_weapon_transform(delta: float) -> void:
	var target_position: Vector3 = (
		aim_position if is_aiming else hip_position
	)

	var target_rotation: Vector3 = (
		aim_rotation if is_aiming else hip_rotation
	)

	var breathing := Vector3(
		0.0,
		sin(_breathing_time) * breathing_strength,
		0.0
	)

	var sway_rotation := Vector3(
		mouse_sway.y,
		mouse_sway.x,
		-mouse_sway.x * 0.5
	)

	var free_rotation := Vector3(
		free_aim_rotation.y,
		free_aim_rotation.x,
		0.0
	)

	var final_position: Vector3 = (
		target_position
		+ recoil_position
		+ breathing
	)

	var final_rotation: Vector3 = (
		target_rotation
		+ free_rotation
		+ sway_rotation
		+ recoil_rotation
	)

	var position_weight: float = clampf(
		delta * position_spring,
		0.0,
		1.0
	)

	var rotation_weight: float = clampf(
		delta * rotation_spring,
		0.0,
		1.0
	)

	if not _initialized:
		_current_position = final_position
		_current_rotation = final_rotation
		_initialized = true
	else:
		_current_position = _current_position.lerp(
			final_position,
			position_weight
		)

		_current_rotation = _current_rotation.lerp(
			final_rotation,
			rotation_weight
		)

	var weapon_local_transform := Transform3D(
		Basis.from_euler(_current_rotation),
		_current_position
	)

	weapon_instance.global_transform = (
		weapon_rig.global_transform
		* weapon_local_transform
	)
