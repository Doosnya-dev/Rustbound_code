extends Control

@onready var main_buttons: VBoxContainer = $VBoxContainer
@onready var btn_single: Button = $VBoxContainer/ButtonSingle
@onready var btn_multi: Button = $VBoxContainer/ButtonMulti
@onready var btn_load: Button = $VBoxContainer/ButtonLoad
@onready var btn_settings: Button = $VBoxContainer/ButtonSettings
@onready var btn_quit: Button = $VBoxContainer/ButtonQuit

@onready var server_browser: Control = $ServerBrowserPanel
@onready var load_game_panel: Control = $LoadGamePanel
@onready var settings_panel: Control = $SettingsPanel

# --- ПАРАЛЛАКС ---
@onready var bg_node: Control = get_node_or_null("Background")
@onready var video_bg: Control = get_node_or_null("VideoStreamPlayer")
@onready var title_node: Control = get_node_or_null("RustboundTitle")

var _bg_start_pos: Vector2
var _video_start_pos: Vector2
var _ui_start_pos: Vector2
var _title_start_pos: Vector2

# УВЕЛИЧИЛ СИЛУ СДВИГА, ЧТОБЫ БЫЛО ЗАМЕТНО
var shift_power: float = 100.0 

func _ready():
	btn_single.pressed.connect(_on_singleplayer)
	btn_multi.pressed.connect(_on_multiplayer)
	btn_load.pressed.connect(_on_load_game)
	btn_settings.pressed.connect(_on_settings)
	btn_quit.pressed.connect(_on_quit)
	
	server_browser.back_to_menu.connect(_show_main_menu)
	load_game_panel.back_to_menu.connect(_show_main_menu)
	
	var settings_back = settings_panel.get_node_or_null("VBoxContainer/BackButton")
	if settings_back:
		settings_back.pressed.connect(_show_main_menu)
	
	_show_main_menu()
	
	# --- ПРИНУДИТЕЛЬНЫЙ ОТРЫВ ОТ КРАЕВ ---
	# Делаем фон больше экрана, чтобы при сдвиге не было черных краев
	var big_size = get_viewport_rect().size + Vector2(300, 300)
	var start_offset = Vector2(-150, -150)
	
	if bg_node:
		bg_node.set_anchors_preset(Control.PRESET_TOP_LEFT)
		bg_node.size = big_size
		bg_node.position = start_offset
		_bg_start_pos = start_offset
		
	if video_bg:
		video_bg.set_anchors_preset(Control.PRESET_TOP_LEFT)
		video_bg.size = big_size
		video_bg.position = start_offset
		_video_start_pos = start_offset
		
	if main_buttons: _ui_start_pos = main_buttons.position
	if title_node: 
		_title_start_pos = title_node.position
		title_node.set_anchors_preset(Control.PRESET_TOP_LEFT) # Логотип тоже отвязываем

func _process(delta):
	if not main_buttons.visible:
		return
		
	var screen_center = get_viewport_rect().size / 2.0
	var mouse_pos = get_viewport().get_mouse_position()
	var offset = (mouse_pos - screen_center) / screen_center
	
	# Фон (и видео) двигается сильнее всего
	if bg_node:
		var bg_target = _bg_start_pos - (offset * shift_power)
		bg_node.position = bg_node.position.lerp(bg_target, delta * 5.0)
		
	if video_bg:
		var video_target = _video_start_pos - (offset * shift_power)
		video_bg.position = video_bg.position.lerp(video_target, delta * 5.0)

	# Логотип двигается слабее
	if title_node:
		var title_target = _title_start_pos - (offset * (shift_power * 0.3))
		title_node.position = title_node.position.lerp(title_target, delta * 5.0)

	# Кнопки двигаются еще слабее (эффект глубины)
	if main_buttons:
		var ui_target = _ui_start_pos - (offset * (shift_power * 0.1))
		main_buttons.position = main_buttons.position.lerp(ui_target, delta * 5.0)

func _show_main_menu():
	main_buttons.visible = true
	server_browser.visible = false
	load_game_panel.visible = false
	settings_panel.visible = false

func _show_panel(panel: Control):
	main_buttons.visible = false
	server_browser.visible = false
	load_game_panel.visible = false
	settings_panel.visible = false
	panel.visible = true

func _on_singleplayer():
	_show_panel(load_game_panel)

func _on_multiplayer():
	_show_panel(server_browser)

func _on_load_game():
	_show_panel(load_game_panel)

func _on_settings():
	_show_panel(settings_panel)

func _on_quit():
	get_tree().quit()
