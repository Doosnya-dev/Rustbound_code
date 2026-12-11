extends RigidBody3D
class_name WorldItem

@export var item_data: Resource = null
@export var display_name: String = "ORBITAL HELMET MK-IV"
@export var item_category: String = "HELMET"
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
	mass = 1.6 if item_category == "HELMET" else (3.4 if item_category == "WEAPON" else 0.5)

	collision_layer = 2
	collision_mask = 1

	if visual_anchor and visual_anchor.get_child_count() == 0 and model_path != "" and ResourceLoader.exists(model_path):
		var scene: PackedScene = load(model_path)
		if scene:
			visual_anchor.add_child(scene.instantiate())

	_interactable = find_child("InteractableComponent", true, false)
	if not _interactable:
		for child in find_children("*", "", true, false):
			if child.has_signal("interacted"):
				_interactable = child
				break

	if _interactable:
		if item_category == "HELMET":
			_interactable.set("actions", [
				{"id": "equip", "label": "Надеть " + display_name, "hold_time": 0.5},
				{"id": "take", "label": "Взять " + display_name, "hold_time": 0.0}
			])
		else:
			_interactable.set("actions", [
				{"id": "take", "label": "Взять " + display_name, "hold_time": 0.0}
			])
		if not _interactable.is_connected("interacted", _on_interacted):
			_interactable.connect("interacted", _on_interacted)

func _apply_item_data(data: Resource) -> void:
	if "item_name" in data: display_name = data.item_name
	if "category" in data: item_category = data.category
	if "world_model_path" in data: model_path = data.world_model_path
	if "is_smart_helmet" in data: is_smart_helmet = data.is_smart_helmet
	if "weight" in data: mass = maxf(float(data.weight), 0.1)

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
	elif action_id == "take":
		queue_free()
