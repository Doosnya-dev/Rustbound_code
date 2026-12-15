
extends RigidBody3D
class_name WorldItem


@export var item_data: Resource = null

@export var item_name: String = "ORBITAL HELMET MK-IV"
@export var item_category: String = "HELMET"

@export_file("*.glb", "*.gltf") var model_path: String = ""

@export var eye_offset: Vector3 = Vector3(0.0, -0.12, 0.04)
@export var is_smart_helmet: bool = true


@onready var visual_anchor: Node3D = get_node_or_null("VisualAnchor")

var _interactable: Node = null


func _ready() -> void:
	if item_data != null:
		_apply_item_data(item_data)

	_resolve_item_category()

	add_to_group("ar_trackable")

	continuous_cd = true
	can_sleep = true

	match item_category:
		"HELMET":
			mass = 1.6
		"WEAPON":
			mass = 3.4
		_:
			mass = 0.5

	if item_data != null and "weight" in item_data:
		mass = maxf(float(item_data.weight), 0.1)

	collision_layer = 2
	collision_mask = 1

	_load_visual()
	_setup_interaction()


func _resolve_item_category() -> void:
	# Тип ресурса оружия имеет безусловный приоритет.
	if item_data is WeaponData:
		item_category = "WEAPON"
		return

	if item_data != null:
		if "category" in item_data:
			var data_category: String = str(item_data.category).to_upper()

			if not data_category.is_empty():
				item_category = data_category


func _apply_item_data(data: Resource) -> void:
	if data == null:
		return

	if "item_name" in data and not str(data.item_name).is_empty():
		item_name = str(data.item_name)
	elif "display_name" in data and not str(data.display_name).is_empty():
		item_name = str(data.display_name)

	if "category" in data and not str(data.category).is_empty():
		item_category = str(data.category).to_upper()

	if "world_model_path" in data and not str(data.world_model_path).is_empty():
		model_path = str(data.world_model_path)

	if "is_smart_helmet" in data:
		is_smart_helmet = bool(data.is_smart_helmet)

	if "world_model" in data and data.world_model != null:
		if data.world_model.resource_path != "":
			model_path = data.world_model.resource_path


func _setup_interaction() -> void:
	_interactable = find_child(
		"InteractableComponent",
		true,
		false
	)

	if _interactable == null:
		for child in find_children("*", "", true, false):
			if child.has_signal("interacted"):
				_interactable = child
				break

	if _interactable == null:
		push_warning(
			"[WorldItem] InteractableComponent не найден: %s"
			% item_name
		)
		return

	var actions: Array[Dictionary] = []

	if item_category == "WEAPON":
		actions.append({
			"id": "take",
			"label": "Поднять оружие",
			"hold_time": 0.0
		})

	elif item_category == "HELMET":
		actions.append({
			"id": "equip",
			"label": "Надеть " + item_name,
			"hold_time": 0.5
		})
		actions.append({
			"id": "take",
			"label": "Взять " + item_name,
			"hold_time": 0.0
		})

	else:
		actions.append({
			"id": "take",
			"label": "Взять " + item_name,
			"hold_time": 0.0
		})

	_interactable.set("actions", actions)

	if not _interactable.is_connected(
		"interacted",
		_on_interacted
	):
		_interactable.connect(
			"interacted",
			_on_interacted
		)


func _load_visual() -> void:
	if visual_anchor == null:
		push_error(
			"[WorldItem] VisualAnchor отсутствует: %s"
			% item_name
		)
		return

	if visual_anchor.get_child_count() > 0:
		return

	var scene: PackedScene = null

	if item_data is WeaponData:
		scene = (item_data as WeaponData).weapon_scene

	elif item_data != null and "world_model" in item_data:
		scene = item_data.world_model as PackedScene

	if scene == null and not model_path.is_empty():
		if ResourceLoader.exists(model_path):
			var loaded_resource: Resource = load(model_path)

			if loaded_resource is PackedScene:
				scene = loaded_resource as PackedScene

	if scene == null:
		push_warning(
			"[WorldItem] Для предмета %s не назначена сцена модели."
			% item_name
		)
		return

	var instance: Node = scene.instantiate()
	visual_anchor.add_child(instance)

	if item_data is WeaponData:
		if instance.has_method("setup_weapon"):
			instance.call(
				"setup_weapon",
				item_data,
				null
			)
		else:
			push_error(
				"[WorldItem] WeaponScene не содержит setup_weapon()."
			)


func _on_interacted(
	action_id: String,
	interactor: Node
) -> void:
	if action_id == "equip":
		if item_category != "HELMET":
			return

		_equip_helmet(interactor)
		return

	if action_id != "take":
		return

	if item_category == "WEAPON":
		_take_weapon(interactor)
		return

	# Временное поведение для предметов без системы физического
	# инвентаря. Здесь предметы пока не передаются в руки.
	queue_free()


func _equip_helmet(interactor: Node) -> void:
	var rig: Node = null

	if interactor != null:
		rig = interactor.find_child(
			"HeadgearRig",
			true,
			false
		)

	if rig == null and get_tree().current_scene != null:
		rig = get_tree().current_scene.find_child(
			"HeadgearRig",
			true,
			false
		)

	if rig == null:
		push_warning("[WorldItem] HeadgearRig не найден.")
		return

	if not rig.has_method("equip_headgear"):
		push_warning("[WorldItem] HeadgearRig не поддерживает equip_headgear().")
		return

	rig.call(
		"equip_headgear",
		model_path,
		eye_offset,
		is_smart_helmet
	)

	queue_free()


func _take_weapon(interactor: Node) -> void:
	if interactor == null:
		push_warning("[WorldItem] Не удалось определить игрока.")
		return

	var controller := interactor.find_child(
		"WeaponController",
		true,
		false
	) as WeaponController

	if controller == null:
		push_warning("[WorldItem] WeaponController игрока не найден.")
		return

	var weapon: WeaponData = item_data as WeaponData

	if weapon == null:
		push_error("[WorldItem] item_data не является WeaponData.")
		return

	if not controller.take_world_weapon(weapon, self):
		return

	# Удаляем физический предмет только после успешной передачи модели.
	queue_free()
