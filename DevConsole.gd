extends Node

var _item_database: Node = null

static var show_ids: bool = false
static var debug_tooltips: bool = false
static var show_phys_debug: bool = false
var _phys_panel: Control = null
var _npc_database: Dictionary = {}
var _npc_id_counter: int = 1

var _line_edit: LineEdit = null
var _output_label: RichTextLabel = null
var _panel: Panel = null
var _canvas_layer: CanvasLayer = null

var _console_visible: bool = false
var _command_history: Array[String] = []
var _history_index: int = -1

const ATTR_CATALOG := {
	"current_hp":               {"group": "phys", "type": "int",  "desc": "ОЗ (HP)"},
	"damage":                   {"group": "phys", "type": "int",  "desc": "Нанести урон"},
	"heal":                     {"group": "phys", "type": "int",  "desc": "Лечение"},
	"blood_volume_current":     {"group": "phys", "type": "float", "desc": "Объём крови (л)"},
	"blood_volume_max":         {"group": "phys", "type": "float", "desc": "Макс. крови (л)"},
	"heart_rate":               {"group": "phys", "type": "int",  "desc": "ЧСС (уд/мин)"},
	"heart_rate_rest":          {"group": "phys", "type": "int",  "desc": "Базовая ЧСС"},
	"blood_pressure_systolic":  {"group": "phys", "type": "int",  "desc": "Систолическое АД"},
	"blood_pressure_diastolic": {"group": "phys", "type": "int",  "desc": "Диастолическое АД"},
	"spo2":                     {"group": "phys", "type": "int",  "desc": "Насыщение O2 (%)"},
	"pain":                     {"group": "phys", "type": "int",  "desc": "Боль"},
	"stress_physiological":     {"group": "phys", "type": "int",  "desc": "Физ. стресс"},
	"stress_psychological":     {"group": "phys", "type": "int",  "desc": "Псих. стресс"},
	"temperature_body":         {"group": "phys", "type": "float", "desc": "Температура тела"},
	"breathing_rate":           {"group": "phys", "type": "int",  "desc": "Дыхание"},
	"consciousness_level":      {"group": "phys", "type": "int",  "desc": "Сознание (0-3)"},
	"endurance_current":        {"group": "phys", "type": "int",  "desc": "Выносливость"},
	"recovery_rate":            {"group": "phys", "type": "float", "desc": "Восстановление"},
	
	"trauma":                   {"group": "mind", "type": "int",  "desc": "Травма"},
	"personality.impulsivity":  {"group": "mind", "type": "int",  "desc": "Импульсивность"},
	"personality.rationality":  {"group": "mind", "type": "int",  "desc": "Рациональность"},
	"personality.empathy":      {"group": "mind", "type": "int",  "desc": "Эмпатия"},
	"personality.optimism":     {"group": "mind", "type": "int",  "desc": "Оптимизм"},
	"personality.anxiety":      {"group": "mind", "type": "int",  "desc": "Тревожность"},
	"personality.self_control": {"group": "mind", "type": "int",  "desc": "Самоконтроль"},
	"personality.trust":        {"group": "mind", "type": "int",  "desc": "Доверчивость"},
	"sensitivity.death":        {"group": "mind", "type": "int",  "desc": "Чувств. к смерти"},
	"sensitivity.blood":        {"group": "mind", "type": "int",  "desc": "Чувств. к крови"},
	"sensitivity.violence":     {"group": "mind", "type": "int",  "desc": "Чувств. к насилию"},
	"sensitivity.loneliness":   {"group": "mind", "type": "int",  "desc": "Чувств. к одиночеству"},
	"sensitivity.pain":         {"group": "mind", "type": "int",  "desc": "Чувств. к боли"},
	
	"karma":                    {"group": "stats", "type": "int",  "desc": "Карма"},
	"level":                    {"group": "stats", "type": "int",  "desc": "Уровень"},
	"experience":               {"group": "stats", "type": "int",  "desc": "Опыт"},
	"unspent_skill_points":     {"group": "stats", "type": "int",  "desc": "Очки навыков"},
	"action_points":            {"group": "stats", "type": "int",  "desc": "ОД"},
	
	"hunger":                   {"group": "survival", "type": "int", "desc": "Сытость"},
	"thirst":                   {"group": "survival", "type": "int", "desc": "Жажда"},
	"rest":                     {"group": "survival", "type": "int", "desc": "Отдых"},
	"radiation_level":          {"group": "survival", "type": "int", "desc": "Радиация (мкЗв)"},
	
	"kill":                     {"group": "action", "type": "flag", "desc": "Убить цель"},
	"revive":                   {"group": "action", "type": "flag", "desc": "Оживить"},
	"add_belief":               {"group": "action", "type": "string", "desc": "Добавить убеждение"},
	"remove_belief":            {"group": "action", "type": "string", "desc": "Удалить убеждение"},
	"add_disorder":             {"group": "action", "type": "string", "desc": "Добавить расстройство"},
	"remove_disorder":          {"group": "action", "type": "string", "desc": "Удалить расстройство"},
	"add_tag":                  {"group": "action", "type": "string", "desc": "Добавить тег"},
	"remove_tag_attr":          {"group": "action", "type": "string", "desc": "Удалить тег"}
}

func _ready():
	_item_database = get_node_or_null("/root/ItemDatabase")
	call_deferred("_add_ui")

func _add_ui():
	_canvas_layer = CanvasLayer.new()
	_canvas_layer.layer = 128
	get_tree().root.add_child(_canvas_layer)
	
	_panel = Panel.new()
	_panel.visible = false
	_panel.anchor_left = 0.0
	_panel.anchor_top = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_bottom = 0.4
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.0, 0.0, 0.0, 0.85)
	panel_style.border_width_left = 1
	panel_style.border_width_right = 1
	panel_style.border_width_bottom = 1
	panel_style.border_color = Color(0.3, 0.7, 1.0)
	_panel.add_theme_stylebox_override("panel", panel_style)
	
	_canvas_layer.add_child(_panel)
	
	var vbox = VBoxContainer.new()
	vbox.anchor_left = 0.0
	vbox.anchor_top = 0.0
	vbox.anchor_right = 1.0
	vbox.anchor_bottom = 1.0
	_panel.add_child(vbox)
	
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)
	
	_output_label = RichTextLabel.new()
	_output_label.bbcode_enabled = true
	_output_label.fit_content = true
	_output_label.scroll_active = false
	_output_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_output_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(_output_label)
	
	_line_edit = LineEdit.new()
	_line_edit.placeholder_text = "Введите команду..."
	_line_edit.add_theme_font_size_override("font_size", 14)
	_line_edit.add_theme_color_override("font_color", Color(0.3, 0.7, 1.0))
	_line_edit.text_submitted.connect(_on_command_entered)
	vbox.add_child(_line_edit)
	
	_print("[Система]: Консоль готова. help — справка.", Color.GREEN)

func _input(event: InputEvent):
	if event is InputEventKey and event.pressed and event.keycode == KEY_QUOTELEFT:
		_console_visible = !_console_visible
		_panel.visible = _console_visible
		if _console_visible:
			_line_edit.grab_focus()
			_line_edit.caret_column = _line_edit.text.length()
		get_viewport().set_input_as_handled()
		return
	
	if not _console_visible:
		return
	
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_UP:
			_history_index = clampi(_history_index + 1, -1, _command_history.size() - 1)
			if _history_index >= 0 and _history_index < _command_history.size():
				_line_edit.text = _command_history[_command_history.size() - 1 - _history_index]
				_line_edit.caret_column = _line_edit.text.length()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_DOWN:
			_history_index = clampi(_history_index - 1, -1, _command_history.size() - 1)
			if _history_index >= 0 and _history_index < _command_history.size():
				_line_edit.text = _command_history[_command_history.size() - 1 - _history_index]
				_line_edit.caret_column = _line_edit.text.length()
			else:
				_line_edit.text = ""
			get_viewport().set_input_as_handled()

func _on_command_entered(command: String):
	command = command.strip_edges()
	if command == "":
		_line_edit.clear()
		_restore_focus()
		return
	_command_history.append(command)
	_history_index = -1
	_print("> " + command, Color(0.7, 0.85, 1.0))
	
	var parts = command.split(" ", false)
	var cmd = parts[0].to_lower()
	
	match cmd:
		"help": _print_help()
		"clear": _output_label.clear()
		"show_ids": _cmd_show_ids(parts)
		"debugtooltip": _cmd_debug_tooltip(parts)
		"damage_debug": _cmd_damage_debug(parts)
		"phys_debug": _cmd_phys_debug(parts)
		"list_items": _cmd_list_items()
		"create_npc": _cmd_create_npc(parts)
		"event": _cmd_event(parts)
		"events": _cmd_events()
		"who": _cmd_who()
		"set_tag": _cmd_set_tag(parts, true)
		"remove_tag": _cmd_set_tag(parts, false)
		"show_tags": _cmd_show_tags()
		"show_relation": _cmd_show_relation(parts)
		"mod_relation": _cmd_mod_relation(parts)
		"spawn_npc": _cmd_spawn_npc(parts)
		"spawn_container":
			var main = get_tree().current_scene
			if main and main.has_method("spawn_loot_container"):
				main.spawn_loot_container()
				_print("[OK]: Контейнер создан.", Color.GREEN)
			else:
				_print("[Ошибка]: Нет метода spawn_loot_container.", Color.RED)
		"update_tags":
			var state = PlayerManager.get_my_state()
			if state:
				state.update_tags()
				_print("Теги обновлены: " + str(state.tags), Color.GREEN)
		_:
			_print("[Ошибка]: Неизвестная команда. help — справка.", Color.RED)
	
	_line_edit.clear()
	_restore_focus()

func _restore_focus():
	await get_tree().process_frame
	if _line_edit and is_instance_valid(_line_edit):
		_line_edit.grab_focus()
		_line_edit.caret_column = _line_edit.text.length()

# =============================================================================
# ПЕРЕКЛЮЧАТЕЛИ
# =============================================================================
func _cmd_phys_debug(parts: Array):
	if parts.size() > 1:
		var arg = parts[1].to_lower()
		if arg == "on" or arg == "1" or arg == "true":
			show_phys_debug = true
		elif arg == "off" or arg == "0" or arg == "false":
			show_phys_debug = false
		else:
			_print("[Ошибка]: phys_debug on|off|1|0", Color.RED)
			return
	else:
		show_phys_debug = !show_phys_debug
	
	_apply_phys_panel_state()
	_print("[Система]: phys_debug = " + str(show_phys_debug), Color.GREEN)

func _cmd_damage_debug(parts: Array):
	if parts.size() > 1:
		var arg = parts[1].to_lower()
		if arg == "on" or arg == "1" or arg == "true":
			CombatManager.damage_debug_enabled = true
		elif arg == "off" or arg == "0" or arg == "false":
			CombatManager.damage_debug_enabled = false
		else:
			_print("[Ошибка]: damage_debug on|off|1|0", Color.RED)
			return
	else:
		CombatManager.damage_debug_enabled = !CombatManager.damage_debug_enabled
	_print("[Система]: damage_debug = " + str(CombatManager.damage_debug_enabled), Color.GREEN)

func _apply_phys_panel_state():
	if show_phys_debug:
		if _phys_panel == null or not is_instance_valid(_phys_panel):
			var script = load("res://developer/PhysiologyDebugPanel.gd")
			if script:
				_phys_panel = script.new()
				_canvas_layer.add_child(_phys_panel)
			else:
				_print("[Ошибка]: Не удалось загрузить PhysiologyDebugPanel.gd", Color.RED)
				show_phys_debug = false
	else:
		if _phys_panel and is_instance_valid(_phys_panel):
			_phys_panel.queue_free()
			_phys_panel = null

# =============================================================================
# EVENT
# =============================================================================
func _cmd_event(parts: Array):
	if parts.size() < 2:
		_print("[Ошибка]: event <target> <attr> <value>", Color.RED)
		_print("  targets: player, me, или имя NPC (см. who)", Color.YELLOW)
		_print("  events — список атрибутов", Color.YELLOW)
		return
	
	var target_id = parts[1].to_lower()
	var actor = null
	var actor_id = ""
	
	if target_id == "player" or target_id == "me" or target_id == "self":
		actor = PlayerManager.get_my_state()
		actor_id = "player"
	else:
		actor = _find_npc_by_name(target_id)
		if actor:
			actor_id = actor.name
	
	if actor == null:
		_print("[Ошибка]: Цель '" + target_id + "' не найдена. who — список.", Color.RED)
		return
	
	if parts.size() < 4:
		_print("[Ошибка]: Укажите атрибут и значение.", Color.RED)
		return
	
	var attr = parts[2].to_lower()
	var raw_value = parts[3]
	
	if not ATTR_CATALOG.has(attr):
		_print("[Ошибка]: Неизвестный атрибут '" + attr + "'. events — список.", Color.RED)
		return
	
	_apply_attr_change(actor, actor_id, attr, raw_value)

func _apply_attr_change(actor, actor_id: String, attr: String, raw_value: String):
	var entry = ATTR_CATALOG[attr]
	var type = entry.type
	var value
	
	match type:
		"int":
			if not raw_value.is_valid_int():
				_print("[Ошибка]: Ожидалось целое.", Color.RED)
				return
			value = int(raw_value)
		"float":
			if not raw_value.is_valid_float():
				_print("[Ошибка]: Ожидалось число.", Color.RED)
				return
			value = float(raw_value)
		"string": value = raw_value
		"flag": value = true
	
	match attr:
		"current_hp": actor.current_hp = clampi(value, 0, 9999)
		"damage":
			if actor.has_method("apply_ranged_damage"):
				actor.apply_ranged_damage(value, "torso", false, 0)
			else:
				actor.current_hp = max(0, actor.current_hp - value)
		"heal":
			var mx = actor.max_hp if "max_hp" in actor else (actor.npc_data.max_hp if actor.npc_data else 100)
			actor.current_hp = min(mx, actor.current_hp + value)
		"blood_volume_current": actor.blood_volume_current = clampf(value, 0.0, actor.blood_volume_max)
		"blood_volume_max": actor.blood_volume_max = clampf(value, 1.0, 10.0)
		"heart_rate": actor.heart_rate = clampi(value, 20, 250)
		"heart_rate_rest": actor.heart_rate_rest = clampi(value, 30, 150)
		"blood_pressure_systolic": actor.blood_pressure_systolic = clampi(value, 40, 250)
		"blood_pressure_diastolic": actor.blood_pressure_diastolic = clampi(value, 20, 150)
		"spo2": actor.spo2 = clampi(value, 50, 100)
		"pain": actor.pain = clampi(value, 0, 100)
		"stress_physiological": actor.stress_physiological = clampi(value, 0, 100)
		"stress_psychological": actor.stress_psychological = clampi(value, 0, 100)
		"temperature_body": actor.temperature_body = clampf(value, 30.0, 45.0)
		"breathing_rate": actor.breathing_rate = clampi(value, 5, 60)
		"consciousness_level": actor.consciousness_level = clampi(value, 0, 3)
		"endurance_current": actor.endurance_current = clampi(value, 0, 100)
		"recovery_rate": actor.recovery_rate = clampf(value, 0.0, 3.0)
		
		"trauma":
			var mind = _get_mind(actor_id)
			if mind: mind.state.trauma = clampi(value, 0, 100)
		"personality.impulsivity":
			var m = _get_mind(actor_id)
			if m: m.personality.impulsivity = clampi(value, 0, 100)
		"personality.rationality":
			var m = _get_mind(actor_id)
			if m: m.personality.rationality = clampi(value, 0, 100)
		"personality.empathy":
			var m = _get_mind(actor_id)
			if m: m.personality.empathy = clampi(value, 0, 100)
		"personality.optimism":
			var m = _get_mind(actor_id)
			if m: m.personality.optimism = clampi(value, 0, 100)
		"personality.anxiety":
			var m = _get_mind(actor_id)
			if m: m.personality.anxiety = clampi(value, 0, 100)
		"personality.self_control":
			var m = _get_mind(actor_id)
			if m: m.personality.self_control = clampi(value, 0, 100)
		"personality.trust":
			var m = _get_mind(actor_id)
			if m: m.personality.trust = clampi(value, 0, 100)
		"sensitivity.death":
			var m = _get_mind(actor_id)
			if m: m.sensitivity.death = clampi(value, 0, 100)
		"sensitivity.blood":
			var m = _get_mind(actor_id)
			if m: m.sensitivity.blood = clampi(value, 0, 100)
		"sensitivity.violence":
			var m = _get_mind(actor_id)
			if m: m.sensitivity.violence = clampi(value, 0, 100)
		"sensitivity.loneliness":
			var m = _get_mind(actor_id)
			if m: m.sensitivity.loneliness = clampi(value, 0, 100)
		"sensitivity.pain":
			var m = _get_mind(actor_id)
			if m: m.sensitivity.pain = clampi(value, 0, 100)
		
		"karma":
			if "karma" in actor: actor.karma = value
		"level":
			if "level" in actor: actor.level = clampi(value, 1, 50)
		"experience":
			if "experience" in actor: actor.experience = max(0, value)
		"unspent_skill_points":
			if "unspent_skill_points" in actor: actor.unspent_skill_points = max(0, value)
		"action_points":
			if "action_points" in actor: actor.action_points = clampi(value, 0, 50)
		
		"hunger":
			if "hunger" in actor: actor.hunger = clampi(value, 0, 2500)
		"thirst":
			if "thirst" in actor: actor.thirst = clampi(value, 0, 1000)
		"rest":
			if "rest" in actor: actor.rest = clampi(value, 0, 1000)
		"radiation_level":
			if "radiation_level" in actor: actor.radiation_level = max(0, value)
		
		"kill":
			if actor.has_method("die"): actor.die()
			elif "current_hp" in actor: actor.current_hp = 0
			_print("[Event] %s убит." % actor_id, Color.RED)
			return
		"revive":
			actor.current_hp = 1
			if "consciousness_level" in actor: actor.consciousness_level = 3
			_print("[Event] %s оживлён." % actor_id, Color.GREEN)
			return
		"add_belief":
			var mb = _get_mind(actor_id)
			if mb:
				var exists = false
				for b in mb.beliefs:
					if b.id == value: exists = true; break
				if not exists:
					mb.beliefs.append({id=value, confidence="high", source="devconsole", evidence=[], changed_at="debug"})
			_print("[Event] Убеждение '%s' добавлено." % value, Color.GREEN)
			return
		"remove_belief":
			var mrb = _get_mind(actor_id)
			if mrb:
				for i in range(mrb.beliefs.size() - 1, -1, -1):
					if mrb.beliefs[i].id == value: mrb.beliefs.remove_at(i)
			_print("[Event] Убеждение '%s' удалено." % value, Color.GREEN)
			return
		"add_disorder":
			var md = _get_mind(actor_id)
			if md and value not in md.state.disorders: md.state.disorders.append(value)
			_print("[Event] Расстройство '%s' добавлено." % value, Color.GREEN)
			return
		"remove_disorder":
			var mrd = _get_mind(actor_id)
			if mrd: mrd.state.disorders.erase(value)
			_print("[Event] Расстройство '%s' удалено." % value, Color.GREEN)
			return
		"add_tag":
			if "tags" in actor and value not in actor.tags: actor.tags.append(value)
			_print("[Event] Тег '%s' добавлен." % value, Color.GREEN)
			return
		"remove_tag_attr":
			if "tags" in actor: actor.tags.erase(value)
			_print("[Event] Тег '%s' удалён." % value, Color.GREEN)
			return
	
	if actor.has_method("recalc_derived_physiology"):
		actor.recalc_derived_physiology()
	_print("[Event] %s → %s = %s" % [actor_id, attr, str(value)], Color.GREEN)

func _get_mind(actor_id: String):
	var mm = get_node_or_null("/root/MindManager")
	if not mm: return null
	return mm.get_mind(actor_id)

func _cmd_events():
	_print("=== АТРИБУТЫ ===", Color.CYAN)
	_print("event <target> <attr> <value>", Color.YELLOW)
	var groups = {"phys": "ФИЗИОЛОГИЯ", "mind": "ПСИХИКА", "stats": "СТАТЫ", "survival": "ВЫЖИВАНИЕ", "action": "ДЕЙСТВИЯ"}
	for g_key in ["phys", "mind", "stats", "survival", "action"]:
		_print("--- " + groups[g_key] + " ---", Color.CYAN)
		var keys = ATTR_CATALOG.keys()
		keys.sort()
		for key in keys:
			var e = ATTR_CATALOG[key]
			if e.group == g_key:
				_print("  " + key + " — " + e.desc, Color.WHITE)

func _cmd_who():
	_print("=== ЦЕЛИ ===", Color.CYAN)
	_print("  player", Color.WHITE)
	for npc in get_tree().get_nodes_in_group("npcs"):
		if npc is NpcBase and not npc.is_dead:
			var n = npc.name
			if npc.npc_data and npc.npc_data.display_name != "":
				n += " (" + npc.npc_data.display_name + ")"
			_print("  " + n, Color.WHITE)

func _find_npc_by_name(npc_name: String) -> Node:
	for npc in get_tree().get_nodes_in_group("npcs"):
		if npc is NpcBase and npc.name == npc_name:
			return npc
	return null

func _cmd_set_tag(parts: Array, add: bool):
	if parts.size() < 2:
		_print("[Ошибка]: Укажите тег.", Color.RED)
		return
	var tag = parts[1]
	var state = PlayerManager.get_my_state()
	if not state: return
	if add:
		if tag in state.tags:
			_print("[Инфо]: Уже есть.", Color.YELLOW)
			return
		state.tags.append(tag)
		_print("[OK]: '" + tag + "' добавлен.", Color.GREEN)
	else:
		if tag not in state.tags:
			_print("[Инфо]: Не найден.", Color.YELLOW)
			return
		state.tags.erase(tag)
		_print("[OK]: '" + tag + "' удалён.", Color.GREEN)
	var rel_mgr = get_node_or_null("/root/RelationManager")
	if rel_mgr: rel_mgr.recalculate_all_bases(state.tags)

func _cmd_show_tags():
	var state = PlayerManager.get_my_state()
	if not state: return
	if state.tags.is_empty():
		_print("[Инфо]: Тегов нет.", Color.WHITE)
	else:
		_print("=== ТЕГИ ===", Color.CYAN)
		for tag in state.tags: _print("  " + tag, Color.WHITE)

func _cmd_show_relation(parts: Array):
	if parts.size() < 2: return
	var rel_mgr = get_node_or_null("/root/RelationManager")
	if not rel_mgr: return
	_print("=== %s ===" % parts[1], Color.YELLOW)
	_print("  Итог: %.1f (%s)" % [rel_mgr.get_opinion(parts[1]), rel_mgr.get_opinion_level(parts[1])], Color.WHITE)
	_print("  База: %.1f  Дельта: %.1f" % [rel_mgr.get_base(parts[1]), rel_mgr.get_delta(parts[1])], Color.WHITE)

func _cmd_mod_relation(parts: Array):
	if parts.size() < 3: return
	var rel_mgr = get_node_or_null("/root/RelationManager")
	if not rel_mgr: return
	rel_mgr.modify_opinion(parts[1], float(parts[2]), "Консоль")
	_print("[OK]: Отношение = %.1f" % rel_mgr.get_opinion(parts[1]), Color.GREEN)

func _cmd_spawn_npc(parts: Array):
	if parts.size() < 2: return
	if not _npc_database.has(parts[1]):
		_print("[Ошибка]: NPC не найден.", Color.RED)
		return
	var main = get_tree().current_scene
	if main and main.has_method("spawn_npc"):
		main.spawn_npc(_npc_database[parts[1]])
		_print("[OK]: " + parts[1], Color.GREEN)

func _cmd_create_npc(parts: Array):
	if parts.size() < 2: return
	var rank = int(parts[1]) if parts[1].is_valid_int() else 5
	var faction = parts[2] if parts.size() >= 3 else FactionTags.get_all()[randi() % FactionTags.get_all().size()]
	if not FactionTags.is_valid(faction):
		_print("[Ошибка]: Фракция не найдена.", Color.RED)
		return
	var gen = get_node_or_null("/root/NpcGenerator")
	if not gen: return
	var npc_dict = gen.generate_npc(rank, faction)
	var uid = "npc_" + str(_npc_id_counter)
	_npc_id_counter += 1
	npc_dict["npc_id"] = uid
	_npc_database[uid] = npc_dict
	_print("[OK]: " + uid + " создан. spawn_npc " + uid, Color.GREEN)

func _cmd_show_ids(parts: Array):
	if parts.size() > 1:
		var arg = parts[1].to_lower()
		if arg == "on" or arg == "1": show_ids = true
		elif arg == "off" or arg == "0": show_ids = false
	else:
		show_ids = !show_ids
	_print("[Система]: show_ids = " + str(show_ids), Color.GREEN)

func _cmd_debug_tooltip(parts: Array):
	if parts.size() > 1:
		var arg = parts[1].to_lower()
		if arg == "on" or arg == "1": debug_tooltips = true
		elif arg == "off" or arg == "0": debug_tooltips = false
	else:
		debug_tooltips = !debug_tooltips
	_print("[Система]: debug_tooltips = " + str(debug_tooltips), Color.GREEN)

func _cmd_list_items():
	if not _item_database: return
	_print("=== ПРЕДМЕТЫ ===", Color.YELLOW)
	for key in _item_database._items:
		_print("  " + key, Color.WHITE)

func _print_help():
	_print("=== КОМАНДЫ ===", Color.YELLOW)
	_print("  help / clear", Color.WHITE)
	_print("  show_ids on|off|1|0", Color.WHITE)
	_print("  debugtooltip on|off|1|0", Color.WHITE)
	_print("  damage_debug on|off|1|0", Color.WHITE)
	_print("  phys_debug on|off|1|0   - панель физиологии", Color.WHITE)
	_print("  list_items", Color.WHITE)
	_print("  create_npc <rank> [faction]", Color.WHITE)
	_print("  spawn_npc <id>", Color.WHITE)
	_print("  spawn_container", Color.WHITE)
	_print("  set_tag / remove_tag / show_tags", Color.WHITE)
	_print("  show_relation <id> / mod_relation <id> <delta>", Color.WHITE)
	_print("  update_tags", Color.WHITE)
	_print("  who                     - список целей", Color.WHITE)
	_print("  events                  - список атрибутов", Color.WHITE)
	_print("  event <target> <attr> <value>", Color.WHITE)

func _print(text: String, color: Color = Color.WHITE):
	if not _output_label: return
	_output_label.append_text("[color=#" + color.to_html() + "]" + text + "[/color]\n")
	if _output_label.get_parent() is ScrollContainer:
		var scroll = _output_label.get_parent() as ScrollContainer
		await get_tree().process_frame
		scroll.scroll_vertical = scroll.get_v_scroll_bar().max_value
