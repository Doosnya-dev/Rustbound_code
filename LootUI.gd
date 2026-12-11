class_name LootUI
extends Control

signal container_state_changed(container_id: String)

@onready var player_grid_container: Control = $ScreenMask/PlayerGridContainer
@onready var container_grid_container: Control = $ScreenMask/ContainerGridContainer
@onready var take_all_btn: Button = $ScreenMask/TakeAllBtn
@onready var close_btn: Button = $ScreenMask/CloseBtn

var main_game: Node2D = null
var player_grid: InventoryGrid
var container_grid: InventoryGrid

## Ссылки на инвентари (один объект для всех UI)
var player_inventory: InventoryState = null
var container_inventory: InventoryState = null
var container_id: String = ""

# ------------------------------------------------------------
# ПРИВЯЗКА К РЕАЛЬНЫМ ДАННЫМ
# ------------------------------------------------------------

func bind(player_inv: InventoryState, container_inv: InventoryState, cont_id: String = ""):
	player_inventory = player_inv
	container_inventory = container_inv
	container_id = cont_id
	
	# Принудительно обновляем сетку после того, как окно отрендерится
	# Используем call_deferred, чтобы гарантировать, что все узлы готовы
	call_deferred("_refresh_all")
# ------------------------------------------------------------
# ИНИЦИАЛИЗАЦИЯ
# ------------------------------------------------------------

func _ready():
	player_grid = InventoryGrid.new()
	player_grid_container.add_child(player_grid)

	container_grid = InventoryGrid.new()
	container_grid_container.add_child(container_grid)
	
	take_all_btn.pressed.connect(_on_take_all)
	close_btn.pressed.connect(UIManager.close_current_window)
	
	player_grid.item_right_clicked.connect(_on_player_item_right_clicked)
	container_grid.item_right_clicked.connect(_on_container_item_right_clicked)

# ------------------------------------------------------------
# ОТРИСОВКА
# ------------------------------------------------------------

func _refresh_all():
	_refresh_player_grid()
	_refresh_container_grid()

func _refresh_player_grid():
	if not player_grid or not player_inventory:
		return
	player_grid.clear_occupied_cells()
	for item in player_inventory.items:
		_place_item_in_grid(player_grid, item)

func _refresh_container_grid():
	if not container_grid or not container_inventory:
		return
	container_grid.clear_occupied_cells()
	for item in container_inventory.items:
		_place_item_in_grid(container_grid, item)

func _place_item_in_grid(grid: InventoryGrid, item: ItemData):
	for y in range(grid.grid_rows - item.inventory_height + 1):
		for x in range(grid.grid_columns - item.inventory_width + 1):
			if grid.add_item_at(item, Vector2i(x, y)):
				return

# ------------------------------------------------------------
# КНОПКА "ВЗЯТЬ ВСЁ"
# ------------------------------------------------------------

func _on_take_all():
	if not player_inventory or not container_inventory:
		return
	
	container_inventory.move_all_to(player_inventory)
	_refresh_all()
	container_state_changed.emit(container_id, container_inventory.items.duplicate())
	
	# Синхронизация: говорим всем, что контейнер стал пустым
	var main = get_tree().current_scene
	if main:
		var body = main.get_node_or_null(container_id)
		if body and body is LootableBody:
			if multiplayer.is_server():
				body.sync_container_cleared.rpc()
			else:
				body.rpc_id(1, "sync_container_cleared")
	
	UIManager.close_current_window()

# ------------------------------------------------------------
# КОНТЕКСТНЫЕ МЕНЮ (ПКМ)
# ------------------------------------------------------------

func _on_player_item_right_clicked(item: ItemData, _grid_index: int):
	var menu = PopupMenu.new()
	menu.add_item("Осмотреть")
	menu.add_item("Выбросить")
	if item is MagazineData:
		menu.add_item("Зарядить")
		menu.add_item("Разрядить")
	elif item is ConsumableData:
		menu.add_item("Использовать")
	elif item is BookData:
		menu.add_item("Прочитать")
	menu.add_item("Положить в контейнер")
	
	menu.position = get_viewport().get_mouse_position()
	menu.id_pressed.connect(_on_player_menu_action.bind(item))
	add_child(menu)
	menu.popup()

func _on_container_item_right_clicked(item: ItemData, _grid_index: int):
	var menu = PopupMenu.new()
	menu.add_item("Осмотреть")
	menu.add_item("Взять")
	if item is MagazineData:
		menu.add_item("Зарядить")
		menu.add_item("Разрядить")
	elif item is ConsumableData:
		menu.add_item("Использовать")
	elif item is BookData:
		menu.add_item("Прочитать")
	
	menu.position = get_viewport().get_mouse_position()
	menu.id_pressed.connect(_on_container_menu_action.bind(item))
	add_child(menu)
	menu.popup()

# ------------------------------------------------------------
# ОБРАБОТЧИКИ МЕНЮ
# ------------------------------------------------------------

func _on_player_menu_action(id: int, item: ItemData):
	var action = ""
	match id:
		0: action = "Осмотреть"
		1: action = "Выбросить"
		2: action = "Положить в контейнер"
		_:
			if item is MagazineData:
				match id:
					2: action = "Зарядить"
					3: action = "Разрядить"
					4: action = "Положить в контейнер"
			elif item is ConsumableData or item is BookData:
				match id:
					2: action = "Использовать" if item is ConsumableData else "Прочитать"
					3: action = "Положить в контейнер"
	
	match action:
		"Осмотреть":
			_show_item_info(item)
		"Выбросить":
			_remove_from_player(item)
		"Зарядить":
			_charge_magazine(item as MagazineData, true)
		"Разрядить":
			_charge_magazine(item as MagazineData, false)
		"Использовать":
			_use_consumable(item as ConsumableData)
		"Прочитать":
			_read_book(item as BookData)
		"Положить в контейнер":
			_transfer_player_to_container(item)

func _on_container_menu_action(id: int, item: ItemData):
	var action = ""
	match id:
		0: action = "Осмотреть"
		1: action = "Взять"
		_:
			if item is MagazineData:
				match id:
					2: action = "Зарядить"
					3: action = "Разрядить"
			elif item is ConsumableData:
				match id:
					2: action = "Использовать"
			elif item is BookData:
				match id:
					2: action = "Прочитать"
	
	match action:
		"Осмотреть":
			_show_item_info(item)
		"Взять":
			_transfer_container_to_player(item)
		"Зарядить":
			_charge_magazine(item as MagazineData, true)
		"Разрядить":
			_charge_magazine(item as MagazineData, false)
		"Использовать":
			_use_consumable(item as ConsumableData)
		"Прочитать":
			_read_book(item as BookData)

# ------------------------------------------------------------
# АТОМАРНЫЕ ПЕРЕНОСЫ (без копий!)
# ------------------------------------------------------------

func _remove_from_player(item: ItemData):
	if player_inventory.remove_item_by_instance_id(item.instance_id):
		_refresh_player_grid()
		print("Выброшено: ", item.display_name)

func _transfer_player_to_container(item: ItemData):
	if not container_inventory:
		return
	if player_inventory.remove_item_by_instance_id(item.instance_id):
		container_inventory.add_item(item)
		_refresh_all()
		print("Переложено в контейнер: ", item.display_name)

func _transfer_container_to_player(item: ItemData):
	if not container_inventory:
		return
	
	# Забираем ВСЕ стаки с таким же item_id из контейнера
	var taken_stacks = container_inventory.remove_all_by_item_id(item.item_id)
	if taken_stacks.is_empty():
		return
	
	# Добавляем все взятые стаки в инвентарь игрока
	for taken in taken_stacks:
		player_inventory.add_item(taken)
	
	# Обновляем UI и отправляем сигнал об изменении состояния контейнера
	_refresh_all()
	container_state_changed.emit(container_id, container_inventory.items.duplicate())
	print("Взято стаков: ", taken_stacks.size(), " всего предметов: ", taken_stacks.reduce(func(sum, s): return sum + s.stack_count, 0))

# ------------------------------------------------------------
# ЗАРЯДКА/РАЗРЯДКА МАГАЗИНА
# ------------------------------------------------------------

func _charge_magazine(mag: MagazineData, is_charge: bool):
	var dialog = Window.new()
	dialog.title = "Зарядить магазин" if is_charge else "Разрядить магазин"
	dialog.size = Vector2(300, 150)
	add_child(dialog)
	
	var vbox = VBoxContainer.new()
	dialog.add_child(vbox)
	
	var max_amount = mag.capacity - mag.rounds_loaded if is_charge else mag.rounds_loaded
	var label = Label.new()
	label.text = "Макс: %d патронов" % max_amount
	vbox.add_child(label)
	
	var spin = SpinBox.new()
	spin.min_value = 0
	spin.max_value = max_amount
	spin.value = max_amount
	vbox.add_child(spin)
	
	var btn_ok = Button.new()
	btn_ok.text = "ОК"
	btn_ok.pressed.connect(_on_magazine_charge_confirm.bind(dialog, mag, spin, is_charge))
	vbox.add_child(btn_ok)
	
	dialog.show()

func _on_magazine_charge_confirm(dialog: Window, mag: MagazineData, spin: SpinBox, is_charge: bool):
	var amount = int(spin.value)
	dialog.queue_free()
	if amount <= 0:
		return
	
	if is_charge:
		var ammo_item: AmmoData = null
		for item in player_inventory.items:
			if item is AmmoData and item.item_id in mag.compatible_ammo_ids:
				ammo_item = item
				break
		if not ammo_item:
			_show_item_info_text("Нет подходящих патронов!")
			return
		
		var to_take = min(amount, ammo_item.stack_count, mag.capacity - mag.rounds_loaded)
		ammo_item.stack_count -= to_take
		if ammo_item.stack_count <= 0:
			player_inventory.remove_item_by_instance_id(ammo_item.instance_id)
		mag.rounds_loaded += to_take
		print("Заряжено %d патронов" % to_take)
	else:
		var to_remove = min(amount, mag.rounds_loaded)
		mag.rounds_loaded -= to_remove
		# Возвращаем патроны в инвентарь
		var ammo_type = mag.compatible_ammo_ids[0] if mag.compatible_ammo_ids.size() > 0 else "6.5x39_ap"
		var found = false
		for item in player_inventory.items:
			if item is AmmoData and item.item_id == ammo_type and item.stack_count < item.max_stack_size:
				item.stack_count += to_remove
				found = true
				break
		if not found:
			var new_ammo = load("res://resources/itemsdata/ammo/" + ammo_type + ".tres").duplicate()
			new_ammo.stack_count = to_remove
			player_inventory.add_item(new_ammo)
		print("Разряжено %d патронов" % to_remove)
	
	_refresh_all()
	container_state_changed.emit(container_id)

# ------------------------------------------------------------
# ИСПОЛЬЗОВАНИЕ ПРЕДМЕТОВ
# ------------------------------------------------------------

func _use_consumable(consumable: ConsumableData):
	if player_inventory.remove_item_by_instance_id(consumable.instance_id):
		print("Использовано: ", consumable.display_name)
	elif container_inventory and container_inventory.remove_item_by_instance_id(consumable.instance_id):
		print("Использовано: ", consumable.display_name)
	_refresh_all()
	container_state_changed.emit(container_id)

func _read_book(book: BookData):
	if player_inventory.remove_item_by_instance_id(book.instance_id):
		print("Прочитано: ", book.display_name)
	elif container_inventory and container_inventory.remove_item_by_instance_id(book.instance_id):
		print("Прочитано: ", book.display_name)
	_refresh_all()
	container_state_changed.emit(container_id)

# ------------------------------------------------------------
# ВСПОМОГАТЕЛЬНЫЕ
# ------------------------------------------------------------

func _show_item_info(item: ItemData):
	var text = TooltipGenerator.generate(item, null)
	print(text)

func _show_item_info_text(txt: String):
	print(txt)
