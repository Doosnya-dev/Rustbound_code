extends Control

# Экспортируемые ссылки на элементы UI (перетащи узлы в инспекторе!)
@export var hp_bar: ProgressBar
@export var hp_label: Label
@export var radiation_label: Label
@export var toxin_label: Label
@export var hunger_label: Label
@export var thirst_label: Label
@export var rest_label: Label

var player_data   # PlayerState

func _ready():
	# Сама панель не перехватывает клики
	mouse_filter = MOUSE_FILTER_IGNORE
	
	player_data = PlayerManager.get_my_state()
	if not player_data:
		print("HealthPanel: PlayerData не найден!")
		return
	
	# Обновляем данные раз в секунду
	var timer = Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(_refresh_stats)
	add_child(timer)
	timer.start()
	
	_refresh_stats()

func _refresh_stats():
	if not player_data:
		return
	
	# --- ЗДОРОВЬЕ ---
	if hp_bar:
		hp_bar.max_value = player_data.max_hp
		hp_bar.value = player_data.current_hp
	if hp_label:
		hp_label.text = "%d / %d ОЗ" % [player_data.current_hp, player_data.max_hp]
	
	# --- РАДИАЦИЯ И ТОКСИНЫ ---
	if radiation_label:
		radiation_label.text = "Радиация: %s" % player_data.get_radiation_display()
	if toxin_label:
		var toxin_level = player_data.active_debuffs.get("toxin_level", 0)
		toxin_label.text = "Токсины: %d ед." % toxin_level
	
	# --- ВЫЖИВАНИЕ ---
	if hunger_label:
		var hunger_val = player_data.hunger
		var hunger_text = _status_text(hunger_val, "сыт", "голоден", "истощён")
		hunger_label.text = "Сытость: %d (%s)" % [max(0, hunger_val), hunger_text]
	if thirst_label:
		var thirst_val = player_data.thirst
		var thirst_text = _status_text(thirst_val, "напитан", "жажда", "обезвожен")
		thirst_label.text = "Гидрация: %d (%s)" % [max(0, thirst_val), thirst_text]
	if rest_label:
		var rest_val = player_data.rest
		var rest_text = _status_text(rest_val, "бодр", "устал", "изнурён")
		rest_label.text = "Бодрость: %d (%s)" % [max(0, rest_val), rest_text]

func _status_text(value: int, good: String, warn: String, bad: String) -> String:
	if value > 500:
		return good
	elif value > 100:
		return warn
	else:
		return bad
