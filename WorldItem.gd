
extends RigidBody3D
class_name WorldItem


@export var item_data: Resource = null

# Резервное имя, если паспорт не назначен.
@export var item_name: String = "ORBITAL HELMET MK-IV"

@export var item_category: String = "HELMET"

# Старый путь к модели. Оставлен для совместимости.
@export_file("*.glb", "*.gltf") var model_path: String = ""

@export var eye_offset: Vector3 = Vector3(0.0, -0.12, 0.04)
@export var is_smart_helmet: bool = true


@onready var visual_anchor: Node3D = get_node_or_null("VisualAnchor")

var _interactable: Node = null


func _ready() -> void:
	if item_data:
		_apply_item_data(item_data)

	add_to_group("ar_trackable")

	continuous_cd = true
	can_sleep = true

	# Сначала определяем категорию, затем базовую массу.
	if item_category == "HELMET":
		mass = 1.6
	elif item_category == "WEAPON":
		mass = 3.4
	else:
		mass = 0.5

	# Вес из паспорта имеет приоритет над базовой массой.
	if item_data and "weight" in item_data:
		mass = maxf(float(item_data.weight), 0.1)

	collision_layer = 2
	collision_mask = 1

	_load_visual()

	_interactable = find_child("InteractableComponent", true, false)

	if not _interactable:
		for child in find_children("*", "", true, false):
			if child.has_signal("interacted"):
				_interactable = child
				break

	if _interactable:
		if item_category == "HELMET":
			_interactable.set("actions", [
				{
					"id": "equip",
					"label": "Надеть " + item_name,
					"hold_time": 0.5
				},
				{
					"id": "take",
					"label": "Взять " + item_name,
					"hold_time": 0.0
				}
			])
		else:
			_interactable.set("actions", [
				{
					"id": "take",
					"label": "Взять " + item_name,
					"hold_time": 0.0
				}
			])

		if not _interactable.is_connected("interacted", _on_interacted):
			_interactable.connect("interacted", _on_interacted)


func _apply_item_data(data: Resource) -> void:
	# Новое имя имеет приоритет.
	if "item_name" in data and not data.item_name.is_empty():
		item_name = data.item_name
	elif "display_name" in data and not data.display_name.is_empty():
		item_name = data.display_name

	if "category" in data and not data.category.is_empty():
		item_category = data.category

	if "world_model_path" in data and not data.world_model_path.is_empty():
		model_path = data.world_model_path

	if "is_smart_helmet" in data:
		is_smart_helmet = data.is_smart_helmet

	# Если модель задана PackedScene, сохраняем её путь
	# для совместимости со старой системой шлема.
	if "world_model" in data and data.world_model:
		if data.world_model.resource_path != "":
			model_path = data.world_model.resource_path

func _load_visual() -> void:
	if visual_anchor == null:
		return

	if visual_anchor.get_child_count() > 0:
		return

	var scene: PackedScene = null

	if item_data is WeaponData:
		scene = item_data.weapon_scene
	elif item_data and "world_model" in item_data:
		scene = item_data.world_model

	if scene == null and model_path != "":
		if ResourceLoader.exists(model_path):
			var loaded_resource: Resource = load(model_path)
			if loaded_resource is PackedScene:
				scene = loaded_resource

	if scene == null:
		push_warning("WorldItem: для предмета %s не назначена сцена модели." % item_name)
		return

	var instance: Node = scene.instantiate()
	visual_anchor.add_child(instance)

	if item_data is WeaponData:
		if instance.has_method("setup_weapon"):
			instance.call("setup_weapon", item_data, null)
		else:
			push_error("WorldItem: WeaponScene не содержит метода setup_weapon().")

func _on_interacted(action_id: String, interactor: Node) -> void:
	if action_id == "equip" and item_category == "HELMET":
		var rig: Node = null

		if interactor:
			rig = interactor.find_child("HeadgearRig", true, false)

		if not rig and get_tree().current_scene:
			rig = get_tree().current_scene.find_child("HeadgearRig", true, false)

		if rig and rig.has_method("equip_headgear"):
			rig.equip_headgear(model_path, eye_offset, is_smart_helmet)

		queue_free()
		return

	if action_id == "take":
		# Оружие передаётся непосредственно в WeaponController.
		if item_data is WeaponData:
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

			if not controller.take_world_weapon(weapon, self):
				return

			# WorldItem удаляется только после успешной передачи.
			queue_free()
			return

		# Поведение остальных предметов пока оставлено прежним.
		queue_free()
