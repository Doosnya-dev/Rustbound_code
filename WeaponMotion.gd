extends Node3D
class_name WeaponMotion


enum HandlingMode {
	SAFETY,
	HIGH_READY,
	LOW_READY,
	READY,
	FULL_READY
}


@export_group("References")
@export var weapon_rig_path: NodePath = ^"../WeaponRig"
@export var weapon_instance_path: NodePath = ^"../WeaponInstance"
@export var weapon_controller_path: NodePath = ^"../../WeaponController"


@export_group("Base Position")
@export var hip_position: Vector3 = Vector3.ZERO
@export var aim_position: Vector3 = Vector3.ZERO

@export var hip_rotation: Vector3 = Vector3.ZERO
@export var aim_rotation: Vector3 = Vector3.ZERO


@export_group("Handling - Safety")
@export var safety_position: Vector3 = Vector3(0.0, -0.12, 0.04)
@export var safety_rotation: Vector3 = Vector3(
	deg_to_rad(-18.0), 0.0, 0.0
)


@export_group("Handling - High Ready")
@export var high_ready_position: Vector3 = Vector3(0.0, 0.10, 0.0)
@export var high_ready_rotation: Vector3 = Vector3(
	deg_to_rad(15.0), 0.0, 0.0
)


@export_group("Handling - Low Ready")
@export var low_ready_position: Vector3 = Vector3(0.0, -0.10, 0.0)
@export var low_ready_rotation: Vector3 = Vector3(
	deg_to_rad(-12.0), 0.0, 0.0
)


@export_group("Handling - Ready")
@export var ready_position: Vector3 = Vector3.ZERO
@export var ready_rotation: Vector3 = Vector3.ZERO


@export_group("Handling - Full Ready")
@export var full_ready_position: Vector3 = Vector3.ZERO
@export var full_ready_rotation: Vector3 = Vector3.ZERO


@export_group("Weapon Dynamics")
@export_range(0.1, 20.0, 0.1)
var reference_mass_kg: float = 3.5

@export_range(1.0, 300.0, 1.0)
var position_spring: float = 85.0

@export_range(1.0, 300.0, 1.0)
var rotation_spring: float = 65.0

@export_range(0.1, 3.0, 0.05)
var position_damping_ratio: float = 1.0

@export_range(0.1, 3.0, 0.05)
var rotation_damping_ratio: float = 1.0

@export_range(0.0, 0.01, 0.0001)
var movement_inertia_strength: float = 0.0015

@export_range(0.01, 0.5, 0.01)
var movement_inertia_limit: float = 0.12


@export_group("Free Aim")
@export var free_aim_sensitivity: float = 0.0012
@export var free_aim_limit_yaw: float = 0.22
@export var free_aim_limit_pitch: float = 0.16
@export var free_aim_return_speed: float = 7.0


@export_group("Weapon Sway")
@export var sway_strength: float = 0.012
@export var breathing_strength: float = 0.0015
@export var breathing_speed: float = 1.4


@export_group("Recoil")
@export var recoil_position_recovery: float = 10.0
@export var recoil_rotation_recovery: float = 8.0


var weapon_rig: WeaponRig = null
var weapon_instance: Node3D = null
var weapon_controller: WeaponController = null

var is_aiming: bool = false
var handling_mode: HandlingMode = HandlingMode.SAFETY

var free_aim_rotation: Vector2 = Vector2.ZERO
var mouse_sway: Vector2 = Vector2.ZERO

var recoil_position: Vector3 = Vector3.ZERO
var recoil_rotation: Vector3 = Vector3.ZERO

var _current_position: Vector3 = Vector3.ZERO
var _current_rotation: Vector3 = Vector3.ZERO

var _position_velocity: Vector3 = Vector3.ZERO
var _rotation_velocity: Vector3 = Vector3.ZERO

var _previous_local_velocity: Vector3 = Vector3.ZERO
var _has_previous_velocity: bool = false

var _breathing_time: float = 0.0
var _initialized: bool = false

var _configured_weapon: WeaponData = null
var _configured_runtime_state: WeaponRuntimeState = null

var _effective_mass: float = 3.5
var _effective_balance: float = 0.0
var _mass_scale: float = 1.0
var _balance_scale: float = 1.0


func _ready() -> void:
	weapon_rig = get_node_or_null(
		weapon_rig_path
	) as WeaponRig

	weapon_instance = get_node_or_null(
		weapon_instance_path
	) as Node3D

	weapon_controller = get_node_or_null(
		weapon_controller_path
	) as WeaponController

	if weapon_rig == null:
		push_error("[WeaponMotion] WeaponRig не найден.")

	if weapon_instance == null:
		push_error("[WeaponMotion] WeaponInstance не найден.")

	if weapon_controller == null:
		push_error("[WeaponMotion] WeaponController не найден.")


func _process(delta: float) -> void:
	if weapon_rig == null or weapon_instance == null:
		return

	_sync_weapon_configuration()

	var safe_delta: float = minf(delta, 0.05)

	_breathing_time += safe_delta * breathing_speed

	_update_free_aim(safe_delta)
	_update_recoil(safe_delta)
	_update_weapon_transform(safe_delta)


# =============================================================================
# WEAPON CONFIGURATION
# =============================================================================

func _sync_weapon_configuration() -> void:
	if weapon_controller == null:
		return

	var current_data: WeaponData = weapon_controller.current_weapon
	var current_state: WeaponRuntimeState = (
		weapon_controller.weapon_runtime_state
	)

	if current_data == _configured_weapon:
		if current_state == _configured_runtime_state:
			return

	if current_data == null:
		_configured_weapon = null
		_configured_runtime_state = null
		_reset_dynamics()
		return

	configure_weapon(current_data, current_state)


func configure_weapon(
	data: WeaponData,
	state: WeaponRuntimeState = null
) -> void:
	if data == null:
		return

	_configured_weapon = data
	_configured_runtime_state = state

	_effective_mass = maxf(data.weight, 0.0)
	_effective_balance = data.balance

	if state != null:
		for component_value: Variant in state.installed_components.values():
			var component: WeaponComponentData = null

			if component_value is WeaponComponentData:
				component = component_value as WeaponComponentData

			elif component_value is WeaponAssemblyPartData:
				var assembly_part := component_value as WeaponAssemblyPartData
				component = assembly_part.component_data

			if component == null:
				continue

			_effective_mass += maxf(component.weight, 0.0)
			_effective_balance += component.balance

	if _effective_mass <= 0.0:
		_effective_mass = reference_mass_kg

	_mass_scale = clampf(
		sqrt(_effective_mass / maxf(reference_mass_kg, 0.1)),
		0.5,
		2.5
	)

	_balance_scale = 1.0 + clampf(
		absf(_effective_balance) / 100.0,
		0.0,
		0.5
	)

	handling_mode = HandlingMode.SAFETY
	is_aiming = false

	_reset_dynamics()


func _reset_dynamics() -> void:
	_current_position = Vector3.ZERO
	_current_rotation = Vector3.ZERO

	_position_velocity = Vector3.ZERO
	_rotation_velocity = Vector3.ZERO

	recoil_position = Vector3.ZERO
	recoil_rotation = Vector3.ZERO

	free_aim_rotation = Vector2.ZERO
	mouse_sway = Vector2.ZERO

	_initialized = false
	_has_previous_velocity = false


# =============================================================================
# HANDLING MODES
# =============================================================================

func set_handling_mode(mode: int) -> bool:
	if mode < HandlingMode.SAFETY or mode > HandlingMode.FULL_READY:
		return false

	handling_mode = mode as HandlingMode

	if handling_mode == HandlingMode.SAFETY:
		is_aiming = false

	return true


func cycle_handling_mode() -> HandlingMode:
	var next_mode: int = (
		(int(handling_mode) + 1)
		% (HandlingMode.size())
	)

	set_handling_mode(next_mode)

	return handling_mode


func get_handling_mode() -> HandlingMode:
	return handling_mode


func is_trigger_locked() -> bool:
	return handling_mode == HandlingMode.SAFETY


func _get_handling_position() -> Vector3:
	match handling_mode:
		HandlingMode.SAFETY:
			return safety_position

		HandlingMode.HIGH_READY:
			return high_ready_position

		HandlingMode.LOW_READY:
			return low_ready_position

		HandlingMode.READY:
			return ready_position

		HandlingMode.FULL_READY:
			return full_ready_position

	return Vector3.ZERO


func _get_handling_rotation() -> Vector3:
	match handling_mode:
		HandlingMode.SAFETY:
			return safety_rotation

		HandlingMode.HIGH_READY:
			return high_ready_rotation

		HandlingMode.LOW_READY:
			return low_ready_rotation

		HandlingMode.READY:
			return ready_rotation

		HandlingMode.FULL_READY:
			return full_ready_rotation

	return Vector3.ZERO


# =============================================================================
# LOOK INPUT
# =============================================================================

func add_look_input(mouse_delta: Vector2) -> void:
	free_aim_rotation.x -= (
		mouse_delta.x
		* free_aim_sensitivity
	)

	free_aim_rotation.y += (
		mouse_delta.y
		* free_aim_sensitivity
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
	is_aiming = (
		value
		and handling_mode != HandlingMode.SAFETY
	)


# =============================================================================
# RECOIL
# =============================================================================

func add_recoil(
	position_kick: Vector3,
	rotation_kick: Vector3
) -> void:
	var recoil_multiplier: float = 1.0 / maxf(_mass_scale, 0.5)

	if is_aiming or handling_mode == HandlingMode.FULL_READY:
		recoil_multiplier *= 0.55

	recoil_position += position_kick * recoil_multiplier
	recoil_rotation += rotation_kick * recoil_multiplier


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


# =============================================================================
# FREE AIM AND SWAY
# =============================================================================

func _update_free_aim(delta: float) -> void:
	var return_multiplier: float = (
		1.5 if is_aiming else 1.0
	)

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


# =============================================================================
# MOVEMENT INERTIA
# =============================================================================

func _get_movement_inertia(delta: float) -> Vector3:
	if weapon_rig == null:
		return Vector3.ZERO

	var body: Node3D = weapon_rig.player_body

	if not is_instance_valid(body):
		return Vector3.ZERO

	if not body is CharacterBody3D:
		return Vector3.ZERO

	var character := body as CharacterBody3D

	var body_basis: Basis = body.global_basis.orthonormalized()

	var local_velocity: Vector3 = (
		body_basis.inverse() * character.velocity
	)

	if not _has_previous_velocity:
		_previous_local_velocity = local_velocity
		_has_previous_velocity = true
		return Vector3.ZERO

	var acceleration: Vector3 = (
		local_velocity - _previous_local_velocity
	) / maxf(delta, 0.001)

	_previous_local_velocity = local_velocity

	var inertia: Vector3 = (
		-acceleration * movement_inertia_strength
	)

	inertia.x = clampf(
		inertia.x,
		-movement_inertia_limit,
		movement_inertia_limit
	)

	inertia.y = clampf(
		inertia.y,
		-movement_inertia_limit,
		movement_inertia_limit
	)

	inertia.z = clampf(
		inertia.z,
		-movement_inertia_limit,
		movement_inertia_limit
	)

	return inertia


# =============================================================================
# DYNAMIC TRANSFORM
# =============================================================================

func _update_weapon_transform(delta: float) -> void:
	var mode_position: Vector3 = _get_handling_position()
	var mode_rotation: Vector3 = _get_handling_rotation()

	var target_position: Vector3 = hip_position + mode_position
	var target_rotation: Vector3 = hip_rotation + mode_rotation

	if is_aiming or handling_mode == HandlingMode.FULL_READY:
		target_position = aim_position + full_ready_position
		target_rotation = aim_rotation + full_ready_rotation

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

	target_position += breathing
	target_position += recoil_position
	target_position += _get_movement_inertia(delta)

	target_rotation += free_rotation
	target_rotation += sway_rotation
	target_rotation += recoil_rotation

	if not _initialized:
		_current_position = target_position
		_current_rotation = target_rotation
		_initialized = true

	var mass_factor: float = maxf(_mass_scale, 0.5)
	var balance_factor: float = maxf(_balance_scale, 0.5)

	var position_stiffness: float = (
		position_spring / mass_factor
	)

	var rotation_stiffness: float = (
		rotation_spring
		/ (mass_factor * balance_factor)
	)

	var position_damping: float = (
		2.0
		* sqrt(position_stiffness)
		* position_damping_ratio
	)

	var rotation_damping: float = (
		2.0
		* sqrt(rotation_stiffness)
		* rotation_damping_ratio
	)

	_integrate_dynamics(
		target_position,
		target_rotation,
		position_stiffness,
		rotation_stiffness,
		position_damping,
		rotation_damping,
		delta
	)

	var weapon_local_transform := Transform3D(
		Basis.from_euler(_current_rotation),
		_current_position
	)

	weapon_instance.global_transform = (
		weapon_rig.global_transform
		* weapon_local_transform
	)


func _integrate_dynamics(
	target_position: Vector3,
	target_rotation: Vector3,
	position_stiffness: float,
	rotation_stiffness: float,
	position_damping: float,
	rotation_damping: float,
	delta: float
) -> void:
	var steps: int = maxi(
		1,
		ceili(delta / 0.016)
	)

	var step_delta: float = delta / float(steps)

	for i: int in range(steps):
		var position_error: Vector3 = (
			target_position - _current_position
		)

		var rotation_error := Vector3(
			angle_difference(
				_current_rotation.x,
				target_rotation.x
			),
			angle_difference(
				_current_rotation.y,
				target_rotation.y
			),
			angle_difference(
				_current_rotation.z,
				target_rotation.z
			)
		)

		var position_acceleration: Vector3 = (
			position_error * position_stiffness
			- _position_velocity * position_damping
		)

		var rotation_acceleration: Vector3 = (
			rotation_error * rotation_stiffness
			- _rotation_velocity * rotation_damping
		)

		_position_velocity += (
			position_acceleration * step_delta
		)

		_rotation_velocity += (
			rotation_acceleration * step_delta
		)

		_current_position += (
			_position_velocity * step_delta
		)

		_current_rotation += (
			_rotation_velocity * step_delta
		)
