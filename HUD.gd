class_name HUD
extends Control
var main_game: Node2D = null
# =============================================================================
# БЛОК ЗДОРОВЬЯ
# =============================================================================
@onready var hp_name_label: Label = $HealthBlock/HPNameLabel if has_node("HealthBlock/HPNameLabel") else null
@onready var hp_value_label: Label = $HealthBlock/HPValueLabel if has_node("HealthBlock/HPValueLabel") else null

# =============================================================================
# БЛОК ОЧКОВ ДЕЙСТВИЯ
# =============================================================================
@onready var ap_name_label: Label = $APBlock/APNameLabel if has_node("APBlock/APNameLabel") else null
@onready var ap_value_label: Label = $APBlock/APValueLabel if has_node("APBlock/APValueLabel") else null
@onready var ap_preview_label: Label = $APBlock/APPreviewLabel if has_node("APBlock/APPreviewLabel") else null

# =============================================================================
# БЛОК ОРУЖИЯ
# =============================================================================
@onready var weapon_main_texture: TextureRect = $WeaponBlock/WeaponMainTexture if has_node("WeaponBlock/WeaponMainTexture") else null
@onready var weapon_holster_texture: TextureRect = $WeaponBlock/WeaponHolsterTexture if has_node("WeaponBlock/WeaponHolsterTexture") else null
@onready var switch_weapon_button: Button = $WeaponBlock/SwitchWeaponButton if has_node("WeaponBlock/SwitchWeaponButton") else null
@onready var reload_button: Button = $WeaponBlock/BtnReload if has_node("WeaponBlock/BtnReload") else null

# =============================================================================
# БЛОК ПАТРОНОВ
# =============================================================================
@onready var ammo_label: Label = $AmmoBlock/AmmoLabel if has_node("AmmoBlock/AmmoLabel") else null

# =============================================================================
# КНОПКИ РЕЖИМОВ СТРЕЛЬБЫ (AttackModeBlock)
# =============================================================================
@onready var hipfire_button: Button = $AttackModeBlock/HipfireButton if has_node("AttackModeBlock/HipfireButton") else null
@onready var aimed_button: Button = $AttackModeBlock/AimedButton if has_node("AttackModeBlock/AimedButton") else null
@onready var sokol_button: Button = $AttackModeBlock/SokolButton if has_node("AttackModeBlock/SokolButton") else null

# =============================================================================
# ПАНЕЛЬ ДЕЙСТВИЙ
# =============================================================================
@onready var grid_button: Button = $ActionBar/GridButton if has_node("ActionBar/GridButton") else null
@onready var end_turn_button: Button = $ActionBar/EndTurnButton if has_node("ActionBar/EndTurnButton") else null
@onready var toggle_combat_button: Button = $ActionBar/ToggleCombatButton if has_node("ActionBar/ToggleCombatButton") else null # <-- НОВАЯ КНОПКА
@onready var zoom_in_button: Button = $ActionBar/ZoomInButton if has_node("ActionBar/ZoomInButton") else null
@onready var zoom_out_button: Button = $ActionBar/ZoomOutButton if has_node("ActionBar/ZoomOutButton") else null
@onready var tablet_button: Button = $ActionBar/TabletButton if has_node("ActionBar/TabletButton") else null

# =============================================================================
# ЖУРНАЛ СОБЫТИЙ
# =============================================================================
@onready var event_log: RichTextLabel = $EventLogPanel/EventLog if has_node("EventLogPanel/EventLog") else null

# =============================================================================
# ВСПЛЫВАЮЩИЕ СООБЩЕНИЯ БОЯ
# =============================================================================
@onready var combat_log: Label = $CombatLogOverlay/CombatLog if has_node("CombatLogOverlay/CombatLog") else null

var player_state: PlayerState

func _ready():
	player_state = PlayerManager.get_my_state()
	
	var main = get_tree().current_scene
	if main:
		if grid_button: grid_button.pressed.connect(main.toggle_grid)
		if end_turn_button: end_turn_button.pressed.connect(main.end_player_turn)
		if toggle_combat_button: toggle_combat_button.pressed.connect(_on_toggle_combat) # <-- НОВОЕ
		if zoom_in_button: zoom_in_button.pressed.connect(main.zoom_in)
		if zoom_out_button: zoom_out_button.pressed.connect(main.zoom_out)
		if tablet_button: tablet_button.pressed.connect(main.toggle_tablet)
	
	if switch_weapon_button: switch_weapon_button.pressed.connect(_on_switch_weapons)
	if reload_button: reload_button.pressed.connect(_on_reload_pressed)
	
	_setup_weapon_textures()
	
	if weapon_main_texture:
		weapon_main_texture.gui_input.connect(_on_main_weapon_clicked)
	
	# Подключаем кнопки режимов стрельбы
	if hipfire_button: hipfire_button.pressed.connect(_on_hipfire_pressed)
	if aimed_button: aimed_button.pressed.connect(_on_aimed_pressed)
	if sokol_button: sokol_button.pressed.connect(_on_sokol_pressed)
	
	if event_log: add_log_message("Готов к бою.", Color.GREEN)
	
	# Подсвечиваем кнопку "На вскидку" по умолчанию
	update_fire_method_display(0)

func _setup_weapon_textures():
	if weapon_main_texture:
		weapon_main_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		weapon_main_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		weapon_main_texture.custom_minimum_size = Vector2(64, 64)
	if weapon_holster_texture:
		weapon_holster_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		weapon_holster_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		weapon_holster_texture.custom_minimum_size = Vector2(32, 32)

func _process(_delta):
	if not player_state:
		return
	
	# HP
	if hp_value_label:
		hp_value_label.text = "%d/%d" % [player_state.current_hp, player_state.max_hp]
	
	# AP
	if ap_value_label:
		var max_ap = Formulas.action_points(player_state.get_dexterity())
		ap_value_label.text = "%d/%d" % [player_state.action_points, max_ap]
	
	# Ammo (формат F/F)
	if ammo_label:
		var weapon = player_state.equipped_weapon_main
		if weapon and weapon.current_magazine:
			var mag = weapon.current_magazine
			ammo_label.text = "%d/%d" % [mag.ammo_stack.size(), mag.capacity]
		else:
			ammo_label.text = "0/0"   # или "-/-", как хочешь
	
	update_item_buttons()

func update_item_buttons():
	var main_weapon = player_state.equipped_weapon_main
	if weapon_main_texture:
		weapon_main_texture.texture = main_weapon.icon if main_weapon else null
	
	var holster_weapon = player_state.equipped_weapon_holster
	if weapon_holster_texture:
		weapon_holster_texture.texture = holster_weapon.icon if holster_weapon else null

func _on_main_weapon_clicked(event: InputEvent):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var main = get_tree().current_scene
		if main and main.has_method("activate_aiming"):
			main.activate_aiming()

func add_log_message(text: String, color: Color = Color.WHITE):
	if event_log:
		event_log.append_text("[color=#%s]%s[/color]\n" % [color.to_html(), text])

func _on_switch_weapons():
	var main = get_tree().current_scene
	if main and main.has_method("swap_weapons"):
		main.swap_weapons()

func _on_reload_pressed():
	var main = get_tree().current_scene
	if main and main.has_method("reload_weapon"):
		main.reload_weapon()
	else:
		print("[HUD] Не удалось найти MainGame или метод reload_weapon")

# === Превью AP ===
func show_ap_preview(ap: int):
	if ap_preview_label:
		ap_preview_label.text = "-%d AP" % ap
		ap_preview_label.show()

func hide_ap_preview():
	if ap_preview_label:
		ap_preview_label.hide()

# === Обработчики кнопок режимов ===
func _on_hipfire_pressed():
	var main = get_tree().current_scene
	if main and main.has_method("set_fire_method"):
		main.set_fire_method(0)

func _on_aimed_pressed():
	var main = get_tree().current_scene
	if main and main.has_method("set_fire_method"):
		main.set_fire_method(1)

func _on_sokol_pressed():
	var main = get_tree().current_scene
	if main and main.has_method("set_fire_method"):
		main.set_fire_method(2)

# === НОВАЯ КНОПКА: БОЙ ===
func _on_toggle_combat():
	var main = get_tree().current_scene
	if main and main.has_method("toggle_combat_mode"):
		main.toggle_combat_mode()

# === Подсветка активной кнопки ===
func update_fire_method_display(method: int):
	for btn in [hipfire_button, aimed_button, sokol_button]:
		if btn:
			btn.add_theme_color_override("font_color", Color.WHITE)
			btn.self_modulate = Color.WHITE
	
	var active: Button = null
	match method:
		0: active = hipfire_button
		1: active = aimed_button
		2: active = sokol_button
	
	if active:
		active.add_theme_color_override("font_color", Color.GREEN)
		active.self_modulate = Color.GREEN
