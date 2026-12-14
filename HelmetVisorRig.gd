
extends Node3D

@export var visor_viewport: SubViewport
@export var ar_scan_radius: float = 20.0

@export var reboot_test_key: Key = KEY_R
@export var wipe_visor_key: Key = KEY_G
@export var bio_reset_key: Key = KEY_B

@export_range(0.0, 100.0) var battery_charge: float = 100.0
@export var battery_drain_per_min: float = 1.5
@export_range(0.0, 100.0) var lens_cleanliness: float = 100.0

@export var is_bio_locked: bool = false
@export var is_jammed_by_ew: bool = false

@export_group("Team-Link")
@export var team_link_enabled: bool = true
@export var team_link_disabled_by_ew: bool = true
@export var ally_helmet_uuids: Array[String] = []

@export_group("AR Colors")
@export var ally_color: Color = Color(0.15, 1.0, 0.25, 1.0)
@export var item_color: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var danger_color: Color = Color(1.0, 0.12, 0.08, 1.0)
@export var system_color: Color = Color(0.45, 0.95, 1.0, 1.0)

@export_group("AR Appearance")
@export_range(1.0, 5.0) var ar_box_border_width: float = 2.0
@export_range(10, 32) var ar_label_font_size: int = 18
@export var ar_label_outline_size: int = 4

var is_display_powered: bool = true
var is_visor_down: bool = true

var _has_smart_visor: bool = false
var _power_anim: float = 0.0

var _glass_mesh: MeshInstance3D = null
var _fp_glass_mesh: MeshInstance3D = null
var _tp_glass_mesh: MeshInstance3D = null

var _fp_model: Node3D = null
var _tp_model: Node3D = null

var _cam: Camera3D = null

var _ar_boxes: Dictionary = {}
var _bbox_mat: ShaderMaterial = null
var _visor_shader: Shader = null

var _hud_root: Control = null

var _lbl_top: Label = null
var _reticle: ColorRect = null
var _lbl_range: Label = null

var _console_panel: Control = null
var _lbl_console: Label = null

var _lbl_left_optics: Label = null
var _lbl_right_ctrl: Label = null
var _lbl_bio: RichTextLabel = null
var _lbl_right_med: Label = null

var _hud_font: SystemFont = null

var _boot_queue: Array[Dictionary] = []
var _boot_idx: int = 0
var _char_idx: int = 0

var _type_timer: float = 0.0
var _close_timer: float = 0.0

var _completed_lines: Array[String] = []

var _ar_scanner_ready: bool = false
var _cached_player_state: PlayerState = null

const HUD_SCALE: float = 1.666667
const HUD_PIVOT: Vector2 = Vector2(1600.0, 900.0)


func _ready() -> void:
	visible = false

	_cam = get_viewport().get_camera_3d()

	if not visor_viewport:
		visor_viewport = get_node_or_null("SubViewport") as SubViewport

	var bbox_sh = load("res://resources/shaders/ar_bbox.gdshader")

	if bbox_sh:
		_bbox_mat = ShaderMaterial.new()
		_bbox_mat.shader = bbox_sh

	_visor_shader = load("res://resources/shaders/hex_cells_visor.gdshader")

	_hud_font = SystemFont.new()
	_hud_font.font_names = PackedStringArray([
		"Consolas",
		"DejaVu Sans Mono",
		"Courier New",
		"Monospace"
	])
	_hud_font.font_weight = 600
	_hud_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	_hud_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

	if visor_viewport:
		visor_viewport.size = Vector2i(3200, 1800)
		visor_viewport.transparent_bg = true
		visor_viewport.msaa_2d = Viewport.MSAA_DISABLED
		visor_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

		_build_visor_hud()

	call_deferred("_register_scene_trackables")


func _find_player_state() -> PlayerState:
	if Engine.has_singleton("PlayerManager"):
		var pm = Engine.get_singleton("PlayerManager")

		if pm and pm.has_method("get_my_state"):
			var result = pm.get_my_state()

			if result is PlayerState:
				_cached_player_state = result
				return result

	var pm_node = get_node_or_null("/root/PlayerManager")

	if pm_node and pm_node.has_method("get_my_state"):
		var result = pm_node.get_my_state()

		if result is PlayerState:
			_cached_player_state = result
			return result

	return _cached_player_state


func _register_scene_trackables() -> void:
	var root := get_tree().current_scene

	if not root:
		return

	for node in root.find_children("*", "Node3D", true, false):
		if node.is_in_group("equipped_gear"):
			continue

		var n_low := node.name.to_lower()

		if (
			"worlditem" in n_low
			or "item" in n_low
			or "helmet" in n_low
			or "pickup" in n_low
		):
			if not node.is_in_group("ar_trackable"):
				node.add_to_group("ar_trackable")


func _build_visor_hud() -> void:
	if _hud_root and is_instance_valid(_hud_root):
		_hud_root.queue_free()

	_hud_root = Control.new()
	_hud_root.size = Vector2(3200, 1800)
	_hud_root.pivot_offset = HUD_PIVOT
	_hud_root.scale = Vector2(HUD_SCALE, HUD_SCALE)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	visor_viewport.add_child(_hud_root)

	var col := system_color
	var dim_col := Color(0.52, 0.98, 1.0, 1.0)

	_build_transparent_terminal(
		Vector2(950, 570),
		Vector2(260, 210),
		col
	)

	_lbl_left_optics = _make_hud_lbl(
		Vector2(950, 620),
		11,
		col
	)
	_lbl_left_optics.size = Vector2(260, 100)

	_lbl_top = _make_hud_lbl(
		Vector2(1345, 635),
		13,
		col
	)
	_lbl_top.size = Vector2(500, 28)
	_lbl_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_lbl_bio = RichTextLabel.new()
	_lbl_bio.position = Vector2(1475, 1095)
	_lbl_bio.size = Vector2(500, 150)
	_lbl_bio.bbcode_enabled = true
	_lbl_bio.fit_content = false
	_lbl_bio.scroll_active = false
	_lbl_bio.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _hud_font:
		_lbl_bio.add_theme_font_override("normal_font", _hud_font)

	_lbl_bio.add_theme_font_size_override("normal_font_size", 14)
	_lbl_bio.add_theme_color_override(
		"default_color",
		Color.WHITE
	)

	_hud_root.add_child(_lbl_bio)

	_reticle = ColorRect.new()
	_reticle.size = Vector2(3, 3)
	_reticle.position = Vector2(1599, 899)
	_reticle.color = col
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_hud_root.add_child(_reticle)

	_lbl_range = _make_hud_lbl(
		Vector2(1612, 890),
		13,
		dim_col
	)

	_lbl_right_ctrl = _make_hud_lbl(
		Vector2(1945, 620),
		11,
		col
	)
	_lbl_right_ctrl.size = Vector2(260, 100)

	_lbl_right_med = _make_hud_lbl(
		Vector2(2095, 720),
		11,
		dim_col
	)
	_lbl_right_med.size = Vector2(280, 200)

	_reset_modules_visibility()

func _build_transparent_terminal(
	pos: Vector2,
	sz: Vector2,
	col: Color
) -> void:
	_console_panel = Control.new()
	_console_panel.position = pos
	_console_panel.size = sz
	_console_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_hud_root.add_child(_console_panel)

	var corner_len := 18.0
	var line_w := 2.0

	var corners := [
		[Vector2(0, 0), Vector2(corner_len, line_w)],
		[Vector2(0, 0), Vector2(line_w, corner_len)],
		[Vector2(sz.x - corner_len, 0), Vector2(corner_len, line_w)],
		[Vector2(sz.x - line_w, 0), Vector2(line_w, corner_len)],
		[Vector2(0, sz.y - line_w), Vector2(corner_len, line_w)],
		[Vector2(0, sz.y - corner_len), Vector2(line_w, corner_len)],
		[Vector2(sz.x - corner_len, sz.y - line_w), Vector2(corner_len, line_w)],
		[Vector2(sz.x - line_w, sz.y - corner_len), Vector2(line_w, corner_len)]
	]

	for c in corners:
		var bar := ColorRect.new()
		bar.position = c[0]
		bar.size = c[1]
		bar.color = col
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

		_console_panel.add_child(bar)

	_lbl_console = Label.new()
	_lbl_console.position = Vector2(10, 8)
	_lbl_console.size = Vector2(sz.x - 20, sz.y - 16)
	_lbl_console.clip_text = true

	if _hud_font:
		_lbl_console.add_theme_font_override("font", _hud_font)

	_lbl_console.add_theme_font_size_override("font_size", 12)
	_lbl_console.add_theme_color_override(
		"font_color",
		Color(0.65, 0.98, 1.0, 1.0)
	)
	_lbl_console.add_theme_color_override(
		"font_outline_color",
		Color(0.0, 0.02, 0.04, 1.0)
	)
	_lbl_console.add_theme_constant_override("outline_size", 2)

	_console_panel.add_child(_lbl_console)


func _make_hud_lbl(
	pos: Vector2,
	fsize: int,
	col: Color
) -> Label:
	var l := Label.new()

	l.position = pos

	if _hud_font:
		l.add_theme_font_override("font", _hud_font)

	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override(
		"font_outline_color",
		Color(0.0, 0.0, 0.0, 1.0)
	)
	l.add_theme_constant_override("outline_size", 3)

	_hud_root.add_child(l)

	return l


func _reset_modules_visibility() -> void:
	_ar_scanner_ready = false

	if _lbl_top:
		_lbl_top.visible = false

	if _lbl_left_optics:
		_lbl_left_optics.visible = false

	if _lbl_right_ctrl:
		_lbl_right_ctrl.visible = false

	if _lbl_bio:
		_lbl_bio.visible = false

	if _lbl_right_med:
		_lbl_right_med.visible = false

	if _reticle:
		_reticle.visible = false

	if _lbl_range:
		_lbl_range.visible = false

	_hide_all_boxes()


func _start_boot_sequence() -> void:
	_power_anim = 0.0

	_boot_idx = 0
	_char_idx = 0

	_type_timer = 0.0
	_close_timer = 0.0

	_completed_lines = [
		"MK-IV VISOR OS // v8.47",
		"BAT: %d%% | LENS: %d%%" % [
			int(round(battery_charge)),
			int(round(lens_cleanliness))
		],
		"\\\\Visor\\SYS\\BOOT\\"
	]

	if is_bio_locked:
		_boot_queue = [
			{"text": "0x01 HEX_MATRIX_CAL.. [OK]", "mod": ""},
			{"text": "0x04 BIO_AUTH_CHECK.. [ERR]", "mod": "ctrl"},
			{"text": "OWNER MISMATCH // LOCKED", "mod": ""}
		]
	else:
		_boot_queue = [
			{"text": "0x01 HEX_MATRIX_CAL.. [OK]", "mod": ""},
			{"text": "0x04 GYRO_COMPASS.... [OK]", "mod": "compass"},
			{"text": "0x08 NEURAL_BIOLINK.. [OK]", "mod": "bio"},
			{"text": "0x0C LIDAR_RANGEFND.. [OK]", "mod": "range"},
			{"text": "0x10 ORGAN_DIAG_BUS.. [OK]", "mod": "med"},
			{"text": "0x14 SYS_CONTROLS.... [OK]", "mod": "ctrl"},
			{"text": "0x18 AR_AABB_TRACK... [OK]", "mod": "ar"}
		]

	if _console_panel:
		_console_panel.visible = true

	if _lbl_console:
		_lbl_console.text = "\n".join(_completed_lines)

	_reset_modules_visibility()

	_set_visor_power_progress(0.0)


func _set_visor_power_progress(value: float) -> void:
	for mesh in [_fp_glass_mesh, _tp_glass_mesh]:
		if not mesh:
			continue

		if not is_instance_valid(mesh):
			continue

		var mat := mesh.material_override as ShaderMaterial

		if mat:
			mat.set_shader_parameter("power_progress", value)


func equip_headgear(
	model_path: String,
	_eye_offset: Vector3 = Vector3.ZERO,
	is_smart: bool = false
) -> void:
	unequip_headgear()

	if model_path == "" or not ResourceLoader.exists(model_path):
		return

	var scene: PackedScene = load(model_path)

	if not scene:
		return

	if not _cam:
		_cam = get_viewport().get_camera_3d()

	if _cam:
		_fp_model = scene.instantiate()

		_fp_model.rotation_degrees = Vector3(
			0.0,
			180.0,
			0.0
		)

		_fp_model.position = Vector3(
			0.0,
			-0.020,
			0.09
		)

		_cam.add_child(_fp_model)

		_setup_model(
			_fp_model,
			4,
			is_smart,
			true
		)

	_tp_model = scene.instantiate()
	_tp_model.scale = Vector3.ONE * 1.14
	_tp_model.position = Vector3(-0.012, -0.075, -0.145)

	add_child(_tp_model)

	_setup_model(
		_tp_model,
		2,
		is_smart,
		false
	)

	_has_smart_visor = is_smart
	is_display_powered = battery_charge > 0.0
	is_visor_down = true

	visible = true

	if _fp_glass_mesh:
		_fp_glass_mesh.visible = true

	if _tp_glass_mesh:
		_tp_glass_mesh.visible = true

	if is_smart and is_display_powered:
		_start_boot_sequence()
	else:
		_power_anim = 1.0 if not is_smart else 0.0
		_set_visor_power_progress(_power_anim)

	if _hud_root:
		_hud_root.visible = is_smart and is_display_powered

	_register_scene_trackables()


func _setup_model(
	model: Node3D,
	layer_mask: int,
	is_smart: bool,
	is_fp: bool
) -> void:
	model.add_to_group("equipped_gear")

	for col in model.find_children(
		"*",
		"CollisionObject3D",
		true,
		false
	):
		col.add_to_group("equipped_gear")
		col.collision_layer = 0
		col.collision_mask = 0

	for shape in model.find_children(
		"*",
		"CollisionShape3D",
		true,
		false
	):
		shape.disabled = true

	var meshes := model.find_children(
		"*",
		"MeshInstance3D",
		true,
		false
	)

	var target_glass: MeshInstance3D = null

	for child in meshes:
		var mi := child as MeshInstance3D

		mi.layers = layer_mask
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var n := mi.name.to_lower()

		if "glass" in n or "visor" in n:
			target_glass = mi

	if not target_glass and meshes.size() > 1:
		target_glass = meshes.front() as MeshInstance3D

	if not target_glass:
		return

	if is_fp:
		_fp_glass_mesh = target_glass
		_glass_mesh = target_glass
	else:
		_tp_glass_mesh = target_glass

	if not _visor_shader:
		return

	var mat := ShaderMaterial.new()
	mat.shader = _visor_shader

	if is_fp:
		if visor_viewport:
			mat.set_shader_parameter(
				"ui_texture",
				visor_viewport.get_texture()
			)

		mat.set_shader_parameter(
			"power_progress",
			0.0 if is_smart else 1.0
		)
	else:
		mat.set_shader_parameter("power_progress", 0.0)
		mat.set_shader_parameter("unpowered_opacity", 0.96)
		mat.set_shader_parameter("micro_hex_density", 115.0)

	target_glass.material_override = mat


func unequip_headgear() -> void:
	if _fp_model:
		_fp_model.queue_free()
		_fp_model = null

	if _tp_model:
		_tp_model.queue_free()
		_tp_model = null

	_fp_glass_mesh = null
	_tp_glass_mesh = null
	_glass_mesh = null

	_has_smart_visor = false
	_power_anim = 0.0

	_reset_modules_visibility()

	if _hud_root:
		_hud_root.visible = false

	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventKey and event.is_pressed() and not event.is_echo():

		if (
			event.keycode == reboot_test_key
			and _has_smart_visor
			and battery_charge > 0.0
		):
			is_display_powered = true
			_start_boot_sequence()

		elif event.keycode == KEY_P and _has_smart_visor:
			if battery_charge <= 0.0:
				is_display_powered = false
			else:
				is_display_powered = not is_display_powered

				if is_display_powered:
					_start_boot_sequence()

		elif event.keycode == KEY_V:
			is_visor_down = not is_visor_down

			if _fp_glass_mesh:
				_fp_glass_mesh.visible = is_visor_down

			if _tp_glass_mesh:
				_tp_glass_mesh.visible = is_visor_down

			if not is_visor_down:
				_hide_all_boxes()

		elif event.keycode == wipe_visor_key and is_visor_down:
			_wipe_visor_glass()

		elif (
			event.keycode == bio_reset_key
			and _has_smart_visor
			and is_bio_locked
		):
			is_bio_locked = false

			if is_display_powered:
				_start_boot_sequence()


func _wipe_visor_glass() -> void:
	var ps := _find_player_state()
	var is_silicate_storm := false

	if ps and "storm" in ps.current_weather_type.to_lower():
		is_silicate_storm = true

	if is_silicate_storm:
		lens_cleanliness = max(
			15.0,
			lens_cleanliness - 25.0
		)
	else:
		lens_cleanliness = min(
			100.0,
			lens_cleanliness + 45.0
		)


func _process(delta: float) -> void:
	if not visible:
		return

	if not _cam:
		_cam = get_viewport().get_camera_3d()

	if _has_smart_visor and _glass_mesh and is_visor_down:

		if is_display_powered and battery_charge > 0.0:
			battery_charge = max(
				0.0,
				battery_charge - (battery_drain_per_min / 60.0) * delta
			)

			if battery_charge <= 0.0:
				is_display_powered = false

		var target_power: float = (
			1.0 if is_display_powered and battery_charge > 0.0 else 0.0
		)

		_power_anim = move_toward(
			_power_anim,
			target_power,
			delta * 0.46
		)

		_set_visor_power_progress(_power_anim)

		if is_display_powered and battery_charge > 0.0:
			if _hud_root:
				_hud_root.visible = true

			if _power_anim >= 0.99:
				_update_console_boot(delta)

			if visor_viewport and _cam:
				_update_hud_telemetry(_cam)

				if (
					_ar_scanner_ready
					and not is_bio_locked
					and not is_jammed_by_ew
				):
					_update_aabb_tracking(_cam)
				else:
					_hide_all_boxes()
		else:
			_reset_modules_visibility()

			if _hud_root:
				_hud_root.visible = false

	elif _hud_root:
		_hud_root.visible = false
		_hide_all_boxes()


func _update_console_boot(delta: float) -> void:
	if _boot_idx >= _boot_queue.size():
		if _console_panel and _console_panel.visible:
			_close_timer += delta

			if _close_timer >= 0.65:
				_console_panel.visible = false

				if _lbl_left_optics:
					_lbl_left_optics.visible = true

		return

	_type_timer += delta

	var entry: Dictionary = _boot_queue[_boot_idx]
	var full_str: String = entry["text"]

	if _type_timer >= 0.015:
		_type_timer = 0.0
		_char_idx += 1

		var current_typing := full_str.substr(
			0,
			mini(_char_idx, full_str.length())
		)

		var cursor := "_" if _char_idx < full_str.length() else ""

		var display_lines := _completed_lines.duplicate()
		display_lines.append(current_typing + cursor)

		if _lbl_console:
			_lbl_console.text = "\n".join(display_lines)

		if _char_idx >= full_str.length() + 4:
			_completed_lines.append(full_str)

			if _completed_lines.size() > 8:
				_completed_lines.remove_at(0)

			if entry["mod"] != "":
				_activate_module(entry["mod"])

			_boot_idx += 1
			_char_idx = 0


func _activate_module(mod_name: String) -> void:
	match mod_name:
		"compass":
			if _lbl_top:
				_lbl_top.visible = true

		"bio":
			if _lbl_bio:
				_lbl_bio.visible = true

		"range":
			if _reticle:
				_reticle.visible = true

			if _lbl_range:
				_lbl_range.visible = true

		"med":
			if _lbl_right_med:
				_lbl_right_med.visible = true

		"ctrl":
			if _lbl_right_ctrl:
				_lbl_right_ctrl.visible = true

		"ar":
			_ar_scanner_ready = true


func _update_hud_telemetry(cam: Camera3D) -> void:
	if _lbl_left_optics and _lbl_left_optics.visible:
		var bat_tag := " [LOW]" if battery_charge < 15.0 else ""

		var ar_state := (
			"JAMMED (EW)"
			if is_jammed_by_ew
			else (
				"BIO-LOCK"
				if is_bio_locked
				else "%dm" % int(ar_scan_radius)
			)
		)

		_lbl_left_optics.text = (
			"VISOR OPTICS\nAR-SCAN: %s\nTARGETS: %d\nLENS: %d%%\nBAT: %d%%%s"
			% [
				ar_state,
				_ar_boxes.size(),
				int(round(lens_cleanliness)),
				int(round(battery_charge)),
				bat_tag
			]
		)

	if _lbl_right_ctrl and _lbl_right_ctrl.visible:
		if is_bio_locked:
			_lbl_right_ctrl.text = (
				"MK-IV HUD\nSTATUS: BIO-LOCKED\n[B] RESET BIO-ID\n[P] POWER"
			)
		else:
			_lbl_right_ctrl.text = (
				"MK-IV HUD\n[P] POWER\n[V] VISOR\n[G] WIPE LENS\n[R] REBOOT"
			)

	if is_bio_locked:
		return

	if _lbl_top:
		var yaw := int(wrapf(
			-cam.global_rotation_degrees.y,
			0.0,
			360.0
		))

		var p := cam.global_position

		_lbl_top.text = "HDG %03d  |  SEC [X:%.0f Z:%.0f]" % [
			yaw,
			p.x,
			p.z
		]

	var space := get_world_3d().direct_space_state

	var q := PhysicsRayQueryParameters3D.create(
		cam.global_position,
		cam.global_position - cam.global_transform.basis.z * 50.0
	)

	var p_root = cam.get_owner()

	if p_root is CollisionObject3D:
		q.exclude = [p_root.get_rid()]

	var hit := space.intersect_ray(q)

	if _lbl_range:
		if not hit.is_empty():
			var d := cam.global_position.distance_to(hit["position"])
			_lbl_range.text = "%.1fm" % d
		else:
			_lbl_range.text = "--.-m"

	var ps := _find_player_state()

	if ps:
		if _lbl_bio:
			var bio_text := ""

			bio_text += "[color=#ff6868]HR %d BPM[/color]  " % [
				ps.heart_rate
			]

			bio_text += "[color=#ff9b63]BP %d/%d[/color]  " % [
				ps.blood_pressure_systolic,
				ps.blood_pressure_diastolic
			]

			bio_text += "[color=#63eaff]SpO2 %d%%[/color]\n" % [
				ps.spo2
			]

			bio_text += "[color=#ff5555]BLD %.2f/%.1fL[/color]  " % [
				ps.blood_volume_current / 1000.0,
				ps.blood_volume_max / 1000.0
			]

			bio_text += "[color=#ff7777]PAIN %d[/color]  " % [
				ps.pain
			]

			bio_text += "[color=#ff7777]RAD %d[/color]\n" % [
				ps.radiation_level
			]

			bio_text += "[color=#a6ff78]ARMS %d%%[/color]  " % [
				ps.get_stamina_arms_percent()
			]

			bio_text += "[color=#a6ff78]LEGS %d%%[/color]\n" % [
				ps.get_stamina_legs_percent()
			]

			bio_text += "[color=#ffd477]HUNGER %d[/color]  " % [
				ps.hunger
			]

			bio_text += "[color=#ffd477]THIRST %d[/color]\n" % [
				ps.thirst
			]

			bio_text += "[color=#d8caff]ENERGY %+.0f KCAL[/color]  " % [
				ps.energy_balance_kcal
			]

			bio_text += "[color=#d8caff]FAT %.0f G[/color]" % [
				ps.fat_reserve_g
			]

			_lbl_bio.parse_bbcode(bio_text)

		if _lbl_right_med:
			var med_lines: Array[String] = []

			med_lines.append_array(_get_damaged_organs_lines(ps))
			med_lines.append_array(_get_zone_bleeding_lines(ps))

			_lbl_right_med.text = "\n".join(med_lines)

	else:
		if _lbl_bio:
			_lbl_bio.text = "NO BIOMETRIC LINK"

		if _lbl_right_med:
			_lbl_right_med.text = "ORGANS: N/A"


func _get_damaged_organs_lines(ps: PlayerState) -> Array[String]:
	var lines: Array[String] = []

	if not ps.organs or ps.organs.slots.is_empty():
		lines.append("ORGANS: N/A")
		return lines

	for slot_name in ps.organs.get_all_slots():
		var pct := int(round(
			ps.organs.get_organ_hp_ratio(slot_name) * 100.0
		))

		if pct < 100:
			var data: OrganData = ps.organs.get_organ_data(slot_name)

			var crit_tag := (
				"!"
				if data and data.criticality == "critical"
				else ""
			)

			lines.append(
				"%s%s: %d%%" % [
					str(slot_name).to_upper(),
					crit_tag,
					pct
				]
			)

	if lines.is_empty():
		lines.append("ORGANS: 100%")

	return lines


func _get_zone_bleeding_lines(ps: PlayerState) -> Array[String]:
	var lines: Array[String] = []

	if ps.wounds.is_empty():
		lines.append("BLEED: NONE")
		return lines

	var zone_bleed: Dictionary = {}
	var bandaged_zones: Array[String] = []

	for w in ps.wounds:
		if w == null:
			continue

		var z_key := str(w.body_zone).to_upper()

		if not w.is_bandaged and w.bleed_rate > 0.0:
			zone_bleed[z_key] = (
				zone_bleed.get(z_key, 0.0) + w.bleed_rate
			)

		elif w.is_bandaged and not z_key in bandaged_zones:
			bandaged_zones.append(z_key)

	for z_name in zone_bleed.keys():
		lines.append(
			"BLEED %s: %.1f ml/m" % [
				z_name,
				zone_bleed[z_name]
			]
		)

	if lines.is_empty():
		if not bandaged_zones.is_empty():
			lines.append("BANDAGED: " + ", ".join(bandaged_zones))
		else:
			lines.append("BLEED: NONE")

	return lines


func _is_team_link_ally(item: Node3D) -> bool:
	if not team_link_enabled:
		return false

	if team_link_disabled_by_ew and is_jammed_by_ew:
		return false

	if not item.is_in_group("ar_unit"):
		return false

	var helmet_uuid := str(item.get_meta("helmet_uuid", ""))

	if helmet_uuid.is_empty():
		return false

	return helmet_uuid in ally_helmet_uuids


func _get_trackable_color(item: Node3D) -> Color:
	if item.is_in_group("ar_danger") or item.is_in_group("danger"):
		return danger_color

	if _is_team_link_ally(item):
		return ally_color

	return item_color


func _get_trackable_label(item: Node3D, dist: float) -> String:
	var object_name := str(
		item.get_meta(
			"display_name",
			item.name.to_upper()
		)
	)

	if _is_team_link_ally(item):
		var callsign := str(
			item.get_meta(
				"callsign",
				object_name
			)
		)

		return "[ALLY] %s  |  %.1fm" % [
			callsign,
			dist
		]

	if item.is_in_group("ar_danger") or item.is_in_group("danger"):
		return "[WARNING] %s  |  %.1fm" % [
			object_name,
			dist
		]

	return "[ITEM] %s  |  %.1fm" % [
		object_name,
		dist
	]


func _update_aabb_tracking(cam: Camera3D) -> void:
	var trackables := get_tree().get_nodes_in_group("ar_trackable")
	var space := get_world_3d().direct_space_state

	var camera_viewport := cam.get_viewport()

	if camera_viewport == null or visor_viewport == null:
		return

	var scr_size := camera_viewport.get_visible_rect().size
	var vp_size := Vector2(visor_viewport.size)

	if scr_size.x <= 0.0 or scr_size.y <= 0.0:
		return

	var seen: Array = []

	for node in trackables:
		var item := node as Node3D

		if not item:
			continue

		if not item.is_visible_in_tree():
			continue

		if item.is_in_group("equipped_gear"):
			continue

		var c_pos := item.global_position

		if item.is_in_group("ar_unit"):
			c_pos += Vector3(0.0, 0.8, 0.0)

		var dist := cam.global_position.distance_to(c_pos)

		if dist > ar_scan_radius:
			continue

		if cam.is_position_behind(c_pos):
			continue

		var q := PhysicsRayQueryParameters3D.create(
			cam.global_position,
			c_pos
		)

		var p_root = cam.get_owner()

		if p_root is CollisionObject3D:
			q.exclude = [p_root.get_rid()]

		var hit := space.intersect_ray(q)

		if not hit.is_empty():
			var collider = hit["collider"]

			if collider != item and not item.is_ancestor_of(collider):
				continue

		var rect := _get_projected_aabb(
			cam,
			item,
			scr_size,
			vp_size
		)

		if rect.size.x < 4.0 or rect.size.y < 4.0:
			continue

		seen.append(item)

		var box := _get_or_create_box(item)

		# Переводим координаты экранной проекции
		# в локальные координаты масштабированного HUD.
		box.visible = true
		box.position = HUD_PIVOT + (
			rect.position - HUD_PIVOT
		) / HUD_SCALE
		box.size = rect.size / HUD_SCALE

		var label := box.get_node("InfoLabel") as Label
		var color := _get_trackable_color(item)

		label.add_theme_color_override("font_color", color)
		label.text = _get_trackable_label(item, dist)

		var style := box.get_theme_stylebox("panel") as StyleBoxFlat

		if style:
			style.border_color = color

	for t in _ar_boxes.keys():
		if not is_instance_valid(t):
			_ar_boxes[t].queue_free()
			_ar_boxes.erase(t)
		elif not t in seen:
			_ar_boxes[t].visible = false


func _get_projected_aabb(
	cam: Camera3D,
	root: Node3D,
	scr_size: Vector2,
	vp_size: Vector2
) -> Rect2:
	var aabb := AABB()
	var ok := false

	for c in root.find_children(
		"*",
		"MeshInstance3D",
		true,
		false
	):
		var mi := c as MeshInstance3D

		if mi and mi.mesh and mi.is_visible_in_tree():
			var local_aabb := mi.mesh.get_aabb()

			for i in 8:
				var world_point := (
					mi.global_transform
					* local_aabb.get_endpoint(i)
				)

				if not ok:
					aabb = AABB(world_point, Vector3.ZERO)
					ok = true
				else:
					aabb = aabb.expand(world_point)

	if not ok:
		aabb = AABB(
			root.global_position - Vector3.ONE * 0.1,
			Vector3.ONE * 0.2
		)

	var min_p := Vector2(INF, INF)
	var max_p := Vector2(-INF, -INF)

	for i in 8:
		var world_point := aabb.get_endpoint(i)

		if cam.is_position_behind(world_point):
			continue

		var screen_point := cam.unproject_position(world_point)

		var visor_point := (
			screen_point / scr_size
		) * vp_size

		min_p = min_p.min(visor_point)
		max_p = max_p.max(visor_point)

	if min_p.x == INF:
		return Rect2()

	return Rect2(
		min_p,
		max_p - min_p
	).grow(6.0)


func _get_or_create_box(item: Node3D) -> Control:
	if _ar_boxes.has(item):
		return _ar_boxes[item]

	var box := Panel.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()

	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.set_border_width_all(int(ar_box_border_width))
	style.border_color = item_color
	style.set_corner_radius_all(0)

	box.add_theme_stylebox_override(
		"panel",
		style
	)

	var lbl := Label.new()
	lbl.name = "InfoLabel"
	lbl.position = Vector2(2, -27)
	lbl.size = Vector2(500, 24)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _hud_font:
		lbl.add_theme_font_override("font", _hud_font)

	lbl.add_theme_font_size_override(
		"font_size",
		ar_label_font_size
	)

	lbl.add_theme_color_override(
		"font_color",
		item_color
	)

	lbl.add_theme_color_override(
		"font_outline_color",
		Color(0.0, 0.0, 0.0, 1.0)
	)

	lbl.add_theme_constant_override(
		"outline_size",
		ar_label_outline_size
	)

	box.add_child(lbl)
	_hud_root.add_child(box)

	_ar_boxes[item] = box

	return box


func _hide_all_boxes() -> void:
	for b in _ar_boxes.values():
		if is_instance_valid(b):
			b.visible = false
