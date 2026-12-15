extends Node
class_name PlayerInputController


@export_group("References")
@export var weapon_controller_path: NodePath = ^"../WeaponController"
@export var weapon_motion_path: NodePath = ^"../WeaponSystem/WeaponMotion"


@export_group("Input Map Actions")
@export var weapon_action: StringName = &"weapon_action"
@export var fire_action: StringName = &"fire"
@export var aim_action: StringName = &"aim"
@export var fire_mode_cycle_action: StringName = &"weapon_fire_mode_cycle"
@export var free_look_action: StringName = &"free_look"
@export var handling_mode_cycle_action: StringName = &"weapon_handling_mode_cycle"


@export_group("Input Timing")
@export_range(0.05, 1.0, 0.01)
var hold_threshold: float = 0.25

@export_range(0.05, 0.6, 0.01)
var double_tap_window: float = 0.30


var weapon_controller: WeaponController = null
var weapon_motion: WeaponMotion = null

var _weapon_action_held: bool = false
var _weapon_action_hold_time: float = 0.0
var _weapon_action_hold_triggered: bool = false
var _weapon_action_hold_attempted: bool = false

var _last_tap_time_msec: int = -1

var _fire_state: bool = false
var _aim_state: bool = false
var _input_enabled: bool = false


func _ready() -> void:
	weapon_controller = get_node_or_null(
		weapon_controller_path
	) as WeaponController

	weapon_motion = get_node_or_null(
		weapon_motion_path
	) as WeaponMotion

	if weapon_controller == null:
		push_error(
			"[PlayerInputController] WeaponController не найден."
		)

	if weapon_motion == null:
		push_error(
			"[PlayerInputController] WeaponMotion не найден."
		)

	_validate_input_actions()
	set_input_enabled(false)


func _validate_input_actions() -> void:
	var actions: Array[StringName] = [
		weapon_action,
		fire_action,
		aim_action,
		fire_mode_cycle_action,
		free_look_action
	]

	for action_name: StringName in actions:
		if not InputMap.has_action(action_name):
			push_error(
				"[PlayerInputController] "
				+ "В InputMap отсутствует действие '%s'."
				% action_name
			)


func set_input_enabled(value: bool) -> void:
	_input_enabled = value

	set_process(value)
	set_process_input(value)

	if not value:
		reset_input_state()


func _process(delta: float) -> void:
	if not _input_enabled or weapon_controller == null:
		return

	_process_weapon_action(delta)
	_process_fire_input()
	_process_aim_input()
	_process_fire_mode_input()
	_process_handling_mode_input()


func _input(event: InputEvent) -> void:
	if not _input_enabled or weapon_controller == null:
		return

	if event is InputEventMouseMotion:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			return

		var mouse_event := event as InputEventMouseMotion

		weapon_controller.add_look_input(
			mouse_event.relative
		)


# =============================================================================
# WEAPON ACTION
# =============================================================================

func _process_weapon_action(delta: float) -> void:
	if Input.is_action_just_pressed(weapon_action):
		_weapon_action_held = true
		_weapon_action_hold_time = 0.0
		_weapon_action_hold_triggered = false
		_weapon_action_hold_attempted = false

	if _weapon_action_held:
		_weapon_action_hold_time += delta

		if (
			not _weapon_action_hold_attempted
			and _weapon_action_hold_time >= hold_threshold
		):
			_weapon_action_hold_attempted = true

			_weapon_action_hold_triggered = (
				weapon_controller.request_weapon_action_hold()
			)

			_last_tap_time_msec = -1

	if Input.is_action_just_released(weapon_action):
		if not _weapon_action_held:
			return

		_weapon_action_held = false

		if _weapon_action_hold_triggered:
			return

		var now_msec: int = Time.get_ticks_msec()
		var double_window_msec: int = int(
			double_tap_window * 1000.0
		)

		if (
			_last_tap_time_msec >= 0
			and now_msec - _last_tap_time_msec <= double_window_msec
		):
			_last_tap_time_msec = -1
			weapon_controller.request_weapon_action_double_tap()
		else:
			_last_tap_time_msec = now_msec
			weapon_controller.request_weapon_action_tap()


# =============================================================================
# FIRE
# =============================================================================

func _process_fire_input() -> void:
	var should_fire: bool = (
		Input.is_action_pressed(fire_action)
		and not Input.is_action_pressed(free_look_action)
	)

	if weapon_motion != null and weapon_motion.is_trigger_locked():
		should_fire = false

	if should_fire == _fire_state:
		return

	_fire_state = should_fire
	weapon_controller.set_firing_input(_fire_state)


# =============================================================================
# AIM
# =============================================================================

func _process_aim_input() -> void:
	var should_aim: bool = (
		Input.is_action_pressed(aim_action)
		and not Input.is_action_pressed(free_look_action)
	)

	if weapon_motion != null and weapon_motion.is_trigger_locked():
		should_aim = false

	if should_aim == _aim_state:
		return

	_aim_state = should_aim
	weapon_controller.set_aiming_input(_aim_state)


# =============================================================================
# FIRE MODE
# =============================================================================

func _process_fire_mode_input() -> void:
	if not Input.is_action_just_pressed(fire_mode_cycle_action):
		return

	if Input.is_action_pressed(free_look_action):
		return

	weapon_controller.cycle_fire_mode()


# =============================================================================
# HANDLING MODE
# =============================================================================

func _process_handling_mode_input() -> void:
	if weapon_motion == null:
		return

	if not InputMap.has_action(handling_mode_cycle_action):
		return

	if not Input.is_action_just_pressed(handling_mode_cycle_action):
		return

	if Input.is_action_pressed(free_look_action):
		return

	weapon_motion.cycle_handling_mode()


# =============================================================================
# RESET
# =============================================================================

func reset_input_state() -> void:
	_weapon_action_held = false
	_weapon_action_hold_time = 0.0
	_weapon_action_hold_triggered = false
	_weapon_action_hold_attempted = false

	_last_tap_time_msec = -1

	_fire_state = false
	_aim_state = false

	if weapon_controller != null and is_instance_valid(weapon_controller):
		weapon_controller.set_firing_input(false)
		weapon_controller.set_aiming_input(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		reset_input_state()
