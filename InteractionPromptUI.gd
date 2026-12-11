extends Control

var _progress_shader: Shader = null
var _active_ring: ColorRect = null
var _smooth_screen_pos: Vector2 = Vector2.ZERO
var _first_frame: bool = true

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_shader = load("res://resources/shaders/radial_progress.gdshader")
	for child in get_children():
		child.visible = false

func update_world_position(cam: Camera3D, world_pos: Vector3) -> void:
	if not visible or not cam or cam.is_position_behind(world_pos):
		return
	var target_pos: Vector2 = cam.unproject_position(world_pos) + Vector2(18.0, -24.0)
	if _first_frame:
		_smooth_screen_pos = target_pos
		_first_frame = false
	else:
		_smooth_screen_pos = _smooth_screen_pos.lerp(target_pos, get_process_delta_time() * 25.0)
	global_position = _smooth_screen_pos

func update_prompt(item_title: String, actions: Array[Dictionary], selected_idx: int) -> void:
	if actions.is_empty():
		hide_prompt()
		return

	for child in get_children():
		if child.has_meta("dynamic_row"):
			child.queue_free()

	_active_ring = null
	visible = true
	_first_frame = true

	var header := Label.new()
	header.set_meta("dynamic_row", true)
	header.text = "▲ " + item_title
	header.position = Vector2(0, 0)
	header.add_theme_font_size_override("font_size", 12)
	header.add_theme_color_override("font_color", Color(0.92, 0.94, 0.96, 0.95))
	header.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	header.add_theme_constant_override("shadow_offset_x", 1)
	header.add_theme_constant_override("shadow_offset_y", 1)
	add_child(header)

	for i in actions.size():
		var act: Dictionary = actions[i]
		var is_selected: bool = (i == selected_idx)
		var hold_t: float = float(act.get("hold_time", 0.0))
		var row_y: float = 22.0 + i * 32.0

		var key_box := Panel.new()
		key_box.set_meta("dynamic_row", true)
		key_box.position = Vector2(0, row_y)
		key_box.size = Vector2(26, 26)
		key_box.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.09, 0.1, 0.85) if is_selected else Color(0.05, 0.05, 0.06, 0.5)
		style.border_color = Color(1.0, 1.0, 1.0, 0.95) if is_selected else Color(0.7, 0.7, 0.7, 0.45)
		style.set_border_width_all(2 if is_selected else 1)
		style.set_corner_radius_all(4)
		key_box.add_theme_stylebox_override("panel", style)
		add_child(key_box)

		if is_selected and hold_t > 0.0 and _progress_shader:
			var ring := ColorRect.new()
			ring.size = Vector2(26, 26)
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var mat := ShaderMaterial.new()
			mat.shader = _progress_shader
			ring.material = mat
			key_box.add_child(ring)
			_active_ring = ring

		var key_lbl := Label.new()
		key_lbl.text = "F"
		key_lbl.size = Vector2(26, 26)
		key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key_lbl.add_theme_font_size_override("font_size", 14)
		key_lbl.add_theme_color_override("font_color", Color.WHITE if is_selected else Color(0.75, 0.75, 0.75, 0.75))
		key_box.add_child(key_lbl)

		var act_lbl := Label.new()
		act_lbl.set_meta("dynamic_row", true)
		var label_text: String = str(act.get("label", "Взаимодействовать"))
		if hold_t > 0.0:
			label_text += " [УДЕРЖИВАЙТЕ]"
		act_lbl.text = label_text
		act_lbl.position = Vector2(34, row_y + 2)
		act_lbl.add_theme_font_size_override("font_size", 14)
		act_lbl.add_theme_color_override("font_color", Color.WHITE if is_selected else Color(0.75, 0.75, 0.75, 0.75))
		act_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		act_lbl.add_theme_constant_override("shadow_offset_x", 1)
		act_lbl.add_theme_constant_override("shadow_offset_y", 1)
		add_child(act_lbl)

func set_hold_progress(ratio: float) -> void:
	if _active_ring and _active_ring.material is ShaderMaterial:
		_active_ring.material.set_shader_parameter("progress", ratio)

func hide_prompt() -> void:
	visible = false
	_active_ring = null
