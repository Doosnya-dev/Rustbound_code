
extends Node

# =============================================================================
# СИГНАЛЫ
# =============================================================================

signal mind_changed(actor_id: String)
signal disorder_added(actor_id: String, disorder_id: String)
signal disorder_removed(actor_id: String, disorder_id: String)


# =============================================================================
# ДАННЫЕ
# =============================================================================

# actor_id -> peer_id
# Сам MindState хранится только внутри PlayerState.
var _actor_peer_map: Dictionary = {}

var _player_manager: Node
var _time_manager: Node


# =============================================================================
# ИНИЦИАЛИЗАЦИЯ
# =============================================================================

func _ready() -> void:
	_player_manager = get_node_or_null("/root/PlayerManager")
	_time_manager = get_node_or_null("/root/TimeManager")

	if _time_manager and _time_manager.has_signal("hour_passed"):
		if not _time_manager.hour_passed.is_connected(_on_hour_passed):
			_time_manager.hour_passed.connect(_on_hour_passed)

	if _player_manager:
		if _player_manager.has_signal("player_joined"):
			if not _player_manager.player_joined.is_connected(_on_player_joined):
				_player_manager.player_joined.connect(_on_player_joined)

		if _player_manager.has_signal("player_left"):
			if not _player_manager.player_left.is_connected(_on_player_left):
				_player_manager.player_left.connect(_on_player_left)

		# Подхватываем игроков, созданных до MindManager.
		if _player_manager.has_method("get_all_players"):
			var players = _player_manager.get_all_players()

			if players is Dictionary:
				for peer_id in players:
					_on_player_joined(int(peer_id), players[peer_id])

			elif players is Array:
				for player_state in players:
					if player_state is PlayerState:
						_on_player_joined(
							player_state.peer_id,
							player_state
						)


# =============================================================================
# ПРИВЯЗКА К PLAYERSTATE
# =============================================================================

func _on_player_joined(
	peer_id: int,
	player_state: PlayerState
) -> void:
	if player_state == null:
		return

	var actor_id := "player_" + str(peer_id)
	_actor_peer_map[actor_id] = peer_id

	if player_state.mind == null:
		player_state.mind = MindState.new()

	player_state.mind.initialize()
	mind_changed.emit(actor_id)


func _on_player_left(peer_id: int) -> void:
	var actor_id := "player_" + str(peer_id)
	_actor_peer_map.erase(actor_id)


func _get_player_state(actor_id: String) -> PlayerState:
	if actor_id.is_empty() or _player_manager == null:
		return null

	if not _actor_peer_map.has(actor_id):
		return null

	if not _player_manager.has_method("get_player"):
		return null

	var peer_id: int = int(_actor_peer_map[actor_id])
	var player_state = _player_manager.get_player(peer_id)

	if player_state is PlayerState:
		return player_state

	return null


func get_mind(actor_id: String) -> MindState:
	var player_state := _get_player_state(actor_id)

	if player_state == null:
		return null

	if player_state.mind == null:
		player_state.mind = MindState.new()

	player_state.mind.initialize()
	return player_state.mind


func has_mind(actor_id: String) -> bool:
	return get_mind(actor_id) != null


func set_mind(actor_id: String, mind: MindState) -> void:
	if mind == null:
		return

	var player_state := _get_player_state(actor_id)

	if player_state == null:
		return

	mind.initialize()
	player_state.mind = mind

	mind_changed.emit(actor_id)


func remove_mind(actor_id: String) -> void:
	var player_state := _get_player_state(actor_id)

	if player_state != null:
		player_state.mind = MindState.new()

	_actor_peer_map.erase(actor_id)


# =============================================================================
# КАТЕГОРИИ ПСИХОЛОГИЧЕСКОГО ОПЫТА
# =============================================================================

func _get_event_categories(
	event_type: String,
	data: Dictionary
) -> Array[String]:
	var categories: Array[String] = []

	match event_type:
		"damage":
			categories.append("pain")

		"pain":
			categories.append("pain")

		"threat", "near_miss":
			categories.append("threat")

		"kill":
			categories.append("violence")

			var target_category := str(
				data.get("target_category", "")
			).to_lower()

			if target_category in [
				"infected",
				"mutant",
				"monster"
			]:
				categories.append("infected")

			if data.get("is_ally", false):
				categories.append("death")
				categories.append("loss")

		"death_of_ally":
			categories.append("death")
			categories.append("loss")

		"betrayal":
			categories.append("betrayal")

		"prolonged_isolation":
			categories.append("isolation")

	if data.get("is_infected", false):
		categories.append("infected")

	if data.get("is_bloody", false):
		categories.append("blood")

	var additional_categories: Array = data.get("categories", [])

	for category in additional_categories:
		var category_name := str(category)

		if not category_name.is_empty():
			categories.append(category_name)

	# Удаляем повторы.
	var unique_categories: Array[String] = []

	for category in categories:
		if category not in unique_categories:
			unique_categories.append(category)

	return unique_categories


func _get_exposure_multiplier(data: Dictionary) -> float:
	var context := str(data.get("exposure_context", "direct"))

	match context:
		"observation":
			return 0.2

		"near":
			return 0.5

		"direct":
			return 1.0

		"survived":
			return 1.25

		"repeated":
			return 0.75

		_:
			return 1.0


func _register_event_experience(
	mind: MindState,
	categories: Array[String],
	data: Dictionary
) -> void:
	var base_exposure := maxf(
		0.0,
		float(data.get("exposure_amount", 1.0))
	)

	var multiplier := _get_exposure_multiplier(data)
	var exposure := base_exposure * multiplier

	for category in categories:
		mind.register_exposure(category, exposure)


# =============================================================================
# ЗНАЧИМОСТЬ СОБЫТИЙ
# =============================================================================

func _calculate_importance(
	event_type: String,
	data: Dictionary
) -> float:
	var importance := 0.0

	match event_type:
		"damage":
			var damage_amount := float(data.get("amount", 0.0))
			var severity := clampf(
				float(data.get("severity", 1.0)),
				0.5,
				2.0
			)

			importance = (20.0 + damage_amount * 0.5) * severity

		"pain":
			importance = 20.0 + float(
				data.get("intensity", 0.0)
			) * 0.6

		"threat":
			importance = 45.0

		"near_miss":
			importance = 50.0

		"kill":
			importance = 65.0

			if data.get("is_ally", false):
				importance += 20.0

			if data.get("is_innocent", false):
				importance += 10.0

		"death_of_ally":
			importance = 90.0

		"betrayal":
			importance = 85.0

		"prolonged_isolation":
			importance = 30.0

		"found_shelter":
			importance = 20.0

		"danger_passed":
			importance = 25.0

		_:
			importance = 0.0

	if data.get("is_immediate_threat", false):
		importance += 15.0

	return clampf(importance, 0.0, 100.0)


# =============================================================================
# ОБРАБОТКА СОБЫТИЙ
# =============================================================================

func process_event(
	actor_id: String,
	event_type: String,
	event_data: Dictionary = {}
) -> void:
	if actor_id.is_empty():
		return

	if event_type in [
		"dialog_fail",
		"dialog_success",
		"relation_change",
		"dialogue",
		"conversation"
	]:
		return

	var mind := get_mind(actor_id)

	if mind == null:
		return

	var importance := _calculate_importance(
		event_type,
		event_data
	)

	if importance < 15.0:
		return

	var categories := _get_event_categories(
		event_type,
		event_data
	)

	# Опыт накапливается независимо от того,
	# насколько сильный стресс вызвало событие.
	_register_event_experience(
		mind,
		categories,
		event_data
	)

	var sensitivity_multiplier := _calculate_sensitivity_multiplier(
		mind,
		categories
	)

	_apply_mental_effects(
		mind,
		event_type,
		event_data,
		importance,
		sensitivity_multiplier
	)

	mind_changed.emit(actor_id)


func _calculate_sensitivity_multiplier(
	mind: MindState,
	categories: Array[String]
) -> float:
	if categories.is_empty():
		return 1.0

	var total := 0.0

	for category in categories:
		total += mind.get_sensitivity(category) / 100.0

	return total / float(categories.size())


# =============================================================================
# ПСИХОЛОГИЧЕСКАЯ НАГРУЗКА
# =============================================================================

func _apply_mental_effects(
	mind: MindState,
	event_type: String,
	data: Dictionary,
	importance: float,
	sensitivity_multiplier: float
) -> void:
	var stress := float(
		mind.state.get("stress_psychological", 0.0)
	)

	var exhaustion: Dictionary = mind.state.get("exhaustion", {})
	var nervous := float(exhaustion.get("nervous", 0.0))

	var intensity := importance / 100.0
	var stress_gain := intensity * 18.0 * sensitivity_multiplier
	var nervous_gain := intensity * 60.0 * sensitivity_multiplier

	match event_type:
		"found_shelter":
			stress_gain = -minf(stress, 3.0)

		"danger_passed":
			stress_gain = -minf(stress, 5.0)

		"prolonged_isolation":
			stress_gain *= 0.5
			nervous_gain *= 0.5

		_:
			pass

	if data.get("is_immediate_threat", false):
		stress_gain *= 1.25
		nervous_gain *= 1.25

	stress = clampf(
		stress + stress_gain,
		0.0,
		100.0
	)

	nervous = clampf(
		nervous + nervous_gain,
		0.0,
		10000.0
	)

	mind.state["stress_psychological"] = stress

	exhaustion["nervous"] = nervous
	mind.state["exhaustion"] = exhaustion

	# Травма не уменьшается от привыкания.
	# Сильные события могут продолжать её накапливать.
	var severity := float(data.get("severity", 1.0))
	var trauma := float(mind.state.get("trauma", 0.0))

	if importance >= 75.0 and severity >= 1.0:
		var trauma_gain := (
			intensity * 3.0 * clampf(severity, 1.0, 3.0)
		)

		trauma += trauma_gain

	mind.state["trauma"] = clampf(
		trauma,
		0.0,
		100.0
	)


# =============================================================================
# ВРЕМЕННЫЕ ЭФФЕКТЫ
# =============================================================================

func _on_hour_passed(_hour: int, _day: int) -> void:
	if _player_manager == null:
		return

	if not _player_manager.has_method("get_all_players"):
		return

	var players = _player_manager.get_all_players()

	if players is Dictionary:
		for peer_id in players:
			_process_hourly_mind(
				"player_" + str(peer_id),
				players[peer_id]
			)

	elif players is Array:
		for player_state in players:
			if player_state is PlayerState:
				_process_hourly_mind(
					"player_" + str(player_state.peer_id),
					player_state
				)


func _process_hourly_mind(
	actor_id: String,
	player_state: PlayerState
) -> void:
	if player_state == null or player_state.mind == null:
		return

	var mind: MindState = player_state.mind

	# Время временных эффектов измеряется игровыми минутами.
	var effects: Array = mind.state.get("active_effects", [])

	for effect in effects:
		if effect is Dictionary:
			effect["duration"] = maxf(
				0.0,
				float(effect.get("duration", 0.0)) - 60.0
			)

	mind.state["active_effects"] = effects
	mind.remove_expired_effects()

	# Естественное снижение психологического стресса.
	var stress := float(
		mind.state.get("stress_psychological", 0.0)
	)

	mind.state["stress_psychological"] = maxf(
		0.0,
		stress - 1.0
	)

	mind_changed.emit(actor_id)


# =============================================================================
# ВОССТАНОВЛЕНИЕ ОТДЫХОМ
# =============================================================================

func apply_rest(
	actor_id: String,
	duration_minutes: float,
	sleep_quality: float = 1.0
) -> void:
	var mind := get_mind(actor_id)

	if mind == null:
		return

	var quality := clampf(sleep_quality, 0.0, 1.0)
	var duration := maxf(duration_minutes, 0.0)
	var recovery := duration / 60.0 * quality

	var exhaustion: Dictionary = mind.state.get("exhaustion", {})

	var nervous := float(exhaustion.get("nervous", 0.0))
	var physical := float(exhaustion.get("physical", 0.0))

	# Шкала истощения 0–10000.
	nervous = maxf(0.0, nervous - recovery * 120.0)
	physical = maxf(0.0, physical - recovery * 180.0)

	exhaustion["nervous"] = nervous
	exhaustion["physical"] = physical

	mind.state["exhaustion"] = exhaustion

	var stress := float(
		mind.state.get("stress_psychological", 0.0)
	)

	mind.state["stress_psychological"] = maxf(
		0.0,
		stress - recovery * 2.0
	)

	mind_changed.emit(actor_id)


# =============================================================================
# КОГНИТИВНОЕ СОСТОЯНИЕ
# =============================================================================

func get_attention_modifier(actor_id: String) -> int:
	var mind := get_mind(actor_id)

	if mind == null:
		return 0

	return int(mind.get_cognitive_modifiers().get("attention", 0))


func get_self_control_modifier(actor_id: String) -> int:
	var mind := get_mind(actor_id)

	if mind == null:
		return 0

	return int(mind.get_cognitive_modifiers().get("self_control", 0))


func get_cognitive_state(actor_id: String) -> Dictionary:
	var mind := get_mind(actor_id)

	if mind == null:
		return {}

	var modifiers := mind.get_cognitive_modifiers()

	return {
		"attention_modifier": modifiers.get("attention", 0),
		"self_control_modifier": modifiers.get("self_control", 0),
		"accuracy_modifier": modifiers.get("accuracy", 0),
		"stress": mind.state.get("stress_psychological", 0.0),
		"nervous_exhaustion": mind.state.get("exhaustion", {}).get("nervous", 0.0)
	}


# =============================================================================
# ПУБЛИЧНЫЙ ДОСТУП К ДАННЫМ
# =============================================================================

func get_active_effects(actor_id: String) -> Array:
	var mind := get_mind(actor_id)

	if mind == null:
		return []

	return mind.get_active_effects()


func get_disorders(actor_id: String) -> Array:
	var mind := get_mind(actor_id)

	if mind == null:
		return []

	return mind.state.get("disorders", []).duplicate()


func get_sensitivities(actor_id: String) -> Dictionary:
	var mind := get_mind(actor_id)

	if mind == null:
		return {}

	return mind.get_all_sensitivities()


func get_exhaustion(actor_id: String) -> Dictionary:
	var mind := get_mind(actor_id)

	if mind == null:
		return {}

	return mind.state.get("exhaustion", {}).duplicate()


func get_stress(actor_id: String) -> Dictionary:
	var mind := get_mind(actor_id)

	if mind == null:
		return {}

	return {
		"psychological": mind.state.get("stress_psychological", 0.0),
		"physiological": mind.state.get("stress_physiological", 0.0)
	}


func get_trauma(actor_id: String) -> float:
	var mind := get_mind(actor_id)

	if mind == null:
		return 0.0

	return float(mind.state.get("trauma", 0.0))


# =============================================================================
# РАССТРОЙСТВА
# =============================================================================

# Расстройства не диагностируются автоматически.
# Их добавляет игровое событие или медицинская система.

func add_disorder(actor_id: String, disorder_id: String) -> void:
	if disorder_id.is_empty():
		return

	var mind := get_mind(actor_id)

	if mind == null:
		return

	var disorders: Array = mind.state.get("disorders", [])

	if disorder_id in disorders:
		return

	disorders.append(disorder_id)
	mind.state["disorders"] = disorders

	disorder_added.emit(actor_id, disorder_id)
	mind_changed.emit(actor_id)


func remove_disorder(actor_id: String, disorder_id: String) -> void:
	var mind := get_mind(actor_id)

	if mind == null:
		return

	var disorders: Array = mind.state.get("disorders", [])

	if disorder_id not in disorders:
		return

	disorders.erase(disorder_id)
	mind.state["disorders"] = disorders

	disorder_removed.emit(actor_id, disorder_id)
	mind_changed.emit(actor_id)


# =============================================================================
# ВОЗДЕЙСТВИЕ ВЕЩЕСТВ
# =============================================================================

func apply_substance(
	actor_id: String,
	substance_type: String,
	dosage: float = 1.0
) -> void:
	var mind := get_mind(actor_id)

	if mind == null:
		return

	var amount := clampf(dosage, 0.0, 5.0)

	if amount <= 0.0:
		return

	match substance_type:
		"stimulant":
			var exhaustion: Dictionary = mind.state.get("exhaustion", {})
			var nervous := float(exhaustion.get("nervous", 0.0))

			exhaustion["nervous"] = clampf(
				nervous + 100.0 * amount,
				0.0,
				10000.0
			)

			mind.state["exhaustion"] = exhaustion

			mind.add_effect(
				"stimulant_effect",
				clampf(0.3 * amount, 0.0, 1.0),
				30.0,
				"substance"
			)

		"sedative":
			var stress := float(
				mind.state.get("stress_psychological", 0.0)
			)

			mind.state["stress_psychological"] = maxf(
				0.0,
				stress - 8.0 * amount
			)

			mind.add_effect(
				"sedative_effect",
				clampf(0.3 * amount, 0.0, 1.0),
				45.0,
				"substance"
			)

		"alcohol":
			mind.add_effect(
				"alcohol_effect",
				clampf(0.3 * amount, 0.0, 1.0),
				60.0,
				"substance"
			)

		"painkiller":
			mind.add_effect(
				"painkiller_effect",
				clampf(0.2 * amount, 0.0, 1.0),
				30.0,
				"substance"
			)

		_:
			return

	mind_changed.emit(actor_id)
