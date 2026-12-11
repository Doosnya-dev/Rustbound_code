extends Control
class_name InventoryGrid

signal item_left_clicked(item: ItemData, grid_index: int)
signal item_right_clicked(item: ItemData, grid_index: int)
signal item_drag_started(item: ItemData)
signal item_drag_ended(item: ItemData, target_pos: Vector2i)

var player_data: PlayerState = null

@export var grid_columns: int = 24
@export var grid_rows: int = 18
const CELL_SIZE: int = 35

var item_container: Control
var occupied_cells: Array = []  # { "item": ItemData, "cells": Array[Vector2i], "control": TextureButton }

# Режим перемещения
var dragging_item: ItemData = null
var drag_start_cell: Vector2i
var drag_offset: Vector2
var current_drag_pos: Vector2i
var highlight_rects: Array[ColorRect] = []

# Ссылка на кастомный тултип, который передаст TabletUI
var tooltip_popup: Control = null

func set_tooltip_popup(popup: Control):
	tooltip_popup = popup

func _ready():
	# Фон
	var bg = ColorRect.new()
	bg.color = Color(0.1, 0.1, 0.1, 0.8)
	bg.size = Vector2(grid_columns * CELL_SIZE, grid_rows * CELL_SIZE)
	add_child(bg)
	move_child(bg, 0)

	# Контейнер для иконок предметов
	item_container = Control.new()
	item_container.size = bg.size
	add_child(item_container)

	player_data = PlayerManager.get_my_state()
	if not player_data:
		printerr("InventoryGrid: PlayerState не найден!")

	set_process_input(true)

func add_item_at(item: ItemData, target_pos: Vector2i) -> bool:
	if target_pos.x < 0 or target_pos.y < 0:
		return false
	if target_pos.x + item.inventory_width > grid_columns:
		return false
	if target_pos.y + item.inventory_height > grid_rows:
		return false

	for dx in item.inventory_width:
		for dy in item.inventory_height:
			var cell = Vector2i(target_pos.x + dx, target_pos.y + dy)
			if _is_cell_occupied(cell):
				print("GRID: ячейка занята: ", cell)
				return false

	var new_entry = { "item": item, "cells": [], "control": null }
	for dx in item.inventory_width:
		for dy in item.inventory_height:
			new_entry["cells"].append(Vector2i(target_pos.x + dx, target_pos.y + dy))

	var container = Control.new()
	container.size = Vector2(item.inventory_width * CELL_SIZE, item.inventory_height * CELL_SIZE)
	container.position = Vector2(target_pos.x * CELL_SIZE, target_pos.y * CELL_SIZE)
	container.clip_contents = true
	container.set_meta("linked_item", item)

	# Минимальный стандартный тултип (на случай отсутствия кастомного)
	#container.tooltip_text = item.display_name

	# Подключаем кастомный тултип при наведении (только один раз)
	container.mouse_entered.connect(_on_item_mouse_entered.bind(item))
	container.mouse_exited.connect(_on_item_mouse_exited)

	if item.icon:
		var tex_rect = TextureRect.new()
		tex_rect.texture = item.icon
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.size = container.size
		container.add_child(tex_rect)
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		var color_rect = ColorRect.new()
		if item is WeaponData:
			color_rect.color = Color(0.545, 0.27, 0.075)
		elif item is ArmorData:
			color_rect.color = Color(0.66, 0.66, 0.66)
		elif item is ClothingData:
			color_rect.color = Color(0.33, 0.42, 0.18)
		else:
			color_rect.color = Color(0.25, 0.25, 0.8)
		color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		color_rect.size = container.size
		container.add_child(color_rect)
	# Отображение количества (если стакается)
	if item.stackable and item.stack_count > 1:
		var count_label = Label.new()
		count_label.text = str(item.stack_count)
		count_label.add_theme_font_size_override("font_size", 12)
		count_label.add_theme_color_override("font_color", Color.WHITE)
		count_label.position = Vector2(container.size.x - 20, container.size.y - 20)
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		container.add_child(count_label)

	var name_label = Label.new()
	if item.stackable and item.stack_count > 1:
		name_label.text = item.display_name + " (" + str(item.stack_count) + ")"
	else:
		name_label.text = item.display_name
	name_label.add_theme_font_size_override("font_size", 10)
	name_label.position = Vector2(2, 2)
	name_label.size = Vector2(container.size.x - 4, 0)
	name_label.clip_text = true
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	container.add_child(name_label)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var frame = ReferenceRect.new()
	frame.border_color = Color(1.0, 1.0, 1.0, 0.9)
	frame.border_width = 2
	frame.editor_only = false
	frame.size = container.size
	container.add_child(frame)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE

	item_container.add_child(container)
	container.gui_input.connect(_on_item_gui_input.bind(item))
	new_entry["control"] = container
	occupied_cells.append(new_entry)

	print("GRID: создан элемент ", item.display_name,
		  " размер ", item.inventory_width, "x", item.inventory_height,
		  " в позиции ", target_pos)
	return true

func update_item_text(item: ItemData):
	for entry in occupied_cells:
		if entry["item"] == item:
			var container = entry["control"]
			for child in container.get_children():
				if child is Label:
					if item.stackable and item.stack_count > 1:
						child.text = item.display_name + " (" + str(item.stack_count) + ")"
					else:
						child.text = item.display_name
					return

func remove_item(item: ItemData):
	var idx = -1
	for i in range(occupied_cells.size()):
		if occupied_cells[i]["item"] == item:
			idx = i
			break
	if idx == -1:
		return
	if occupied_cells[idx]["control"]:
		occupied_cells[idx]["control"].queue_free()
	occupied_cells.remove_at(idx)

func _is_cell_occupied(cell: Vector2i) -> bool:
	for entry in occupied_cells:
		for c in entry["cells"]:
			if c == cell:
				return true
	return false

func _on_item_pressed(item: ItemData):
	emit_signal("item_left_clicked", item, 0)

func _on_item_gui_input(event: InputEvent, item: ItemData):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			emit_signal("item_left_clicked", item, 0)
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			emit_signal("item_right_clicked", item, 0)
			accept_event()

func _input(event):
	if not dragging_item:
		return
	if event is InputEventMouseMotion:
		var mouse_pos = get_local_mouse_position()
		current_drag_pos = Vector2i(int(mouse_pos.x / CELL_SIZE), int(mouse_pos.y / CELL_SIZE))
		_update_drag_highlight(dragging_item, current_drag_pos)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var final_pos = current_drag_pos
		_clear_highlight()
		if _is_placement_valid(dragging_item, final_pos):
			remove_item(dragging_item)
			if add_item_at(dragging_item, final_pos):
				emit_signal("item_drag_ended", dragging_item, final_pos)
			else:
				add_item_at(dragging_item, drag_start_cell)
		else:
			add_item_at(dragging_item, drag_start_cell)
		dragging_item = null

func _start_drag(item: ItemData, start_cell: Vector2i):
	dragging_item = item
	drag_start_cell = start_cell
	current_drag_pos = start_cell
	_update_drag_highlight(item, start_cell)

func _is_placement_valid(item: ItemData, pos: Vector2i) -> bool:
	var backup = occupied_cells.duplicate(true)
	var idx = -1
	for i in range(backup.size()):
		if backup[i]["item"] == item:
			idx = i
			break
	if idx != -1:
		backup.remove_at(idx)
	for dx in item.inventory_width:
		for dy in item.inventory_height:
			var cell = Vector2i(pos.x + dx, pos.y + dy)
			if pos.x < 0 or pos.y < 0 or pos.x + item.inventory_width > grid_columns or pos.y + item.inventory_height > grid_rows:
				return false
			for entry in backup:
				for c in entry["cells"]:
					if c == cell:
						return false
	return true

func _update_drag_highlight(item: ItemData, pos: Vector2i):
	_clear_highlight()
	var can_place = _is_placement_valid(item, pos)
	for dx in item.inventory_width:
		for dy in item.inventory_height:
			var rect = ColorRect.new()
			rect.size = Vector2(CELL_SIZE, CELL_SIZE)
			rect.position = Vector2((pos.x + dx) * CELL_SIZE, (pos.y + dy) * CELL_SIZE)
			rect.color = Color(0.0, 1.0, 0.0, 0.3) if can_place else Color(1.0, 0.0, 0.0, 0.3)
			add_child(rect)
			highlight_rects.append(rect)

func _clear_highlight():
	for rect in highlight_rects:
		rect.queue_free()
	highlight_rects.clear()

# =============================================================================
# КАСТОМНЫЙ ТУЛТИП (использует переданный PopupPanel)
# =============================================================================
func _on_item_mouse_entered(item: ItemData):
	if not tooltip_popup:
		return
	# player_data – это PlayerState, получаемый в _ready
	var text = TooltipGenerator.generate(item, player_data)
	tooltip_popup.show_tooltip(text)

func _on_item_mouse_exited():
	if tooltip_popup:
		tooltip_popup.hide_tooltip()
		
func clear_occupied_cells() -> void:
	for entry in occupied_cells:
		if entry.control:
			entry.control.queue_free()
	occupied_cells.clear()
