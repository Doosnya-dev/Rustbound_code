extends Control

signal back_to_menu

@onready var resolution_option: OptionButton = $VBoxContainer/HBoxContainer/ResolutionOption
@onready var window_mode_option: OptionButton = $VBoxContainer/HBoxContainer3/WindowModeOption
@onready var vsync_check: CheckBox = $VBoxContainer/VSyncCheckBox
@onready var show_fps_check: CheckBox = $VBoxContainer/ShowFPSCheckBox
@onready var fps_limit_slider: Slider = $VBoxContainer/HBoxContainer2/FPSLimitSlider
@onready var fps_value_label: Label = $VBoxContainer/HBoxContainer2/FPSValueLabel
@onready var apply_button: Button = $VBoxContainer/ApplyButton
@onready var back_button: Button = $VBoxContainer/BackButton

var fps_display: Control = null

func _ready():
	# ---------- СПИСОК РАЗРЕШЕНИЙ ----------
	resolution_option.add_item("1280x720")
	resolution_option.add_item("1920x1080")
	resolution_option.add_item("2560x1440")

	# ---------- СПИСОК РЕЖИМОВ ОКНА ----------
	window_mode_option.add_item("Оконный")
	window_mode_option.add_item("Оконный без рамок")
	window_mode_option.add_item("Полноэкранный")

	# ---------- ЗАГРУЗКА ТЕКУЩИХ ЗНАЧЕНИЙ ----------
	var current_size = DisplayServer.window_get_size()
	if current_size == Vector2i(1280, 720):
		resolution_option.select(0)
	elif current_size == Vector2i(1920, 1080):
		resolution_option.select(1)
	elif current_size == Vector2i(2560, 1440):
		resolution_option.select(2)

	# Определяем текущий режим окна
	var current_mode = DisplayServer.window_get_mode()
	var is_borderless = DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS)

	if current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		window_mode_option.select(2)   # Полноэкранный
	elif current_mode == DisplayServer.WINDOW_MODE_WINDOWED and is_borderless:
		window_mode_option.select(1)   # Оконный без рамок
	else:
		window_mode_option.select(0)   # Оконный

	vsync_check.button_pressed = (DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED)
	fps_limit_slider.editable = !vsync_check.button_pressed

	var max_fps = Engine.max_fps
	if max_fps == 0:
		fps_limit_slider.value = 120   # без ограничений
	else:
		fps_limit_slider.value = max_fps

	show_fps_check.button_pressed = false
	fps_display = get_node_or_null("/root/FPSCounter")
	if fps_display:
		fps_display.visible = show_fps_check.button_pressed

	_update_fps_slider_label(fps_limit_slider.value)

	apply_button.pressed.connect(_on_apply)
	back_button.pressed.connect(_on_back)
	vsync_check.toggled.connect(_on_vsync_toggled)
	fps_limit_slider.value_changed.connect(_on_fps_slider_changed)
	show_fps_check.toggled.connect(_on_show_fps_toggled)

func _on_vsync_toggled(checked: bool):
	fps_limit_slider.editable = !checked
	if checked:
		Engine.max_fps = 0
		fps_limit_slider.value = 120
		_update_fps_slider_label(120)

func _on_fps_slider_changed(value: float):
	_update_fps_slider_label(value)

func _update_fps_slider_label(value: float):
	var fps = int(value)
	if fps >= 120:
		fps_value_label.text = "Без ограничений"
	else:
		fps_value_label.text = str(fps) + " FPS"

func _on_show_fps_toggled(checked: bool):
	if fps_display:
		fps_display.visible = checked

func _on_apply():
	# ---------- РЕЖИМ ОКНА ----------
	var mode_index = window_mode_option.selected
	# Сбрасываем все флаги безрамочности перед установкой
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)

	if mode_index == 0:   # Оконный
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	elif mode_index == 1: # Оконный без рамок
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	elif mode_index == 2: # Полноэкранный
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

	# ---------- РАЗРЕШЕНИЕ ----------
	var res_text = resolution_option.get_item_text(resolution_option.selected)
	var parts = res_text.split("x")
	if parts.size() == 2:
		var new_size = Vector2i(int(parts[0]), int(parts[1]))
		# В полноэкранном режиме размер подстраивается под экран, но можно задать желаемое
		if mode_index == 2:   # Полноэкранный
			# Устанавливаем размер, затем полноэкранный режим (может не работать на всех системах, но попробуем)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(new_size)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_size(new_size)

	# ---------- VSYNC ----------
	var vsync_mode = DisplayServer.VSYNC_ENABLED if vsync_check.button_pressed else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(vsync_mode)

	# ---------- FPS ЛИМИТ ----------
	if vsync_check.button_pressed:
		Engine.max_fps = 0
	else:
		var fps = int(fps_limit_slider.value)
		if fps >= 120:
			Engine.max_fps = 0
		else:
			Engine.max_fps = fps

	# ---------- ПОКАЗ FPS ----------
	if fps_display:
		fps_display.visible = show_fps_check.button_pressed

	print("Настройки применены!")

func _on_back():
	visible = false
	var main = get_tree().current_scene
	if main and main.has_method("_show_main_menu"):
		main._show_main_menu()
