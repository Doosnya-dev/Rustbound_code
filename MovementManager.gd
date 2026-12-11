extends Node

const JUMP_VELOCITY: float = 4.5
const BASE_SPEED: float = 8.0
const SPRINT_SPEED: float = 8.0

const ACCELERATION: float = 16.0
const DECELERATION: float = 12.0
const AIR_CONTROL: float = 0.2
const REAL_SECONDS_PER_GAME_HOUR: float = 800.0

# =============================================================================
# ACTIVITY ENERGY
# =============================================================================

# Базовая стоимость перемещения при движении со скоростью BASE_SPEED.
# Расход масштабируется по фактической скорости и приложенному усилию.
const MOVEMENT_ENERGY_KCAL_PER_HOUR: float = 90.0

# Дополнительный расход при удержании неудобного положения приседа.
const CROUCH_STATIC_ENERGY_KCAL_PER_HOUR: float = 18.0

# Стоимость полного перехода между крайними положениями приседа.
const STANCE_TRANSITION_ENERGY_KCAL: float = 0.05

# =============================================================================
# LEG STAMINA
# =============================================================================

const SPRINT_STAMINA_DRAIN: float = 1100.0
const CROUCH_STATIC_STAMINA_DRAIN: float = 250.0
const STANCE_TRANSITION_STAMINA_COST: float = 250.0

var metabolism_manager: Node = null

var cruise_levels: int = 10
var current_cruise_level: int = 9

var _delayed_target_mult: float = 0.8
var smooth_speed_mult: float = 0.8
var _speed_scroll_delay: float = 0.0

var stance_levels: int = 10
var current_stance_level: int = 9
var _delayed_stance_ratio: float = 1.0
var current_camera_height: float = 1.7
var _stance_scroll_delay: float = 0.0

var move_input: Vector2 = Vector2.ZERO
var is_sprinting: bool = false
var jump_requested: bool = false

var _stamina_exhausted: bool = false
var _locked_air_speed: float = BASE_SPEED
var _was_on_floor: bool = true

# =============================================================================
# MUSCLE FATIGUE
# =============================================================================

# Скорость накопления усталости при продолжительной нагрузке.
const MUSCLE_FATIGUE_BUILDUP_PER_HOUR: float = 0.08

# Базовая скорость восстановления усталости.
# Восстановление дополнительно замедляется в пять раз.
const MUSCLE_FATIGUE_RECOVERY_PER_HOUR: float = (
	MUSCLE_FATIGUE_BUILDUP_PER_HOUR / 5.0
)

# Порог нагрузки, ниже которого усталость не накапливается.
const MUSCLE_FATIGUE_MIN_EFFORT: float = 0.15
# Предыдущие значения нужны для расчёта переходной нагрузки
# и изменения скорости движения.
var _previous_stance_ratio: float = 1.0
var _previous_horizontal_speed: float = 0.0

@export var body: CharacterBody3D
@export var collider: CollisionShape3D
@export var camera_rig: Node3D
@export var animator: Node3D

var player_state: PlayerState = null


func _ready() -> void:
	if not body:
		body = get_parent() as CharacterBody3D

	if not collider and body:
		collider = body.get_node_or_null("CollisionShape3D") as CollisionShape3D

	_ensure_player_state()
	metabolism_manager = get_node_or_null("/root/MetabolismManager")


func _ensure_player_state() -> void:
	if player_state != null:
		return

	if body != null and "player_state" in body and body.player_state != null:
		player_state = body.player_state
		return

	var pm = get_node_or_null("/root/PlayerManager")

	if pm and pm.has_method("get_my_state"):
		player_state = pm.get_my_state()

		if body != null and "player_state" in body and player_state != null:
			body.player_state = player_state


func set_move_input(dir: Vector2) -> void:
	move_input = dir


func set_sprinting(active: bool) -> void:
	is_sprinting = active


func request_jump() -> void:
	jump_requested = true


func adjust_cruise_level(delta_steps: int) -> void:
	current_cruise_level = clampi(
		current_cruise_level + delta_steps,
		0,
		cruise_levels - 1
	)
	_speed_scroll_delay = 0.07


func adjust_stance_level(delta_steps: int) -> void:
	current_stance_level = clampi(
		current_stance_level + delta_steps,
		0,
		stance_levels - 1
	)
	_stance_scroll_delay = 0.07


# =============================================================================
# STANCE LOAD
# =============================================================================

# 0.0 — крайнее низкое положение.
# 1.0 — положение стоя.
#
# Крайние положения относительно удобны.
# Максимальная нагрузка приходится на середину диапазона.
func _get_stance_load_ratio(stance_ratio: float) -> float:
	var normalized_ratio: float = clampf(stance_ratio, 0.0, 1.0)

	return pow(
		maxf(0.0, sin(normalized_ratio * PI)),
		1.5
	)


# =============================================================================
# FRAME UPDATE
# =============================================================================

func _process(delta: float) -> void:
	if not body:
		return

	_ensure_player_state()

	var phys: Dictionary = _get_physics_data()
	var inertia_mult: float = maxf(0.1, float(phys["inertia_mult"]))

	if _stance_scroll_delay > 0.0:
		_stance_scroll_delay -= delta
	else:
		_delayed_stance_ratio = (
			float(current_stance_level) / float(stance_levels - 1)
		)

	var target_height: float = lerp(
		0.5,
		1.7,
		_delayed_stance_ratio
	)

	current_camera_height = lerp(
		current_camera_height,
		target_height,
		delta * (7.0 / inertia_mult)
	)

	var actual_stance_ratio: float = clampf(
		(current_camera_height - 0.5) / 1.2,
		0.0,
		1.0
	)

	if collider and collider.shape is CapsuleShape3D:
		collider.shape.height = current_camera_height
		collider.position.y = current_camera_height / 2.0

	var cruise_mult: float = lerp(
		0.15,
		0.80,
		float(current_cruise_level) / float(cruise_levels - 1)
	)

	var want_sprint: bool = (
		is_sprinting
		and move_input.y < -0.1
		and actual_stance_ratio > 0.65
	)

	var is_actively_sprinting: bool = (
		want_sprint
		and (
			player_state.can_sprint()
			if player_state != null
			else true
		)
		and (
			player_state.stamina_legs > 0.0
			if player_state != null
			else true
		)
	)

	if player_state != null:
		player_state.is_sprinting = is_actively_sprinting
		player_state.walk_speed_multiplier = cruise_mult

	if is_actively_sprinting:
		_delayed_target_mult = 1.0
	elif _speed_scroll_delay > 0.0:
		_speed_scroll_delay -= delta
	else:
		_delayed_target_mult = player_state.get_target_speed_ratio()

	smooth_speed_mult = lerp(
		smooth_speed_mult,
		_delayed_target_mult,
		delta * (8.0 / inertia_mult)
	)

	var horiz_speed: float = Vector2(
		body.velocity.x,
		body.velocity.z
	).length()

	var speed_ratio: float = clampf(
		horiz_speed / SPRINT_SPEED,
		0.0,
		1.0
	)

	if camera_rig:
		camera_rig.update_camera_state(
			body.velocity,
			body.is_on_floor(),
			actual_stance_ratio,
			current_camera_height,
			delta
		)

	if animator:
		animator.update_locomotion(
			body.velocity,
			move_input,
			body.is_on_floor(),
			speed_ratio
		)

# =============================================================================
# PHYSICS UPDATE
# =============================================================================

func _physics_process(delta: float) -> void:
	if not body:
		return

	_ensure_player_state()

	var on_floor: bool = body.is_on_floor()

	var phys: Dictionary = _get_physics_data()

	var inertia_mult: float = maxf(0.1, float(phys["inertia_mult"]))
	var jump_mult: float = float(phys["jump_mult"])
	var overload_speed_mult: float = float(phys["overload_speed_mult"])

	var pm_node = get_node_or_null("/root/PhysicsManager")
	var gravity: float = pm_node.DEFAULT_GRAVITY if pm_node else 9.8

	if not on_floor:
		body.velocity.y -= gravity * delta

	var actual_stance_ratio: float = clampf(
		(current_camera_height - 0.5) / 1.2,
		0.0,
		1.0
	)

	var stance_load_ratio: float = _get_stance_load_ratio(
		actual_stance_ratio
	)

	var stance_transition: float = absf(
		actual_stance_ratio - _previous_stance_ratio
	)

	var want_sprint: bool = (
		is_sprinting
		and move_input.y < -0.1
		and actual_stance_ratio > 0.65
	)

	var can_sprint: bool = (
		player_state.can_sprint()
		if player_state != null
		else true
	)

	var active_sprint: bool = (
		want_sprint
		and can_sprint
		and (
			player_state.stamina_legs > 0.0
			if player_state != null
			else true
		)
	)
	var final_input: Vector2 = move_input

	if active_sprint:
		final_input.x = clampf(final_input.x, -0.55, 0.55)

	var direction: Vector3 = (
		body.transform.basis
		* Vector3(final_input.x, 0, final_input.y)
	).normalized()

	var physio_speed_mult: float = (
		player_state.speed_modifier
		if player_state != null
		else 1.0
	)

	var stance_speed_mult: float = lerp(
		0.4,
		1.0,
		pow(actual_stance_ratio, 0.65)
	)

	var dir_penalty: float = 1.0

	if final_input.y > 0.1 and abs(final_input.x) > 0.1:
		dir_penalty = 0.50
	elif final_input.y > 0.1:
		dir_penalty = 0.45
	elif abs(final_input.x) > 0.1 and abs(final_input.y) <= 0.1:
		dir_penalty = 0.55

	var target_max_speed: float = (
		BASE_SPEED
		* smooth_speed_mult
		* stance_speed_mult
		* dir_penalty
		* overload_speed_mult
	)

	# Jump
	if on_floor:
		var has_jump_stamina: bool = (
			player_state.stamina_legs >= 800.0
			if player_state != null
			else true
		)

		if jump_requested and has_jump_stamina:
			body.velocity.y = JUMP_VELOCITY * jump_mult

			_locked_air_speed = maxf(
				Vector2(body.velocity.x, body.velocity.z).length(),
				2.5
			)

			on_floor = false

			if player_state != null:
				player_state.stamina_legs = maxf(
					0.0,
					player_state.stamina_legs - (800.0 * inertia_mult)
				)
		else:
			_locked_air_speed = target_max_speed
	else:
		if _was_on_floor:
			_locked_air_speed = maxf(
				Vector2(body.velocity.x, body.velocity.z).length(),
				2.5
			)

		target_max_speed = _locked_air_speed

	jump_requested = false
	_was_on_floor = on_floor

	# Acceleration and deceleration
	var control_mult: float = 1.0 if on_floor else AIR_CONTROL

	var horiz_vel := Vector3(
		body.velocity.x,
		0.0,
		body.velocity.z
	)

	var is_reversing: bool = (
		direction.length() > 0.01
		and horiz_vel.length() > 1.0
		and direction.dot(horiz_vel.normalized()) < -0.2
	)

	var base_accel: float = ACCELERATION / pow(inertia_mult, 1.2)
	var base_decel: float = DECELERATION / pow(inertia_mult, 1.3)

	if is_reversing:
		base_accel *= 0.35

	if direction.length() > 0.01:
		var target_vel: Vector3 = direction * target_max_speed

		body.velocity.x = move_toward(
			body.velocity.x,
			target_vel.x,
			base_accel * control_mult * delta
		)

		body.velocity.z = move_toward(
			body.velocity.z,
			target_vel.z,
			base_accel * control_mult * delta
		)
	else:
		body.velocity.x = move_toward(
			body.velocity.x,
			0.0,
			base_decel * control_mult * delta
		)

		body.velocity.z = move_toward(
			body.velocity.z,
			0.0,
			base_decel * control_mult * delta
		)

	body.move_and_slide()

	var actual_horizontal_speed: float = Vector2(
		body.velocity.x,
		body.velocity.z
	).length()

	var speed_change: float = (
		actual_horizontal_speed - _previous_horizontal_speed
	)

	var acceleration_ratio: float = 0.0
	var deceleration_ratio: float = 0.0

	if delta > 0.0:
		if speed_change > 0.0:
			acceleration_ratio = clampf(
				speed_change / (ACCELERATION * delta),
				0.0,
				1.0
			)
		elif speed_change < 0.0:
			deceleration_ratio = clampf(
				absf(speed_change) / (DECELERATION * delta),
				0.0,
				1.0
			)

	_update_leg_stamina(
		delta,
		active_sprint,
		body.is_on_floor(),
		inertia_mult,
		stance_load_ratio,
		stance_transition
	)

	_update_movement_energy(
		delta,
		actual_horizontal_speed,
		acceleration_ratio,
		deceleration_ratio,
		stance_load_ratio,
		stance_transition,
		body.is_on_floor()
	)

	_update_physical_activity_load(
		actual_horizontal_speed,
		acceleration_ratio,
		deceleration_ratio,
		active_sprint,
		body.is_on_floor()
	)

	_update_muscle_fatigue(
		delta,
		actual_horizontal_speed,
		acceleration_ratio,
		deceleration_ratio,
		stance_load_ratio,
		active_sprint,
		body.is_on_floor()
	)
	_previous_horizontal_speed = actual_horizontal_speed
	_previous_stance_ratio = actual_stance_ratio


# =============================================================================
# LEG STAMINA
# =============================================================================



func _update_leg_stamina(
	delta: float,
	is_actively_sprinting: bool,
	on_floor: bool,
	inertia_mult: float,
	stance_load_ratio: float,
	stance_transition: float
) -> void:
	if player_state == null or delta <= 0.0:
		return

	var max_stamina: float = player_state.max_stamina_legs

	if max_stamina <= 0.0:
		return

	# -------------------------------------------------------------------------
	# Lung condition
	# -------------------------------------------------------------------------

	var lung_penalty: float = 1.0

	if player_state.organs and player_state.organs.slots.size() > 0:
		var l_lung: float = (
			player_state.organs.get_organ_hp_ratio("lungs_left")
			if player_state.organs.slots.has("lungs_left")
			else 1.0
		)

		var r_lung: float = (
			player_state.organs.get_organ_hp_ratio("lungs_right")
			if player_state.organs.slots.has("lungs_right")
			else 1.0
		)

		if l_lung < 0.8 or r_lung < 0.8:
			lung_penalty = maxf(0.2, minf(l_lung, r_lung))

	# -------------------------------------------------------------------------
	# Stamina expenditure
	# -------------------------------------------------------------------------

	var stamina_drain: float = 0.0

	if is_actively_sprinting:
		stamina_drain += SPRINT_STAMINA_DRAIN * inertia_mult

	if on_floor:
		stamina_drain += (
			CROUCH_STATIC_STAMINA_DRAIN
			* stance_load_ratio
		)

		stamina_drain += (
			STANCE_TRANSITION_STAMINA_COST
			* stance_transition
			/ maxf(delta, 0.001)
		)

	# -------------------------------------------------------------------------
	# Stamina recovery
	# -------------------------------------------------------------------------

	var stamina_recovery: float = 0.0

	if on_floor and not is_actively_sprinting:
		if move_input.length() >= 0.1:
			stamina_recovery = (
				900.0 / maxf(1.0, inertia_mult)
			)
		else:
			stamina_recovery = 1800.0

		stamina_recovery *= maxf(
			0.1,
			player_state.recovery_rate
		)

		stamina_recovery *= lung_penalty

	# -------------------------------------------------------------------------
	# Apply net stamina change
	# -------------------------------------------------------------------------

	var net_stamina_change: float = (
		stamina_recovery
		- stamina_drain / lung_penalty
	)

	player_state.stamina_legs = clampf(
		player_state.stamina_legs + net_stamina_change * delta,
		0.0,
		max_stamina
	)

	# -------------------------------------------------------------------------
	# Physiological exhaustion status
	# -------------------------------------------------------------------------

	var exhaustion_threshold: float = (
		max_stamina * 0.10
	)

	var exhaustion_recovery_threshold: float = (
		max_stamina * 0.12
	)

	if player_state.stamina_legs <= exhaustion_threshold:
		_stamina_exhausted = true
	elif player_state.stamina_legs >= exhaustion_recovery_threshold:
		_stamina_exhausted = false

# =============================================================================
# MOVEMENT ENERGY
# =============================================================================

func _update_movement_energy(
	delta: float,
	horizontal_speed: float,
	acceleration_ratio: float,
	deceleration_ratio: float,
	stance_load_ratio: float,
	stance_transition: float,
	on_floor: bool
) -> void:
	if player_state == null:
		return

	if metabolism_manager == null:
		metabolism_manager = get_node_or_null(
			"/root/MetabolismManager"
		)

	if metabolism_manager == null:
		return

	if not metabolism_manager.has_method("apply_activity_energy"):
		return

	if not on_floor:
		return

	# -------------------------------------------------------------------------
	# 1. Dynamic movement energy
	# -------------------------------------------------------------------------

	var speed_ratio: float = clampf(
		horizontal_speed / BASE_SPEED,
		0.0,
		1.0
	)

	var movement_effort: float = 0.0

	if horizontal_speed >= 0.1:
		if move_input.length() >= 0.1:
			movement_effort = clampf(
				move_input.length(),
				0.0,
				1.0
			)
		else:
			# При движении по инерции усилие постепенно затухает.
			# Чем интенсивнее фактическое торможение, тем меньше
			# остаточное мышечное усилие.
			movement_effort = clampf(
				speed_ratio * (1.0 - deceleration_ratio) * 0.25,
				0.0,
				0.25
			)

	var dynamic_energy_rate: float = (
		MOVEMENT_ENERGY_KCAL_PER_HOUR
		* speed_ratio
		* movement_effort
	)

	# Дополнительная стоимость ускорения.
	dynamic_energy_rate += (
		MOVEMENT_ENERGY_KCAL_PER_HOUR
		* 0.15
		* acceleration_ratio
	)

	# Дополнительная стоимость активного торможения.
	dynamic_energy_rate += (
		MOVEMENT_ENERGY_KCAL_PER_HOUR
		* 0.15
		* deceleration_ratio
	)

	# -------------------------------------------------------------------------
	# 2. Static crouch energy
	# -------------------------------------------------------------------------

	var static_energy_rate: float = (
		CROUCH_STATIC_ENERGY_KCAL_PER_HOUR
		* stance_load_ratio
	)

	# -------------------------------------------------------------------------
	# 3. Stance transition energy
	# -------------------------------------------------------------------------

	var transition_energy: float = (
		STANCE_TRANSITION_ENERGY_KCAL
		* stance_transition
	)

	# -------------------------------------------------------------------------
	# Total activity energy
	# -------------------------------------------------------------------------

	var game_hours: float = delta / REAL_SECONDS_PER_GAME_HOUR

	var dynamic_energy: float = (
		dynamic_energy_rate * game_hours
	)

	var static_energy: float = (
		static_energy_rate * game_hours
	)

	var total_energy_cost: float = (
		dynamic_energy
		+ static_energy
		+ transition_energy
	)

	if total_energy_cost > 0.0:
		metabolism_manager.apply_activity_energy(
			player_state,
			total_energy_cost
		)

# =============================================================================
# MUSCLE FATIGUE
# =============================================================================

func _update_muscle_fatigue(
	delta: float,
	horizontal_speed: float,
	acceleration_ratio: float,
	deceleration_ratio: float,
	stance_load_ratio: float,
	is_actively_sprinting: bool,
	on_floor: bool
) -> void:
	if player_state == null or delta <= 0.0:
		return

	var game_hours: float = (
		delta / REAL_SECONDS_PER_GAME_HOUR
	)

	var speed_ratio: float = clampf(
		horizontal_speed / SPRINT_SPEED,
		0.0,
		1.0
	)

	# Инерционное движение без активного управления
	# само по себе почти не создаёт мышечной усталости.
	var movement_effort: float = 0.0

	if move_input.length() >= 0.1 and on_floor:
		movement_effort = (
			speed_ratio
			* clampf(move_input.length(), 0.0, 1.0)
		)

	# Ускорение и торможение добавляют нагрузку,
	# если персонаж действительно управляет движением.
	var dynamic_effort: float = movement_effort

	if move_input.length() >= 0.1:
		dynamic_effort += (
			acceleration_ratio * 0.15
		)

		dynamic_effort += (
			deceleration_ratio * 0.10
		)

	dynamic_effort = clampf(
		dynamic_effort,
		0.0,
		1.0
	)

	var total_effort: float = clampf(
		dynamic_effort + stance_load_ratio,
		0.0,
		1.0
	)

	if is_actively_sprinting:
		total_effort = maxf(
			total_effort,
			speed_ratio
		)

	# Накопление усталости при реальной нагрузке.
	if on_floor and total_effort >= MUSCLE_FATIGUE_MIN_EFFORT:
		var fatigue_gain: float = (
			MUSCLE_FATIGUE_BUILDUP_PER_HOUR
			* total_effort
			* game_hours
		)

		player_state.muscle_fatigue = clampf(
			player_state.muscle_fatigue + fatigue_gain,
			0.0,
			1.0
		)
		player_state._update_muscle_pain()

	# Восстановление при отсутствии существенной нагрузки.
	elif on_floor:
		var fatigue_recovery: float = (
			MUSCLE_FATIGUE_RECOVERY_PER_HOUR
			* game_hours
		)

		player_state.muscle_fatigue = maxf(
			0.0,
			player_state.muscle_fatigue - fatigue_recovery
		)
		player_state._update_muscle_pain()

# =============================================================================
# PHYSICS DATA
# =============================================================================

func _get_physics_data() -> Dictionary:
	var pm = get_node_or_null("/root/PhysicsManager")

	if pm:
		return pm.calculate_body_physics(player_state)

	return {
		"total_mass_kg": 75.0,
		"inertia_mult": 1.0,
		"jump_mult": 1.0,
		"overload_speed_mult": 1.0
	}
# =============================================================================
# PHYSICAL ACTIVITY LOAD
# =============================================================================

func _update_physical_activity_load(
	horizontal_speed: float,
	acceleration_ratio: float,
	deceleration_ratio: float,
	active_sprint: bool,
	on_floor: bool
) -> void:
	if player_state == null:
		return

	if not on_floor:
		player_state.physical_activity_load = 0.0
		return

	var speed_ratio: float = clampf(
		horizontal_speed / BASE_SPEED,
		0.0,
		1.0
	)

	var input_effort: float = clampf(
		move_input.length(),
		0.0,
		1.0
	)

	var movement_load: float = 0.0

	if horizontal_speed >= 0.1 and input_effort >= 0.1:
		movement_load = speed_ratio * input_effort

	# Ускорение и активное торможение требуют дополнительного усилия.
	movement_load += acceleration_ratio * 0.15
	movement_load += deceleration_ratio * 0.10

	# Спринт повышает общую интенсивность нагрузки.
	if active_sprint:
		movement_load = maxf(
			movement_load,
			0.85 + speed_ratio * 0.15
		)

	player_state.physical_activity_load = clampf(
		movement_load,
		0.0,
		1.0
	)
