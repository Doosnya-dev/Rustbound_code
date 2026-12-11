extends Panel

var _vbox: VBoxContainer = null
var _actor_blocks: Dictionary = {}

func _ready():
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 0.35
	anchor_bottom = 1.0
	offset_left = 10
	offset_top = 10
	offset_right = 0
	offset_bottom = -10
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.85)
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.3, 0.7, 1.0)
	add_theme_stylebox_override("panel", style)
	
	var margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(scroll)
	
	_vbox = VBoxContainer.new()
	_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(_vbox)
	
	var timer = Timer.new()
	timer.wait_time = 0.2
	timer.timeout.connect(_refresh)
	add_child(timer)
	timer.start()
	_refresh()

func _refresh():
	var active_ids: Array = []
	
	var player = PlayerManager.get_my_state()
	if player:
		active_ids.append("__player__")
		_ensure_block("__player__", "PLAYER")
		_update_block("__player__", player, true)
	
	for npc in get_tree().get_nodes_in_group("npcs"):
		if npc is NpcBase and not npc.is_dead:
			var id = npc.name
			active_ids.append(id)
			_ensure_block(id, "NPC: " + id)
			_update_block(id, npc, false)
	
	for id in _actor_blocks.keys():
		if id not in active_ids:
			var block = _actor_blocks[id]
			if block and is_instance_valid(block["root"]):
				block["root"].queue_free()
			_actor_blocks.erase(id)

func _ensure_block(actor_id: String, title: String):
	if _actor_blocks.has(actor_id):
		return
	
	var root = VBoxContainer.new()
	root.add_theme_constant_override("separation", 1)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vbox.add_child(root)
	
	var title_lbl = Label.new()
	title_lbl.text = "=== " + title + " ==="
	title_lbl.add_theme_color_override("font_color", Color.CYAN)
	title_lbl.add_theme_font_size_override("font_size", 13)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title_lbl)
	
	var keys = ["hp", "heart", "pain", "stress", "mind", "speed", "spacer"]
	var labels = {}
	for key in keys:
		var lbl = Label.new()
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(lbl)
		labels[key] = lbl
	
	_actor_blocks[actor_id] = {
		"root": root,
		"labels": labels,
		"title": title_lbl
	}

func _update_block(actor_id: String, actor, is_player: bool):
	var block = _actor_blocks.get(actor_id)
	if not block:
		return
	var labels = block["labels"]
	
	var max_hp = actor.max_hp if is_player else (actor.npc_data.max_hp if actor.npc_data else 0)
	
	labels["hp"].text = "HP: %d/%d   Кровь: %.2f/%.2f" % [actor.current_hp, max_hp, actor.blood_volume_current, actor.blood_volume_max]
	labels["heart"].text = "ЧСС: %d   АД: %d/%d   SpO2: %d%%" % [actor.heart_rate, actor.blood_pressure_systolic, actor.blood_pressure_diastolic, actor.spo2]
	labels["pain"].text = "Боль: %d   Дых: %d   T: %.1f" % [actor.pain, actor.breathing_rate, actor.temperature_body]
	labels["stress"].text = "Стресс физ: %d   псих: %d" % [actor.stress_physiological, actor.stress_psychological]
	labels["mind"].text = "Сознание: %d   Точность: %+d" % [actor.consciousness_level, actor.accuracy_modifier]
	labels["speed"].text = "Скорость: %.2f   Паника: %.2f" % [actor.speed_modifier, actor.panic_chance]
	labels["spacer"].text = ""
	var organs_dead_str = ""
	if actor.has_method("get_organs") and actor.get_organs():
		var o = actor.get_organs()
		for slot in o.get_all_slots():
			if o.is_organ_dead(slot):
				organs_dead_str += slot + " "
	
	if organs_dead_str != "":
		labels["spacer"].text = "Отказали: " + organs_dead_str
	else:
		labels["spacer"].text = ""
