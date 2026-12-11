extends Control

signal back_to_menu

@onready var empty_label: Label = $Panel/VBoxContainer2/EmptyLabel
@onready var load_save_btn: Button = $Panel/VBoxContainer2/LoadSaveBtn
@onready var start_new_btn: Button = $Panel/VBoxContainer2/StartNewBtn
@onready var back_btn: Button = $Panel/VBoxContainer2/BackBtn

@onready var saves_container: VBoxContainer = %VBoxContainer

var selected_save_id: String = ""
var selected_is_empty: bool = true

func _ready():
	if back_btn: back_btn.pressed.connect(_on_back)
	if start_new_btn: start_new_btn.pressed.connect(_on_new_game)
	if load_save_btn: load_save_btn.pressed.connect(_on_load_save)
	
	visible = false
	_refresh_saves()

func _on_back():
	back_to_menu.emit()
	visible = false

func _on_new_game():
	get_tree().change_scene_to_file("res://scenes/CharacterEditor.tscn")

func _on_load_save():
	if selected_save_id == "" or selected_is_empty:
		empty_label.text = "Сохранение не найдено!"
		empty_label.add_theme_color_override("font_color", Color.RED)
		empty_label.visible = true
		
		await get_tree().create_timer(10.0).timeout
		
		if is_instance_valid(empty_label):
			empty_label.text = "Сохранений нет"
			empty_label.add_theme_color_override("font_color", Color.GRAY)
			_update_label_visibility()
	else:
		print("Загрузка сохранения: ", selected_save_id)

func _refresh_saves():
	for child in saves_container.get_children():
		child.queue_free()
		
	selected_save_id = ""
	selected_is_empty = true
	
	# Пока слот не выбран — обе кнопки заблюрены
	load_save_btn.disabled = true
	start_new_btn.disabled = true
	
	var saves_data = [
		{"id": "save_1", "is_empty": true, "name": "Слот 1"},
		{"id": "save_2", "is_empty": false, "name": "Слот 2"},
		{"id": "save_3", "is_empty": true, "name": "Слот 3"}
	]
	
	for s in saves_data:
		var slot = Button.new()
		slot.custom_minimum_size = Vector2(0, 50)
		
		if s["is_empty"]:
			slot.text = s["name"] + " (Пусто)"
		else:
			slot.text = s["name"]
			
		slot.pressed.connect(_on_slot_selected.bind(s["id"], s["is_empty"], slot))
		saves_container.add_child(slot)
		
	_update_label_visibility()

func _update_label_visibility():
	var has_any_saves = false
	for child in saves_container.get_children():
		if "(Пусто)" not in child.text:
			has_any_saves = true
			break
			
	empty_label.visible = not has_any_saves

func _on_slot_selected(save_id: String, is_empty: bool, slot_button: Button):
	# Сбрасываем цвет у всех слотов
	for child in saves_container.get_children():
		if child is Button:
			child.modulate = Color.WHITE
			
	selected_save_id = save_id
	selected_is_empty = is_empty
	
	# Начать новую игру можно ВСЕГДА, если выбран слот (пустой или нет)
	start_new_btn.disabled = false
	
	if is_empty:
		# ЕСЛИ СЛОТ ПУСТОЙ
		slot_button.modulate = Color(1, 0.5, 0.5) # Подсвечиваем слот красным
		load_save_btn.disabled = true             # БЛЮРИМ кнопку "Загрузить"
	else:
		# ЕСЛИ В СЛОТЕ ЕСТЬ СОХРАНЕНИЕ
		slot_button.modulate = Color(0.5, 1, 0.5) # Подсвечиваем слот зеленым
		load_save_btn.disabled = false            # РАЗБЛЮРИВАЕМ кнопку "Загрузить"
