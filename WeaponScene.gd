
extends Node3D
class_name WeaponScene

# =============================================================================
# WeaponScene
# Универсальная сцена оружия.
#
# Отвечает за:
# - загрузку базовой модели оружия;
# - размещение модели в AssemblyRoot/BasePartMount;
# - хранение ссылок на WeaponData и WeaponRuntimeState;
# - обновление общих GameplayNodes по точкам установленной модели.
#
# Не отвечает за:
# - создание и подбор совместимых компонентов;
# - построение дерева модульной сборки;
# - расчёт характеристик оружия.
# =============================================================================


# =============================================================================
# SCENE REFERENCES
# =============================================================================

@onready var assembly_root: Node3D = get_node_or_null("AssemblyRoot") as Node3D
@onready var base_part_mount: Marker3D = get_node_or_null(
	"AssemblyRoot/BasePartMount"
) as Marker3D

@onready var hand_targets: Node3D = get_node_or_null("HandTargets") as Node3D
@onready var right_hand_target: Marker3D = get_node_or_null(
	"HandTargets/RightHandTarget"
) as Marker3D
@onready var left_hand_target: Marker3D = get_node_or_null(
	"HandTargets/LeftHandTarget"
) as Marker3D

@onready var gameplay_nodes: Node3D = get_node_or_null("GameplayNodes") as Node3D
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
# WEAPON DATA
# =============================================================================

var weapon_data: WeaponData = null
var runtime_state: WeaponRuntimeState = null

var model_instance: Node3D = null


# =============================================================================
# INITIALIZATION
# =============================================================================

func _ready() -> void:
	_validate_scene_structure()


func _validate_scene_structure() -> void:
	if assembly_root == null:
		push_error("WeaponScene: AssemblyRoot не найден.")

	if base_part_mount == null:
		push_error("WeaponScene: AssemblyRoot/BasePartMount не найден.")

	if hand_targets == null:
		push_error("WeaponScene: HandTargets не найден.")

	if gameplay_nodes == null:
		push_error("WeaponScene: GameplayNodes не найден.")


# =============================================================================
# PUBLIC SETUP
# =============================================================================

func setup_weapon(
	data: WeaponData,
	state: WeaponRuntimeState = null
) -> void:
	weapon_data = data
	runtime_state = state

	if not _load_weapon_model():
		return

	_refresh_gameplay_nodes()
	_refresh_visual_state()


# =============================================================================
# MODEL LOADING
# =============================================================================


func _load_weapon_model() -> bool:
	if not is_instance_valid(base_part_mount):
		push_error("WeaponScene: BasePartMount недоступен.")
		return false

	if weapon_data == null:
		push_error("WeaponScene: WeaponData не назначен.")
		return false

	_clear_model()

	# Модульное оружие собирается исключительно по паспорту.
	if weapon_data.is_modular:
		if weapon_data.assembly_data == null:
			push_error(
				"WeaponScene: для модульного оружия не назначен assembly_data."
			)
			return false

		var builder := WeaponAssemblyBuilder.new()

		model_instance = builder.build_assembly(
			weapon_data.assembly_data,
			base_part_mount
		)

		return model_instance != null

	# Цельное оружие использует обычную модель.
	return _load_standalone_model()


func _load_standalone_model() -> bool:
	var packed_scene: PackedScene = weapon_data.world_model

	if packed_scene == null:
		var path: String = weapon_data.world_model_path

		if path.is_empty():
			push_error(
				"WeaponScene: у цельного оружия не назначена модель."
			)
			return false

		if not ResourceLoader.exists(path):
			push_error("WeaponScene: модель не найдена: " + path)
			return false

		packed_scene = load(path) as PackedScene

	if packed_scene == null:
		push_error(
			"WeaponScene: ресурс модели не является PackedScene."
		)
		return false

	var instance: Node = packed_scene.instantiate()

	if not instance is Node3D:
		push_error(
			"WeaponScene: корневой узел модели должен быть Node3D."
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

	_update_gameplay_point("MuzzlePoint", muzzle_point)
	_update_gameplay_point("EjectionPort", ejection_port)
	_update_gameplay_point("MagazinePoint", magazine_point)


func _update_gameplay_point(
	socket_name: String,
	target: Marker3D
) -> void:
	if not is_instance_valid(target):
		return

	var socket := _find_node_recursive(model_instance, socket_name)

	if socket == null:
		return

	if not socket is Node3D:
		return

	var source := socket as Node3D

	# Переносим мировую позицию и ориентацию сокета
	# в общий GameplayNodes.
	target.global_transform = source.global_transform


func _find_node_recursive(
	parent: Node,
	target_name: String
) -> Node:
	for child in parent.get_children():
		if child.name == target_name:
			return child

		var result := _find_node_recursive(child, target_name)

		if result != null:
			return result

	return null


# =============================================================================
# VISUAL STATE
# =============================================================================

func _refresh_visual_state() -> void:
	if runtime_state == null:
		return

	# Здесь будут обновляться визуальные состояния
	# фактически установленных компонентов.
	#
	# Текущее состояние магазина хранится в WeaponRuntimeState.
	# Сам магазин должен отображаться как компонент сборки,
	# а не как отдельный статичный узел WeaponScene.
	pass


# =============================================================================
# CLEANUP
# =============================================================================

func clear_weapon() -> void:
	_clear_model()

	weapon_data = null
	runtime_state = null
