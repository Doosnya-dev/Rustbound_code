extends Node
class_name WeaponModdingSystem

signal part_detached(part_id: String)
signal part_attached(part_id: String)

var weapon_ctrl: Node = null
var camera: Camera3D = null
var is_active: bool = false

var _part_areas: Dictionary = {} 
var _hovered_mesh: MeshInstance3D = null
var _orig_materials: Dictionary = {}

const MOD_LAYER_BIT = 512 # 10-й слой коллизий

func setup(controller: Node, cam: Camera3D):
	weapon_ctrl = controller
	camera = cam
	_register_all_parts()

func set_active(active: bool):
	is_active = active
	if not is_active:
		_clear_highlight()

func _register_all_parts():
	if not weapon_ctrl or not weapon_ctrl.ak_root: return
	if weapon_ctrl.mesh_magazine:
		_create_part_hitbox("magazine", weapon_ctrl.mesh_magazine)

func _create_part_hitbox(part_id: String, mesh: MeshInstance3D):
	var area = Area3D.new()
	area.name = "ModArea_" + part_id
	area.collision_layer = MOD_LAYER_BIT
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	
	var col = CollisionShape3D.new()
	var box = BoxShape3D.new()
	var aabb = mesh.get_aabb()
	# Делаем зону захвата чуть больше самого меша для удобства клика
	box.size = aabb.size * 1.3
	col.shape = box
	col.position = aabb.get_center()
	
	area.add_child(col)
	mesh.add_child(area)
	_part_areas[area] = {"id": part_id, "mesh": mesh}
	print("[Modding] Зарегистрирована деталь: ", part_id, " | Размер хитбокса: ", box.size)

func _process(_delta):
	if not is_active or not camera: return
	_update_hover()

func _input(event): # Используем _input вместо _unhandled_input, чтобы UI не перехватывал клик
	if not is_active: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_handle_click()
		get_viewport().set_input_as_handled()

func _update_hover():
	var mouse_pos = get_viewport().get_mouse_position()
	var origin = camera.project_ray_origin(mouse_pos)
	var end = origin + camera.project_ray_normal(mouse_pos) * 5.0
	var query = PhysicsRayQueryParameters3D.create(origin, end, MOD_LAYER_BIT)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	
	var hit = camera.get_world_3d().direct_space_state.intersect_ray(query)
	var new_mesh: MeshInstance3D = null
	if hit and _part_areas.has(hit.collider):
		new_mesh = _part_areas[hit.collider]["mesh"]
	
	if new_mesh != _hovered_mesh:
		_clear_highlight()
		_hovered_mesh = new_mesh
		if _hovered_mesh:
			_apply_highlight(_hovered_mesh)
			print("[Modding] Наведено на: ", _hovered_mesh.name)

func _apply_highlight(mesh: MeshInstance3D):
	_orig_materials[mesh] = mesh.material_overlay
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.2, 0.9, 0.5, 0.45)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material_overlay = mat

func _clear_highlight():
	if _hovered_mesh and is_instance_valid(_hovered_mesh):
		_hovered_mesh.material_overlay = _orig_materials.get(_hovered_mesh, null)
	_hovered_mesh = null

func _handle_click():
	if not _hovered_mesh: return
	for area in _part_areas:
		if _part_areas[area]["mesh"] == _hovered_mesh:
			_toggle_part(_part_areas[area]["id"])
			return

func _toggle_part(part_id: String):
	var w: WeaponData = weapon_ctrl.current_weapon
	if not w: return
	if part_id == "magazine":
		if w.current_magazine != null:
			var mag = w.current_magazine
			w.current_magazine = null
			if weapon_ctrl.player_state:
				weapon_ctrl.player_state.inventory.add_item(mag)
			weapon_ctrl.animate_mag_detach()
			part_detached.emit("magazine")
			print("[Modding] Магазин снят!")
		else:
			var found_mag = _find_mag_in_inventory()
			if found_mag:
				weapon_ctrl.player_state.inventory.items.erase(found_mag)
				w.current_magazine = found_mag
				weapon_ctrl.animate_mag_attach()
				part_attached.emit("magazine")
				print("[Modding] Магазин установлен!")

func _find_mag_in_inventory() -> MagazineData:
	if not weapon_ctrl.player_state: return null
	for item in weapon_ctrl.player_state.inventory.items:
		if item is MagazineData: return item
	return null
