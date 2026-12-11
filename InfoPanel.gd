extends Panel
class_name InfoPanel

# Узлы (создадутся в _ready)
var item_sprite: TextureRect
var item_name_label: Label
var item_stats_label: RichTextLabel
var rotate_left_btn: Button
var rotate_right_btn: Button

var current_item: ItemData = null
var frames: Array[Texture2D] = []
var current_frame: int = 0

func _ready():
	# Создаём структуру
	var vbox = VBoxContainer.new()
	vbox.anchor_right = 1.0
	vbox.anchor_bottom = 1.0
	add_child(vbox)

	item_name_label = Label.new()
	item_name_label.add_theme_font_size_override("font_size", 16)
	item_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(item_name_label)

	item_sprite = TextureRect.new()
	item_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item_sprite.custom_minimum_size = Vector2(128, 128)
	vbox.add_child(item_sprite)

	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(hbox)
	rotate_left_btn = Button.new()
	rotate_left_btn.text = "<"
	rotate_left_btn.pressed.connect(_on_rotate.bind(-1))
	hbox.add_child(rotate_left_btn)
	rotate_right_btn = Button.new()
	rotate_right_btn.text = ">"
	rotate_right_btn.pressed.connect(_on_rotate.bind(1))
	hbox.add_child(rotate_right_btn)

	item_stats_label = RichTextLabel.new()
	item_stats_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	item_stats_label.bbcode_enabled = true
	vbox.add_child(item_stats_label)

	clear_info()

func clear_info():
	current_item = null
	frames.clear()
	item_sprite.texture = null
	item_name_label.text = ""
	item_stats_label.clear()
	rotate_left_btn.disabled = true
	rotate_right_btn.disabled = true

func show_item(item: ItemData):
	current_item = item
	item_name_label.text = item.display_name
	if item.has_method("get_icon_frames"):
		frames = item.get_icon_frames()
	elif item.get("icon_frames") != null:
		frames = item.icon_frames
	else:
		frames = [item.icon] if item.icon else []
	current_frame = 0
	_update_sprite()
	var stats_text = "[b]ОПИСАНИЕ:[/b]\n" + item.description + "\n\n"
	stats_text += "[b]Вес:[/b] " + str(item.weight) + " кг\n"
	if item is WeaponData:
		var w = item as WeaponData
		stats_text += "[b]Урон:[/b] " + str(w.damage_min) + "-" + str(w.damage_max) + "\n"
		stats_text += "[b]Тип урона:[/b] " + w.damage_type + "\n"
	item_stats_label.clear()
	item_stats_label.append_text(stats_text)
	rotate_left_btn.disabled = frames.size() <= 1
	rotate_right_btn.disabled = frames.size() <= 1

func _on_rotate(direction: int):
	if frames.size() == 0: return
	current_frame = (current_frame + direction + frames.size()) % frames.size()
	_update_sprite()

func _update_sprite():
	if frames.size() > 0 and current_frame < frames.size():
		item_sprite.texture = frames[current_frame]
