extends Node

@export var movement_manager: Node

var _saved_cruise_level: int = 9

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event: InputEvent) -> void:
	if not movement_manager or Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		return

	if event is InputEventMouseButton and event.is_pressed():
		if Input.is_action_pressed("sprint"):
			return

		if Input.is_key_pressed(KEY_CTRL) or Input.is_action_pressed("crouch"):
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				movement_manager.adjust_stance_level(1)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				movement_manager.adjust_stance_level(-1)
		else:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				movement_manager.adjust_cruise_level(1)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				movement_manager.adjust_cruise_level(-1)

	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_CAPSLOCK and not Input.is_action_pressed("sprint"):
			if movement_manager.current_cruise_level > 0:
				_saved_cruise_level = movement_manager.current_cruise_level
				movement_manager.adjust_cruise_level(-99)
			else:
				movement_manager.adjust_cruise_level(_saved_cruise_level)

func _process(_delta: float) -> void:
	if not movement_manager or Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		if movement_manager:
			movement_manager.set_move_input(Vector2.ZERO)
			movement_manager.set_sprinting(false)
		return

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	movement_manager.set_move_input(input_dir)
	movement_manager.set_sprinting(Input.is_action_pressed("sprint"))

	if Input.is_action_just_pressed("jump"):
		movement_manager.request_jump()
