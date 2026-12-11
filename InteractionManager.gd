extends Node

@export var interact_ray: RayCast3D

var _current_target: Node = null
var _target_node_3d: Node3D = null
var _selected_action_idx: int = 0
var _hold_timer: float = 0.0
var _is_holding: bool = false

var _ui_layer: CanvasLayer
var _popup_root: Control
var _active_ring: ColorRect
var _ring_shader: Shader

func _ready() -> void:
	_ring_shader = load("res://resources/shaders/radial_progress.gdshader")
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 10
	add_child(_ui_layer)

	_popup_root = Control.new()
	_popup_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup_root.visible = false
	_ui_layer.add_child(_popup_root)

func is_intercepting_scroll() -> bool:
	if not _current_target:
		return false
	var actions: Array = _current_target.get_actions() if _current_target.has_method("get_actions") else []
	return actions.size() > 1

func _unhandled_input(event: InputEvent) -> void:
	if not _current_target:
		return

	var actions: Array = _current_target.get_actions() if _current_target.has_method("get_actions") else []
	if actions.size() > 1 and event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_selected_action_idx = (_selected_action_idx + 1) % actions.size()
			_reset_hold()
			_rebuild_popup()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_selected_action_idx = (_selected_action_idx - 1 + actions.size()) % actions.size()
			_reset_hold()
			_rebuild_popup()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not interact_ray:
		_clear_target()
		return

	var found_comp: Node = null
	var found_3d: Node3D = null

	if interact_ray.is_colliding():
		var col: Node = interact_ray.get_collider()
		if col:
			found_comp = col.get_node_or_null("InteractableComponent")
			if not found_comp:
				found_comp = col.find_child("InteractableComponent", true, false)
			if found_comp:
				found_3d = col as Node3D

	if found_comp != _current_target:
		_current_target = found_comp
		_target_node_3d = found_3d
		_selected_action_idx = 0
		_reset_hold()
		_rebuild_popup()

	if not _current_target or not is_instance_valid(_target_node_3d):
		return

	var cam := get_viewport().get_camera_3d()
	if cam:
		var world_anchor: Vector3 = _target_node_3d.global_position + Vector3(0.0, 0.16, 0.0)
		if cam.is_position_behind(world_anchor):
			_popup_root.visible = false
		else:
			_popup_root.visible = true
			_popup_root.position = cam.unproject_position(world_anchor) + Vector2(14.0, -28.0)

	var actions: Array = _current_target.get_actions() if _current_target.has_method("get_actions") else []
	if actions.is_empty():
		return

	var current_action: Dictionary = actions[_selected_action_idx]
	var required_hold: float = float(current_action.get("hold_time", 0.0))
	var interact_held: bool = Input.is_action_pressed("interact") or Input.is_key_pressed(KEY_F)

	if interact_held:
		if required_hold <= 0.0:
			if not _is_holding:
				_is_holding = true
				if _current_target.has_method("trigger_action"):
					_current_target.trigger_action(_selected_action_idx, get_parent())
		else:
			_is_holding = true
			_hold_timer += delta
			var ratio: float = clampf(_hold_timer / required_hold, 0.0, 1.0)
			if _active_ring and _active_ring.material is ShaderMaterial:
				_active_ring.material.set_shader_parameter("progress", ratio)

			if ratio >= 1.0:
				if _current_target.has_method("trigger_action"):
					_current_target.trigger_action(_selected_action_idx, get_parent())
				_reset_hold()
	else:
		if _is_holding:
			_reset_hold()

func _clear_target() -> void:
	if _current_target != null:
		_current_target = null
		_target_node_3d = null
		_reset_hold()
	if _popup_root:
		_popup_root.visible = false

func _reset_hold() -> void:
	_is_holding = false
	_hold_timer = 0.0
	if _active_ring and _active_ring.material is ShaderMaterial:
		_active_ring.material.set_shader_parameter("progress", 0.0)

func _rebuild_popup() -> void:
	for c in _popup_root.get_children():
		c.queue_free()
	_active_ring = null

	if not _current_target or not is_instance_valid(_target_node_3d):
		_popup_root.visible = false
		return

	var actions: Array = _current_target.get_actions() if _current_target.has_method("get_actions") else []
	if actions.is_empty():
		_popup_root.visible = false
		return

	_popup_root.visible = true
	var title: String = _target_node_3d.display_name if "display_name" in _target_node_3d else _target_node_3d.name

	var header := Label.new()
	header.text = "▲ " + title.to_upper()
	header.position = Vector2.ZERO
	header.add_theme_font_size_override("font_size", 12)
	header.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95, 0.95))
	header.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	header.add_theme_constant_override("shadow_offset_x", 1)
	header.add_theme_constant_override("shadow_offset_y", 1)
	_popup_root.add_child(header)

	for i in actions.size():
		var act: Dictionary = actions[i]
		var is_sel: bool = (i == _selected_action_idx)
		var hold_t: float = float(act.get("hold_time", 0.0))
		var y_pos: float = 20.0 + i * 30.0

		var box := Panel.new()
		box.position = Vector2(0, y_pos)
		box.size = Vector2(24, 24)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.07, 0.08, 0.85) if is_sel else Color(0.04, 0.04, 0.05, 0.45)
		sb.border_color = Color(1, 1, 1, 0.95) if is_sel else Color(0.7, 0.7, 0.7, 0.4)
		sb.set_border_width_all(2 if is_sel else 1)
		sb.set_corner_radius_all(4)
		box.add_theme_stylebox_override("panel", sb)
		_popup_root.add_child(box)

		if is_sel and hold_t > 0.0 and _ring_shader is Shader:
			var ring := ColorRect.new()
			ring.color = Color(1.0, 1.0, 1.0, 0.0)
			ring.position = Vector2.ZERO
			ring.size = Vector2(24, 24)
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var mat := ShaderMaterial.new()
			mat.shader = _ring_shader
			ring.material = mat
			box.add_child(ring)
			_active_ring = ring

		var key_lbl := Label.new()
		key_lbl.text = "F"
		key_lbl.size = Vector2(24, 24)
		key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key_lbl.add_theme_font_size_override("font_size", 13)
		key_lbl.add_theme_color_override("font_color", Color.WHITE if is_sel else Color(0.7, 0.7, 0.7, 0.7))
		box.add_child(key_lbl)

		var act_lbl := Label.new()
		var txt: String = str(act.get("label", "Взаимодействовать"))
		if hold_t > 0.0:
			txt += " [УДЕРЖ.]"
		act_lbl.text = txt
		act_lbl.position = Vector2(32, y_pos + 2)
		act_lbl.add_theme_font_size_override("font_size", 13)
		act_lbl.add_theme_color_override("font_color", Color.WHITE if is_sel else Color(0.7, 0.7, 0.7, 0.7))
		act_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		act_lbl.add_theme_constant_override("shadow_offset_x", 1)
		act_lbl.add_theme_constant_override("shadow_offset_y", 1)
		_popup_root.add_child(act_lbl)
