
extends Node

var _time_manager: Node
var _player_manager: Node
var _metabolism_manager: Node
var _physiology_manager: Node

var _initialized: bool = false


func _ready() -> void:
	_time_manager = get_node_or_null("/root/TimeManager")
	_player_manager = get_node_or_null("/root/PlayerManager")
	_metabolism_manager = get_node_or_null("/root/MetabolismManager")
	_physiology_manager = get_node_or_null("/root/PhysiologyManager")

	if (
		_time_manager == null
		or _player_manager == null
		or _metabolism_manager == null
		or _physiology_manager == null
	):
		push_error("SimulationManager: missing required Autoload.")
		return

	if not _time_manager.game_time_tick.is_connected(_on_game_time_tick):
		_time_manager.game_time_tick.connect(_on_game_time_tick)

	_initialized = true


func _on_game_time_tick(delta_game_hours: float) -> void:
	if not _initialized or delta_game_hours <= 0.0:
		return

	var players = _player_manager.get_all_players()

	if players is Array:
		for state in players:
			_process_player(state, delta_game_hours)

	elif players is Dictionary:
		for peer_id in players:
			_process_player(players[peer_id], delta_game_hours)

	else:
		push_error("SimulationManager: unsupported players container.")



func _process_player(
	state: PlayerState,
	delta_game_hours: float
) -> void:

	if state == null or state.is_dead:
		return

	# 1. Метаболизм
	MetabolismManager.tick_actor(
		state,
		delta_game_hours
	)

	# 2. Физиология и наружные кровотечения
	var delta_game_minutes: float = delta_game_hours * 60.0

	PhysiologyManager.tick_actor(
		state,
		delta_game_minutes
	)
