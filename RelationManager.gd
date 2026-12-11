extends Node

class RelationData:
	var base_opinion: float = 0.0
	var delta: float = 0.0
	var last_interaction_time: int = 0
	var memory: Array = []
	var cached_tags: Array[String] = []   # теги игрока, по которым вычислялась база
	
	func get_total() -> float:
		return clamp(base_opinion + delta, -100.0, 300.0)
	
	func get_level() -> int:
		var total = get_total()
		if total <= -76: return -3
		elif total <= -41: return -2
		elif total <= -11: return -1
		elif total <= 10: return 0
		elif total <= 40: return 1
		elif total <= 75: return 2
		elif total <= 120: return 3
		elif total <= 200: return 4
		elif total <= 300: return 5
		else: return 6

var _relations: Dictionary = {}

const DECAY_RATE = 0.99
const MEMORY_LIMIT = 20

signal relation_changed(npc_id: String, new_value: float)
signal relation_level_changed(npc_id: String, old_level: int, new_level: int)

func get_opinion(npc_instance_id: String) -> float:
	if _relations.has(npc_instance_id):
		return _relations[npc_instance_id].get_total()
	return 0.0

func _apply_softcap(delta: float, current: float) -> float:
	if delta == 0:
		return 0
	
	# Положительная репутация: софткап после +300 до +500
	if delta > 0 and current > 300:
		var excess = current - 300  # сколько уже сверх 300
		var max_excess = 200        # до 500
		var multiplier = 1.0 - (excess / max_excess)
		multiplier = clamp(multiplier, 0.0, 1.0)
		return delta * multiplier
	
	# Отрицательная репутация: софткап после -250 до -500
	if delta < 0 and current < -250:
		var excess = abs(current) - 250
		var max_excess = 250        # до -500
		var multiplier = 1.0 - (excess / max_excess)
		multiplier = clamp(multiplier, 0.0, 1.0)
		return delta * multiplier
	
	return delta

func get_opinion_level(npc_instance_id: String) -> String:
	var data = _relations.get(npc_instance_id)
	if not data:
		return "Неизвестно"
	var level = data.get_level()
	match level:
		-3: return "Враг"
		-2: return "Недруг"
		-1: return "Напряжённые"
		0: return "Нейтральный"
		1: return "Симпатичный"
		2: return "Дружелюбный"
		3: return "Друг"
		4: return "Близкий друг"
		5: return "Партнёр"
		6: return "Соулмейт"
		_: return "Неизвестно"

func modify_opinion(npc_instance_id: String, delta: float, reason: String = ""):
	if not _relations.has(npc_instance_id):
		_create_relation_record(npc_instance_id, 0.0)
	
	var data = _relations[npc_instance_id]
	var old_level = data.get_level()
	data.delta = clamp(data.delta + delta, -100.0, 300.0)
	data.last_interaction_time = _get_current_time()
	
	if reason != "":
		_add_memory(npc_instance_id, reason, delta)
	
	var new_level = data.get_level()
	if old_level != new_level:
		relation_level_changed.emit(npc_instance_id, old_level, new_level)
	
	relation_changed.emit(npc_instance_id, data.get_total())
	var mind_mgr = get_node_or_null("/root/MindManager")
	if mind_mgr:
		mind_mgr.process_event("player", "relation_change", {
			"npc": npc_instance_id,
			"delta": delta,
			"tags": ["social"],
			"participants": ["player", npc_instance_id]
		})

func recalculate_all_bases(player_tags: Array[String]):
	var npc_data_cache = {}
	for npc_id in _relations.keys():
		var npc = _get_npc_by_instance_id(npc_id)
		if npc and npc.npc_data:
			var pref_key = npc.npc_data.resource_path
			if not npc_data_cache.has(pref_key):
				npc_data_cache[pref_key] = npc.npc_data
			var npc_data = npc_data_cache[pref_key]
			var new_base = _calculate_base_opinion(npc_data, player_tags)
			var old_level = _relations[npc_id].get_level()
			_relations[npc_id].base_opinion = new_base
			var new_level = _relations[npc_id].get_level()
			if old_level != new_level:
				relation_level_changed.emit(npc_id, old_level, new_level)

func apply_decay():
	var current_time = _get_current_time()
	for npc_id in _relations.keys():
		var data = _relations[npc_id]
		var days_passed = (current_time - data.last_interaction_time) / 24.0
		if days_passed > 0:
			var old_level = data.get_level()
			data.delta *= pow(DECAY_RATE, days_passed)
			if abs(data.delta) < 0.1:
				data.delta = 0.0
			var new_level = data.get_level()
			if old_level != new_level:
				relation_level_changed.emit(npc_id, old_level, new_level)

func get_memory(npc_instance_id: String) -> Array:
	if _relations.has(npc_instance_id):
		return _relations[npc_instance_id].memory
	return []

func get_delta(npc_instance_id: String) -> float:
	if _relations.has(npc_instance_id):
		return _relations[npc_instance_id].delta
	return 0.0

func get_base(npc_instance_id: String) -> float:
	if _relations.has(npc_instance_id):
		return _relations[npc_instance_id].base_opinion
	return 0.0

func _calculate_base_opinion(npc_data: NpcData, player_tags: Array[String]) -> float:
	if not npc_data or npc_data.preferences.is_empty():
		return 0.0
	
	var sum = 0.0
	var count = 0
	for pref in npc_data.preferences:
		var tag = pref.get("tag", "")
		var weight = pref.get("weight", 0)
		if tag == "" or weight == 0:
			continue
		if tag in player_tags:
			sum += weight
			count += 1
			if count >= 10:
				break
	
	if count == 0:
		return 0.0
	
	var average = sum / count
	var base = clamp(average * 20.0, -100.0, 300.0)
	
	if npc_data.faction_id != "":
		var player_state = PlayerManager.get_my_state()
		if player_state and player_state.faction_reputation.has(npc_data.faction_id):
			var faction_mod = player_state.faction_reputation[npc_data.faction_id] * 0.3
			base = clamp(base + faction_mod, -100.0, 300.0)
	
	return base

func _create_relation_record(npc_instance_id: String, base_value: float):
	var data = RelationData.new()
	data.base_opinion = base_value
	data.delta = 0.0
	data.last_interaction_time = _get_current_time()
	_relations[npc_instance_id] = data

func _add_memory(npc_id: String, reason: String, delta: float):
	if not _relations.has(npc_id):
		return
	var data = _relations[npc_id]
	var event = {
		"time": _get_current_time(),
		"reason": reason,
		"delta": delta
	}
	data.memory.append(event)
	if data.memory.size() > MEMORY_LIMIT:
		data.memory.pop_front()

func _get_current_time() -> int:
	var tm = get_node_or_null("/root/TimeManager")
	if tm:
		return tm.day * 24 + tm.hour
	return 0

func _get_npc_by_instance_id(instance_id: String) -> Node:
	var main = get_tree().current_scene
	if main and main.has_method("get_npc_by_id"):
		return main.get_npc_by_id(instance_id)
	
	for npc in get_tree().get_nodes_in_group("npcs"):
		if npc.name == instance_id or str(npc.get_instance_id()) == instance_id:
			return npc
	return null

func get_all_possible_tags() -> Array[String]:
	var tags: Array[String] = []
	
	# Расы
	tags.append_array(["race_shark", "race_dragon", "race_cat", "race_dog", "race_fox", "race_gecko", "race_rat", "race_snake", "race_wolf", "race_xenomorph", "race_deathclaw_sentient"])
	
	# Пол, транс, ориентация, возраст
	tags.append_array(["gender_male", "gender_female"])
	tags.append_array(["trans_masc_partial", "trans_masc_full", "trans_fem_partial", "trans_fem_full"])
	tags.append_array(["orientation_hetero", "orientation_homo", "orientation_asexual"])
	tags.append_array(["age_young", "age_mid", "age_old"])
	
	# SPECIAL (индексы 0-24)
	var attrs = ["strength", "dexterity", "endurance", "perception", "charisma", "intelligence", "wisdom", "luck"]
	for attr in attrs:
		for i in range(25):
			tags.append(attr + "_" + str(i))
	
	# Перки
	tags.append_array(["perk_alchemist", "perk_bedroom_diplomat", "perk_berserk", "perk_blacksmith", "perk_charmer", "perk_dirty_tricks", "perk_doctor", "perk_energy_vampire", "perk_fellow", "perk_ghost", "perk_ghoul_friend", "perk_hacker", "perk_heavy_gunner", "perk_husk_lord", "perk_immortal_duo", "perk_irresistible", "perk_legendary_luck", "perk_lucky_miss", "perk_manipulator", "perk_mechanic", "perk_melee_master", "perk_mouse_shot", "perk_mutant", "perk_pathfinder", "perk_precise_strike", "perk_psionic", "perk_pure_genome", "perk_pyromaniac", "perk_rad_resistant", "perk_rat_nose", "perk_runner", "perk_sapper", "perk_sniper", "perk_stalker", "perk_sweet_tooth", "perk_thug", "perk_toughness", "perk_ven_fist"])
	
	# Черты
	tags.append_array(["trait_ace", "trait_bad_shot", "trait_bloodfeast", "trait_bookworm", "trait_cannibal", "trait_dumb", "trait_fluffy", "trait_frail", "trait_good_legs", "trait_herbivore", "trait_hetero", "trait_holeypocket", "trait_homo", "trait_juggernaut", "trait_lucky", "trait_masochist", "trait_pornlover", "trait_ptsd", "trait_sadist", "trait_smart", "trait_strongman", "trait_suicidal", "trait_tough", "trait_trader", "trait_unlucky", "trait_wimp", "trait_zen"])
	
	return tags

func ensure_updated(npc_instance_id: String):
	if not _relations.has(npc_instance_id):
		# Если записи нет — создаём с базой 0
		_create_relation_record(npc_instance_id, 0.0)
		# И сразу считаем базу
		_recalculate_for_npc(npc_instance_id)
		return
	
	var data = _relations[npc_instance_id]
	var player_state = PlayerManager.get_my_state()
	if not player_state:
		return
	
	# Проверяем, изменились ли теги игрока с момента последнего пересчёта
	if data.cached_tags != player_state.tags:
		# Теги изменились — пересчитываем базу
		_recalculate_for_npc(npc_instance_id)

func _recalculate_for_npc(npc_instance_id: String):
	if not _relations.has(npc_instance_id):
		return
	var npc = _get_npc_by_instance_id(npc_instance_id)
	if not npc or not npc.npc_data:
		return
	var player_state = PlayerManager.get_my_state()
	if not player_state:
		return
	
	var new_base = _calculate_base_opinion(npc.npc_data, player_state.tags)
	var data = _relations[npc_instance_id]
	data.base_opinion = new_base
	data.cached_tags = player_state.tags.duplicate()

# =============================================================================
# СЕТЕВАЯ СИНХРОНИЗАЦИЯ ОТНОШЕНИЙ
# =============================================================================

@rpc("authority", "call_local", "reliable")
func sync_relation(npc_id: String, new_opinion: float):
	if not _relations.has(npc_id):
		_create_relation_record(npc_id, 0.0)
	var data = _relations[npc_id]
	data.delta = new_opinion - data.base_opinion
	relation_changed.emit(npc_id, new_opinion)

func modify_opinion_networked(npc_instance_id: String, delta: float, reason: String = ""):
	var api = get_node_or_null("/root/NetworkGameplayAPI")
	if api and not multiplayer.is_server():
		var npc = _get_npc_by_instance_id(npc_instance_id)
		if npc:
			api.request_modify_relation(npc, delta, reason, PlayerManager.get_my_state())
		return
	_modify_opinion_local(npc_instance_id, delta, reason)

func _modify_opinion_local(npc_instance_id: String, delta: float, reason: String = ""):
	if not _relations.has(npc_instance_id):
		_create_relation_record(npc_instance_id, 0.0)
	var data = _relations[npc_instance_id]
	var old_level = data.get_level()
	data.delta = clamp(data.delta + delta, -100.0, 300.0)
	data.last_interaction_time = _get_current_time()
	if reason != "":
		_add_memory(npc_instance_id, reason, delta)
	var new_level = data.get_level()
	if old_level != new_level:
		relation_level_changed.emit(npc_instance_id, old_level, new_level)
	relation_changed.emit(npc_instance_id, data.get_total())
	# Если мы сервер, рассылаем обновление
	if multiplayer.is_server():
		sync_relation.rpc(npc_instance_id, data.get_total())
