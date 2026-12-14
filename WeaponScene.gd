
extends Node3D
class_name WeaponScene

@onready var model_root: Node3D = get_node_or_null("Model") as Node3D

var weapon_data: WeaponData = null
var runtime_state: WeaponRuntimeState = null
var model_instance: Node3D = null


func setup_weapon(
	data: WeaponData,
	state: WeaponRuntimeState = null
) -> void:
	weapon_data = data
	runtime_state = state

	_load_weapon_model()
	_refresh_visual_state()


func _load_weapon_model() -> void:
	if model_root == null:
		push_error("WeaponScene: узел Model не найден.")
		return

	if weapon_data == null:
		push_error("WeaponScene: WeaponData не назначен.")
		return

	if is_instance_valid(model_instance):
		model_instance.queue_free()
		model_instance = null

	var packed_scene: PackedScene = weapon_data.world_model

	if packed_scene == null:
		var path: String = weapon_data.world_model_path

		if path.is_empty():
			push_error("WeaponScene: у оружия не назначены world_model и world_model_path.")
			return

		if not ResourceLoader.exists(path):
			push_error("WeaponScene: модель не найдена: " + path)
			return

		packed_scene = load(path) as PackedScene

	if packed_scene == null:
		push_error("WeaponScene: ресурс модели не является PackedScene.")
		return

	var instance: Node = packed_scene.instantiate()

	if not instance is Node3D:
		push_error("WeaponScene: корневой узел модели должен быть Node3D.")
		instance.queue_free()
		return

	model_instance = instance as Node3D
	model_root.add_child(model_instance)

func _refresh_visual_state() -> void:
	if runtime_state == null:
		return

	var magazine_node := get_node_or_null("Magazine") as Node3D

	if magazine_node != null:
		magazine_node.visible = runtime_state.current_magazine != null
