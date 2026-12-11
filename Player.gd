extends CharacterBody3D
class_name Player

signal reached_target
signal remote_flags_changed(flags: int)

@export var movement_manager: Node
@export var camera_rig: Node
@export var visor_rig: Node3D
@export var head_pivot: Node3D
@export var input_controller: PlayerInputController

const INTERP_SPEED: float = 15.0

var player_state: PlayerState = null
var is_local_player: bool = false

var _remote_position: Vector3 = Vector3.ZERO
var _remote_velocity: Vector3 = Vector3.ZERO
var _remote_yaw: float = 0.0
var _remote_head_pitch: float = 0.0
var _remote_head_yaw: float = 0.0
var _remote_stance: float = 1.0
var remote_state_flags: int = 0


func _ready() -> void:
	is_local_player = is_multiplayer_authority()

	if input_controller == null:
		input_controller = get_node_or_null("PlayerInputController") as PlayerInputController

	_bind_player_state()

	if is_local_player:
		_enable_local_control()
	else:
		_enable_remote_visuals()
		_remote_position = global_position
		_remote_velocity = velocity
		_remote_yaw = rotation.y


func _bind_player_state() -> void:
	var pm: Node = get_node_or_null("/root/PlayerManager")
	if pm == null:
		push_warning("Player: PlayerManager не найден.")
		return

	var peer_id: int = get_multiplayer_authority()
	if pm.has_method("get_player"):
		player_state = pm.call("get_player", peer_id) as PlayerState

	if player_state == null and is_local_player and pm.has_method("get_my_state"):
		player_state = pm.call("get_my_state") as PlayerState

	if player_state == null:
		push_warning("Player: PlayerState не найден для peer_id %d." % peer_id)


func _enable_local_control() -> void:
	if camera_rig:
		camera_rig.set_process(true)
		camera_rig.set_physics_process(true)

	if movement_manager:
		movement_manager.set_process(true)
		movement_manager.set_physics_process(true)

	if input_controller:
		input_controller.set_input_enabled(true)

	if visor_rig:
		visor_rig.visible = true


func _enable_remote_visuals() -> void:
	if camera_rig:
		camera_rig.set_process(false)
		camera_rig.set_physics_process(false)

	if movement_manager:
		movement_manager.set_process(false)
		movement_manager.set_physics_process(false)

	if input_controller:
		input_controller.set_input_enabled(false)

	if visor_rig:
		visor_rig.visible = false


func _physics_process(delta: float) -> void:
	if is_local_player:
		_process_local_player()
	else:
		_process_remote_player(delta)


# =============================================================================
# ЛОКАЛЬНОЕ УПРАВЛЕНИЕ
# =============================================================================

func _process_local_player() -> void:
	if movement_manager == null:
		return

	var input_dir: Vector2 = Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_back"
	)

	movement_manager.set_move_input(input_dir)
	movement_manager.set_sprinting(Input.is_action_pressed("sprint"))

	if Input.is_action_just_pressed("jump"):
		movement_manager.request_jump()

	var movement_body: CharacterBody3D = (
		movement_manager.get("body") as CharacterBody3D
	)
	if movement_body != null:
		global_position = movement_body.global_position
		rotation.y = movement_body.rotation.y
		velocity = movement_body.velocity


# =============================================================================
# УДАЛЁННЫЕ ПЕРСОНАЖИ
# =============================================================================

func _process_remote_player(delta: float) -> void:
	var weight: float = clampf(delta * INTERP_SPEED, 0.0, 1.0)

	global_position = global_position.lerp(_remote_position, weight)
	velocity = velocity.lerp(_remote_velocity, weight)
	rotation.y = lerp_angle(rotation.y, _remote_yaw, weight)

	if head_pivot:
		head_pivot.rotation.x = lerp_angle(
			head_pivot.rotation.x,
			_remote_head_pitch,
			weight
		)
		head_pivot.rotation.y = lerp_angle(
			head_pivot.rotation.y,
			_remote_head_yaw,
			weight
		)

	_apply_remote_stance(weight)


func _apply_remote_stance(weight: float) -> void:
	if movement_manager == null:
		return

	var target_height: float = lerpf(0.5, 1.7, _remote_stance)
	var current_height: Variant = movement_manager.get("current_camera_height")
	if current_height == null:
		return

	var new_height: float = lerpf(float(current_height), target_height, weight)
	movement_manager.set("current_camera_height", new_height)

	var collision_shape: CollisionShape3D = (
		movement_manager.get("collider") as CollisionShape3D
	)
	if collision_shape != null and collision_shape.shape is CapsuleShape3D:
		var capsule: CapsuleShape3D = collision_shape.shape as CapsuleShape3D
		capsule.height = new_height
		collision_shape.position.y = capsule.height / 2.0


# =============================================================================
# ИНТЕРФЕЙС ДЛЯ NETWORKGAMEPLAYAPI
# =============================================================================

func get_locomotion_snapshot() -> Dictionary:
	var head_pitch: float = 0.0
	var head_yaw: float = 0.0

	if head_pivot:
		head_pitch = head_pivot.rotation.x
		head_yaw = head_pivot.rotation.y

	var stance: float = 1.0
	if movement_manager:
		var height: Variant = movement_manager.get("current_camera_height")
		if height != null:
			stance = clampf((float(height) - 0.5) / 1.2, 0.0, 1.0)

	return {
		"position": global_position,
		"velocity": velocity,
		"yaw": rotation.y,
		"head_pitch": head_pitch,
		"head_yaw": head_yaw,
		"stance": stance,
		"flags": _get_local_state_flags()
	}


func apply_remote_locomotion(
	pos: Vector3,
	vel: Vector3,
	yaw: float,
	head_pitch: float,
	head_yaw: float,
	stance: float,
	flags: int
) -> void:
	if is_local_player:
		return

	_remote_position = pos
	_remote_velocity = vel
	_remote_yaw = yaw
	_remote_head_pitch = head_pitch
	_remote_head_yaw = head_yaw
	_remote_stance = clampf(stance, 0.0, 1.0)

	if remote_state_flags != flags:
		remote_state_flags = flags
		remote_flags_changed.emit(flags)


func apply_server_correction(correct_position: Vector3) -> void:
	if not is_local_player:
		return

	global_position = correct_position
	if movement_manager:
		var movement_body: CharacterBody3D = (
			movement_manager.get("body") as CharacterBody3D
		)
		if movement_body != null:
			movement_body.global_position = correct_position


# =============================================================================
# СОСТОЯНИЕ
# =============================================================================

func _get_local_state_flags() -> int:
	var flags: int = 0
	if Input.is_action_pressed("sprint"):
		flags |= 1
	if is_on_floor():
		flags |= 2
	return flags
