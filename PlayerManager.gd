
extends Node

signal player_joined(peer_id: int, state: PlayerState)
signal player_left(peer_id: int)


# peer_id -> PlayerState
var player_states: Dictionary = {}

var my_peer_id: int = 0


func _ready() -> void:
	# Подключение сетевых событий.
	if not multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.connect(_on_peer_connected)

	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)

	# Определяем локальный ID.
	var local_id: int = 1

	if multiplayer.has_multiplayer_peer():
		local_id = multiplayer.get_unique_id()

	set_local_player(local_id)


# =============================================================================
# СОЗДАНИЕ И УДАЛЕНИЕ ИГРОКОВ
# =============================================================================


func create_player(
	peer_id: int,
	initial_state: PlayerState = null
) -> PlayerState:
	if peer_id <= 0:
		push_error("[PlayerManager] Невозможно создать игрока с peer_id <= 0.")
		return null

	if player_states.has(peer_id):
		return player_states[peer_id] as PlayerState

	var state: PlayerState = initial_state

	if state == null:
		state = PlayerState.new()

	state.peer_id = peer_id

	# Инициализация органов нового персонажа.
	if state.organs == null or state.organs.slots.is_empty():
		state.init_organs()

	# Инициализация навыков.
	if SkillManager:
		SkillManager.initialize_state(state)
	else:
		push_error("[PlayerManager] SkillManager не найден!")

	player_states[peer_id] = state

	player_joined.emit(peer_id, state)

	return state



func remove_player(peer_id: int) -> void:
	if not player_states.has(peer_id):
		return

	player_states.erase(peer_id)

	player_left.emit(peer_id)


func remove_all_players() -> void:
	var peer_ids: Array = player_states.keys()

	for peer_id in peer_ids:
		remove_player(peer_id)


# =============================================================================
# ПОЛУЧЕНИЕ СОСТОЯНИЙ
# =============================================================================

func get_player(peer_id: int) -> PlayerState:
	if not player_states.has(peer_id):
		return null

	return player_states[peer_id] as PlayerState


func get_my_state() -> PlayerState:
	return get_player(my_peer_id)


func get_all_players() -> Array[PlayerState]:
	var result: Array[PlayerState] = []

	for value in player_states.values():
		var state := value as PlayerState

		if state != null:
			result.append(state)

	return result


func has_player(peer_id: int) -> bool:
	return player_states.has(peer_id)


# =============================================================================
# ЛОКАЛЬНЫЙ ИГРОК
# =============================================================================

func set_local_player(peer_id: int) -> void:
	if peer_id <= 0:
		push_error("[PlayerManager] Некорректный локальный peer_id.")
		return

	my_peer_id = peer_id

	if not player_states.has(peer_id):
		create_player(peer_id)


# =============================================================================
# СЕТЕВЫЕ СОБЫТИЯ
# =============================================================================

func _on_peer_connected(peer_id: int) -> void:
	if not multiplayer.is_server():
		return

	create_player(peer_id)

	print("[PlayerManager] Игрок подключился: ", peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	remove_player(peer_id)

	print("[PlayerManager] Игрок отключился: ", peer_id)
