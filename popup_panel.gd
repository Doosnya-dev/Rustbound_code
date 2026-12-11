extends Control

@onready var content_label: RichTextLabel = $BackgroundPanel/ContentLabel
@onready var background_panel: Panel = $BackgroundPanel

func _ready():
	# Подгоняем размер фона под текст
	content_label.resized.connect(_on_content_resized)
	hide()

func _process(_delta):
	if visible:
		# Плавно следуем за мышью с небольшим смещением
		var mouse_pos = get_viewport().get_mouse_position()
		global_position = mouse_pos + Vector2(16, 16)
		
		# Не даём тултипу уйти за экран
		var screen_size = get_viewport().get_visible_rect().size
		global_position.x = clamp(global_position.x, 0, screen_size.x - size.x)
		global_position.y = clamp(global_position.y, 0, screen_size.y - size.y)

func show_tooltip(text: String):
	content_label.clear()
	content_label.append_text(text)
	# Размер обновится автоматически по сигналу resized
	show()

func hide_tooltip():
	hide()

func _on_content_resized():
	# Подгоняем фон под размер текста
	background_panel.size = content_label.size + Vector2(16, 8)
	# Подгоняем весь Control под размер панели
	size = background_panel.size
