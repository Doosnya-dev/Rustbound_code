extends CanvasLayer

# Типы окон для будущих проверок
enum WindowType { LOOT, INVENTORY, TRADE, DIALOG, CRAFT, NONE }

var hud: HUD = null
var current_window: Control = null
var current_window_type: int = WindowType.NONE
var modal_blocker: ColorRect = null
var _old_hud_mouse_filter: int = Control.MOUSE_FILTER_STOP

func _ready():
	modal_blocker = ColorRect.new()
	modal_blocker.color = Color(0, 0, 0, 0.5)
	modal_blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_blocker.hide()
	add_child(modal_blocker)

# --- Публичные методы ---

func set_hud(new_hud: HUD):
	hud = new_hud
	_old_hud_mouse_filter = hud.mouse_filter if hud else Control.MOUSE_FILTER_STOP

func open_window(window: Control, block_input: bool = true, win_type: int = WindowType.NONE):
	# Правка 2: Защита от двойного открытия
	if current_window == window:
		return
	
	_close_window_internal()
	current_window_type = win_type
	
	if block_input:
		if hud:
			_old_hud_mouse_filter = hud.mouse_filter
			hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		modal_blocker.show()
	
	add_child(window)
	current_window = window

func close_current_window():
	_close_window_internal()

func has_modal() -> bool:
	return current_window != null

# Правка 3: Удобная проверка типа окна
func is_window_open(win_type: int) -> bool:
	return current_window_type == win_type

# --- Приватная логика ---

func _close_window_internal():
	if current_window:
		current_window.queue_free()
		current_window = null
		modal_blocker.hide()
		if hud:
			hud.mouse_filter = _old_hud_mouse_filter
		current_window_type = WindowType.NONE

var _modal_stack: Array[Control] = []

func open_modal(ui: Control):
	_modal_stack.append(ui)
	# Блокируем ввод для MainGame (можно через input_filter)

func close_modal():
	if _modal_stack.size() > 0:
		_modal_stack.pop_back()

func is_modal_open() -> bool:
	return _modal_stack.size() > 0
