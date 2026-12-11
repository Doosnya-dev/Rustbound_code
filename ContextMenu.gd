extends PopupPanel

# Сигнал, который мы будем отправлять, когда игрок выберет действие
signal action_selected(action: String, item: ItemData)

# Переменная для хранения предмета, с которым работаем
var current_item: ItemData

func _ready():
	# Подключаем нажатия кнопок к функции _on_action
	$VBoxContainer/BtnInspect.pressed.connect(_on_action.bind("inspect"))
	$VBoxContainer/BtnUse.pressed.connect(_on_action.bind("use"))
	$VBoxContainer/BtnEquip.pressed.connect(_on_action.bind("equip"))
	$VBoxContainer/BtnDiscard.pressed.connect(_on_action.bind("discard"))

# Публичная функция для вызова меню
func setup(item: ItemData):
	current_item = item
	# Здесь позже можно включать/выключать кнопки в зависимости от типа предмета
	# Например, для оружия скрыть "Экипировать", а для брони — "Использовать".
	
	# Показываем панель в позиции мыши
	popup(Rect2i(get_viewport().get_mouse_position(), Vector2i(200, 150)))

# Обработчик выбора действия
func _on_action(action: String):
	emit_signal("action_selected", action, current_item)
	hide()
