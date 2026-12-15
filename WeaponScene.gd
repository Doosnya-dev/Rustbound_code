
extends Node3D
class_name WeaponScene


# =============================================================================
# SCENE REFERENCES
# =============================================================================

@onready var assembly_root: Node3D = get_node_or_null(
	"AssemblyRoot"
) as Node3D

@onready var base_part_mount: Marker3D = get_node_or_null(
	"AssemblyRoot/BasePartMount"
) as Marker3D

@onready var hand_targets: Node3D = get_node_or_null(
	"HandTargets"
) as Node3D

@onready var right_hand_target: Marker3D = get_node_or_null(
	"HandTargets/RightHandTarget"
) as Marker3D

@onready var left_hand_target: Marker3D = get_node_or_null(
	"HandTargets/LeftHandTarget"
) as Marker3D

@onready var gameplay_nodes: Node3D = get_node_or_null(
	"GameplayNodes"
) as Node3D

@onready var muzzle_point: Marker3D = get_node_or_null(
	"GameplayNodes/MuzzlePoint"
) as Marker3D

@onready var ejection_port: Marker3D = get_node_or_null(
	"GameplayNodes/EjectionPort"
) as Marker3D

@onready var magazine_point: Marker3D = get_node_or_null(
	"GameplayNodes/MagazinePoint"
) as Marker3D


# =============================================================================
# CONFIGURATION
# =============================================================================

@export_group("Assembly Preview")

@export var preview_assembly_data: WeaponAssemblyData


# =============================================================================
# RUNTIME DATA
# =============================================================================

var weapon_data: WeaponData = null
var runtime_state: WeaponRuntimeState = null

var active_assembly_data: WeaponAssemblyData = null
var model_instance: Node3D = null


# =============================================================================
# INITIALIZATION
# =============================================================================

func _ready() -> void:
	_validate_scene_structure()

	if preview_assembly_data != null:
		setup_assembly_preview(preview_assembly_data)


func _validate_scene_structure() -> void:
	if assembly_root == null:
		push_error("[WeaponScene] AssemblyRoot не найден.")

	if base_part_mount == null:
		push_error("[WeaponScene] AssemblyRoot/BasePartMount не найден.")

	if hand_targets == null:
		push_error("[WeaponScene] HandTargets не найден.")

	if gameplay_nodes == null:
		push_error("[WeaponScene] GameplayNodes не найден.")

	if right_hand_target == null:
		push_error("[WeaponScene] RightHandTarget не найден.")

	if left_hand_target == null:
		push_error("[WeaponScene] LeftHandTarget не найден.")


# =============================================================================
# PUBLIC SETUP
# =============================================================================

func setup_weapon(
	data: WeaponData,
	state: WeaponRuntimeState = null
) -> void:
	if data == null:
		push_error("[WeaponScene] WeaponData не назначен.")
		return

	weapon_data = data
	runtime_state = state
	active_assembly_data = null

	if not _load_weapon_model():
		return

	_refresh_gameplay_nodes()
	_refresh_visual_state()


func setup_assembly_preview(
	assembly_data: WeaponAssemblyData
) -> bool:
	if assembly_data == null:
		push_error("[WeaponScene] AssemblyData не назначен.")
		return false

	if not is_instance_valid(base_part_mount):
		push_error("[WeaponScene] BasePartMount недоступен.")
		return false

	_clear_model()

	weapon_data = null
	runtime_state = null
	active_assembly_data = assembly_data

	var builder := WeaponAssemblyBuilder.new()

	model_instance = builder.build_assembly(
		active_assembly_data,
		base_part_mount
	)

	if model_instance == null:
		return false

	_refresh_gameplay_nodes()

	return true

func setup_runtime_weapon(
	state: WeaponRuntimeState
) -> bool:
	if state == null:
		push_error("[WeaponScene] RuntimeState не назначен.")
		return false

	if state.weapon_data == null:
		push_error("[WeaponScene] В RuntimeState отсутствует WeaponData.")
		return false

	if not state.weapon_data.is_modular:
		push_error(
			"[WeaponScene] Runtime-сборка пока поддерживает "
			+ "только модульное оружие."
		)
		return false

	if state.weapon_data.assembly_data == null:
		push_error(
			"[WeaponScene] В WeaponData отсутствует AssemblyData."
		)
		return false

	weapon_data = state.weapon_data
	runtime_state = state

	return setup_assembly_preview(
		state.weapon_data.assembly_data
	)

# =============================================================================
# MODEL LOADING
# =============================================================================

func _load_weapon_model() -> bool:
	if not is_instance_valid(base_part_mount):
		push_error("[WeaponScene] BasePartMount недоступен.")
		return false

	if weapon_data == null:
		push_error("[WeaponScene] WeaponData не назначен.")
		return false

	_clear_model()

	if weapon_data.is_modular:
		if weapon_data.assembly_data == null:
			push_error(
				"[WeaponScene] Для модульного оружия "
				+ "не назначен assembly_data."
			)
			return false

		active_assembly_data = weapon_data.assembly_data

		var builder := WeaponAssemblyBuilder.new()

		model_instance = builder.build_assembly(
			active_assembly_data,
			base_part_mount
		)

		return model_instance != null

	return _load_standalone_model()


func _load_standalone_model() -> bool:
	var packed_scene: PackedScene = weapon_data.world_model

	if packed_scene == null:
		var path: String = weapon_data.world_model_path

		if path.is_empty():
			push_error(
				"[WeaponScene] У цельного оружия не назначена модель."
			)
			return false

		if not ResourceLoader.exists(path):
			push_error(
				"[WeaponScene] Модель не найдена: " + path
			)
			return false

		packed_scene = load(path) as PackedScene

	if packed_scene == null:
		push_error(
			"[WeaponScene] Ресурс модели не является PackedScene."
		)
		return false

	var instance: Node = packed_scene.instantiate()

	if not instance is Node3D:
		push_error(
			"[WeaponScene] Корневой узел модели должен быть Node3D."
		)
		instance.queue_free()
		return false

	model_instance = instance as Node3D

	base_part_mount.add_child(model_instance)
	model_instance.transform = Transform3D.IDENTITY

	return true


func _clear_model() -> void:
	if is_instance_valid(model_instance):
		model_instance.queue_free()

	model_instance = null


# =============================================================================
# GAMEPLAY SOCKETS
# =============================================================================

func _refresh_gameplay_nodes() -> void:
	if not is_instance_valid(model_instance):
		return

	# Реальные имена Empty в моделях компонентов.
	_update_gameplay_point(
		"MuzzleSocket",
		muzzle_point
	)

	_update_gameplay_point(
		"MagSocket",
		magazine_point
	)

	# EjectionPort пока не привязываем:
	# подтверждённого Empty с таким именем в моделях нет.


func _update_gameplay_point(
	socket_name: String,
	target: Marker3D
) -> void:
	if not is_instance_valid(target):
		return

	var socket := _find_node_recursive(
		model_instance,
		socket_name
	)

	if socket == null:
		push_warning(
			"[WeaponScene] Сокет '%s' не найден."
			% socket_name
		)
		return

	if not socket is Node3D:
		push_warning(
			"[WeaponScene] Сокет '%s' не является Node3D."
			% socket_name
		)
		return

	target.global_transform = (
		socket as Node3D
	).global_transform


func _find_node_recursive(
	parent: Node,
	target_name: String
) -> Node:
	if parent.name == StringName(target_name):
		return parent

	for child: Node in parent.get_children():
		var result := _find_node_recursive(
			child,
			target_name
		)

		if result != null:
			return result

	return null


# =============================================================================
# VISUAL STATE
# =============================================================================

func _refresh_visual_state() -> void:
	if runtime_state == null:
		return

	# Визуальные состояния установленных компонентов
	# подключим отдельно.


# =============================================================================
# CLEANUP
# =============================================================================

func clear_weapon() -> void:
	_clear_model()

	weapon_data = null
	runtime_state = null
	active_assembly_data = null
