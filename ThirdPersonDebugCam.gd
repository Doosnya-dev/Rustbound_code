extends Node

@export var toggle_key: Key = KEY_F3
@export var inspect_fp_key: Key = KEY_F4
@export var distance: float = 0.85

var _cam_3p: Camera3D
var _cam_1p: Camera3D
var _active: bool = false
var _show_fp_helmet: bool = false
var _yaw: float = 0.0
var _pitch: float = -10.0

func _ready() -> void:
	_cam_3p = Camera3D.new()
	_cam_3p.fov = 70.0
	_cam_3p.current = false
	_cam_3p.cull_mask = 1048571
	add_child(_cam_3p)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		if event.keycode == toggle_key:
			_active = not _active
			if _active:
				_cam_1p = get_viewport().get_camera_3d()
				if _cam_1p:
					_yaw = _cam_1p.global_rotation_degrees.y + 180.0
				_cam_3p.make_current()
			elif _cam_1p:
				_cam_1p.make_current()
		elif event.keycode == inspect_fp_key and _active:
			_show_fp_helmet = not _show_fp_helmet
			if _show_fp_helmet:
				_cam_3p.cull_mask = 1048573
			else:
				_cam_3p.cull_mask = 1048571

	if not _active:
		return

	if event is InputEventMouseMotion:
		_yaw -= event.relative.x * 0.35
		_pitch = clampf(_pitch - event.relative.y * 0.35, -80.0, 80.0)
	elif event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(0.35, distance - 0.1)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(3.0, distance + 0.1)
			get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if not _active or not _cam_1p:
		return

	var pivot: Vector3 = _cam_1p.global_position
	var basis := Basis.from_euler(Vector3(deg_to_rad(_pitch), deg_to_rad(_yaw), 0.0))
	_cam_3p.global_position = pivot + basis * Vector3(0.0, 0.0, distance)
	_cam_3p.look_at(pivot, Vector3.UP)
