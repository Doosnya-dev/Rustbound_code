
extends Node

signal physiology_updated(actor_id: String)

# =============================================================================
# НАСТРОЙКИ
# Скорости восстановления заданы на один игровой час.
# =============================================================================

const BLOOD_REGEN_PER_HOUR: float = 2.0
const HR_NORMALIZE_PER_HOUR: float = 900.0
const BP_NORMALIZE_SYS_PER_HOUR: float = 900.0
const BP_NORMALIZE_DIA_PER_HOUR: float = 600.0
const PAIN_DECAY_PER_HOUR: float = 2.0
const STRESS_PHYS_DECAY_PER_HOUR: float = 1.0
const STRESS_PSY_DECAY_PER_HOUR: float = 0.5

const NORMAL_SYSTOLIC: int = 120
const NORMAL_DIASTOLIC: int = 80

# Классы геморрагического шока.
# Значения — доля потерянного объёма крови.
const SHOCK_CLASS_I_LIMIT: float = 0.15
const SHOCK_CLASS_II_LIMIT: float = 0.30
const SHOCK_CLASS_III_LIMIT: float = 0.40
const BLOOD_COMPENSATION_RATIO: float = 0.7

# Скорость изменения показателей при ухудшении состояния.
const HR_RESPONSE_PER_HOUR: float = 1800.0
const BP_RESPONSE_SYS_PER_HOUR: float = 1200.0
const BP_RESPONSE_DIA_PER_HOUR: float = 600.0

const MIN_FATAL_BLOOD_VOLUME: float = 100.0

# =============================================================================
# СОСУДИСТАЯ СИСТЕМА
# =============================================================================

# Плотность крови, кг/м³.
const BLOOD_DENSITY: float = 1055.0

# Коэффициент истечения.
const DISCHARGE_COEFFICIENT: float = 0.62

# Перевод м³/с в мл/мин.
const M3S_TO_ML_MIN: float = 60000000.0

# Перевод мм рт. ст. в Паскали.
const MMHG_TO_PA: float = 133.322

const MIN_VESSEL_PRESSURE_PA: float = 0.0
const MAX_VESSEL_PRESSURE_PA: float = 300000.0

# =============================================================================
# АККУМУЛЯТОРЫ ДРОБНЫХ ИЗМЕНЕНИЙ
# =============================================================================

var _accumulators: Dictionary = {}

# actor_id -> Array[Dictionary]
#
# Повреждения хранятся внутри менеджера.
# Обновление происходит только во время физиологического тика.
var _vessel_injuries: Dictionary = {}

var _vessel_injury_counter: int = 0

# Изменение уровня сознания за игровой час.
const CONSCIOUSNESS_DECLINE_PER_HOUR: float = 45.0
const CONSCIOUSNESS_RECOVERY_PER_HOUR: float = 8.0

# =============================================================================
# ИДЕНТИФИКАЦИЯ АКТОРА
# =============================================================================

func _get_actor_id(state: PlayerState) -> String:
	if state.peer_id > 0:
		return str(state.peer_id)

	return str(state.get_instance_id())


func accumulate(
	actor_id: String,
	field: String,
	amount: float
) -> int:
	if not _accumulators.has(actor_id):
		_accumulators[actor_id] = {}

	var actor_acc: Dictionary = _accumulators[actor_id]
	var current: float = float(actor_acc.get(field, 0.0)) + amount

	var whole: int = int(floor(current))
	actor_acc[field] = current - whole

	return whole


func clear_actor_accumulators(actor_id: String) -> void:
	_accumulators.erase(actor_id)


func remove_actor(state: PlayerState) -> void:
	if state == null:
		return

	var actor_id := _get_actor_id(state)

	clear_actor_accumulators(actor_id)
	_vessel_injuries.erase(actor_id)


# =============================================================================
# РЕГИСТРАЦИЯ СОСУДИСТЫХ ПОВРЕЖДЕНИЙ
# =============================================================================

## Регистрирует результат VesselDamageCalculator.
##
## pressure_pa:
##     Давление источника повреждённого сосуда в Па.
##
## external_pressure_pa:
##     Внешнее давление на область ранения в Па.
##
## clot_factor:
##     0.0 — сгустка нет.
##     1.0 — отверстие полностью закрыто сгустком.
##
## tourniquet_occlusion:
##     0.0 — пережатия нет.
##     1.0 — источник полностью перекрыт.
##
## pressure_tracks_systolic:
##     Если true, давление источника масштабируется
##     относительно текущего систолического давления персонажа.
##
## ВАЖНО:
## Для венозных сосудов можно передать false,
## если давление источника должно задаваться отдельно.

func register_vessel_damage(
	state: PlayerState,
	vessel_result: Dictionary,
	pressure_pa: float,
	external_pressure_pa: float = 0.0,
	clot_factor: float = 0.0,
	tourniquet_occlusion: float = 0.0,
	pressure_tracks_systolic: bool = true
) -> Dictionary:

	if state == null or state.is_dead:
		return _error("Invalid or dead actor.")

	if not vessel_result.get("success", false):
		return _error("Vessel damage result is invalid.")

	if not _valid_number(pressure_pa):
		return _error("Invalid vessel pressure.")

	if not _valid_number(external_pressure_pa):
		return _error("Invalid external pressure.")

	if not _valid_number(clot_factor):
		return _error("Invalid clot factor.")

	if not _valid_number(tourniquet_occlusion):
		return _error("Invalid tourniquet occlusion.")

	if pressure_pa < MIN_VESSEL_PRESSURE_PA \
	or pressure_pa > MAX_VESSEL_PRESSURE_PA:
		return _error("Vessel pressure is outside allowed limits.")

	if external_pressure_pa < 0.0:
		return _error("External pressure cannot be negative.")

	var defects_variant: Variant = vessel_result.get("defects", [])

	if not defects_variant is Array:
		return _error("Vessel defects must be an Array.")

	if defects_variant.is_empty():
		return _error("Vessel has no open defects.")

	var defects: Array[Dictionary] = []

	for defect_variant in defects_variant:
		if not defect_variant is Dictionary:
			return _error("Invalid vessel defect.")

		var defect: Dictionary = defect_variant

		var area_m2: float = float(defect.get("area_m2", -1.0))

		if not _valid_number(area_m2) or area_m2 < 0.0:
			return _error("Invalid defect area.")

		if area_m2 > 0.0:
			defects.append({
				"area_m2": area_m2
			})

	if defects.is_empty():
		return _error("No effective vessel openings.")

	var actor_id := _get_actor_id(state)

	if not _vessel_injuries.has(actor_id):
		_vessel_injuries[actor_id] = []

	_vessel_injury_counter += 1

	var injury_id := str(_vessel_injury_counter)

	var injury: Dictionary = {
		"injury_id": injury_id,
		"vessel_id": str(vessel_result.get("vessel_id", "")),
		"vessel_type": str(vessel_result.get("vessel_type", "unknown")),

		"defects": defects,

		"pressure_pa": pressure_pa,
		"reference_systolic": maxf(
			1.0,
			float(state.blood_pressure_systolic)
		),

		"pressure_tracks_systolic": pressure_tracks_systolic,

		"external_pressure_pa": external_pressure_pa,

		"clot_factor": clampf(clot_factor, 0.0, 1.0),
		"tourniquet_occlusion": clampf(
			tourniquet_occlusion,
			0.0,
			1.0
		),

		"discharge_coefficient": DISCHARGE_COEFFICIENT
	}

	var actor_injuries: Array = _vessel_injuries[actor_id]
	actor_injuries.append(injury)

	return {
		"success": true,
		"injury_id": injury_id
	}


# =============================================================================
# ОБНОВЛЕНИЕ ЛЕЧЕНИЯ СОСУДИСТОГО ПОВРЕЖДЕНИЯ
# =============================================================================

## Позволяет менять состояние конкретного повреждения:
## наложение давящей повязки, формирование сгустка,
## применение жгута и т.д.

func update_vessel_treatment(
	state: PlayerState,
	injury_id: String,
	clot_factor: float,
	tourniquet_occlusion: float,
	external_pressure_pa: float
) -> bool:

	if state == null:
		return false

	if not _valid_number(clot_factor) \
	or not _valid_number(tourniquet_occlusion) \
	or not _valid_number(external_pressure_pa):
		return false

	if external_pressure_pa < 0.0:
		return false

	var actor_id := _get_actor_id(state)

	if not _vessel_injuries.has(actor_id):
		return false

	var actor_injuries: Array = _vessel_injuries[actor_id]

	for injury in actor_injuries:
		if str(injury.get("injury_id", "")) != injury_id:
			continue

		injury["clot_factor"] = clampf(clot_factor, 0.0, 1.0)

		injury["tourniquet_occlusion"] = clampf(
			tourniquet_occlusion,
			0.0,
			1.0
		)

		injury["external_pressure_pa"] = external_pressure_pa

		return true

	return false


func remove_vessel_injury(
	state: PlayerState,
	injury_id: String
) -> bool:

	if state == null:
		return false

	var actor_id := _get_actor_id(state)

	if not _vessel_injuries.has(actor_id):
		return false

	var actor_injuries: Array = _vessel_injuries[actor_id]

	for index in range(actor_injuries.size() - 1, -1, -1):
		if str(actor_injuries[index].get("injury_id", "")) == injury_id:
			actor_injuries.remove_at(index)
			return true

	return false


# =============================================================================
# РАСЧЁТ КРОВОПОТЕРИ ЧЕРЕЗ СОСУДИСТЫЕ ДЕФЕКТЫ
# =============================================================================

## Рассчитывает суммарную кровопотерю в мл/мин.
## Не изменяет объём крови непосредственно.

func _calculate_vessel_bleed_rate(
	state: PlayerState
) -> float:

	var actor_id := _get_actor_id(state)

	if not _vessel_injuries.has(actor_id):
		return 0.0

	var actor_injuries: Array = _vessel_injuries[actor_id]
	var total_bleed_rate: float = 0.0

	for injury in actor_injuries:
		var defects: Array = injury.get("defects", [])

		var pressure_source: float = float(
			injury.get("pressure_pa", 0.0)
		)

		# Давление источника может следовать за изменением
		# систолического давления персонажа.
		if injury.get("pressure_tracks_systolic", true):
			var reference_systolic: float = maxf(
				1.0,
				float(injury.get("reference_systolic", NORMAL_SYSTOLIC))
			)

			var current_systolic_pa: float = maxf(
				0.0,
				float(state.blood_pressure_systolic)
			) * MMHG_TO_PA

			var reference_systolic_pa: float = (
				reference_systolic * MMHG_TO_PA
			)

			pressure_source *= (
				current_systolic_pa / reference_systolic_pa
			)

		var tourniquet_occlusion: float = clampf(
			float(injury.get("tourniquet_occlusion", 0.0)),
			0.0,
			1.0
		)

		# Жгут влияет на давление источника,
		# а не на геометрическую площадь отверстия.
		pressure_source *= 1.0 - tourniquet_occlusion

		var external_pressure: float = maxf(
			0.0,
			float(injury.get("external_pressure_pa", 0.0))
		)

		var pressure_difference: float = maxf(
			0.0,
			pressure_source - external_pressure
		)

		if pressure_difference <= 0.0:
			continue

		var clot_factor: float = clampf(
			float(injury.get("clot_factor", 0.0)),
			0.0,
			1.0
		)

		var discharge_coefficient: float = clampf(
			float(injury.get("discharge_coefficient", DISCHARGE_COEFFICIENT)),
			0.0,
			1.0
		)

		var pressure_velocity: float = sqrt(
			2.0 * pressure_difference / BLOOD_DENSITY
		)

		for defect in defects:
			var original_area: float = float(
				defect.get("area_m2", 0.0)
			)

			var effective_area: float = (
				original_area * (1.0 - clot_factor)
			)

			if effective_area <= 0.0:
				continue

			# Q = Cd * A * sqrt(2 * deltaP / rho)
			var flow_m3_s: float = (
				discharge_coefficient
				* effective_area
				* pressure_velocity
			)

			var flow_ml_min: float = (
				flow_m3_s * M3S_TO_ML_MIN
			)

			total_bleed_rate += flow_ml_min

	return maxf(0.0, total_bleed_rate)


# =============================================================================
# ОСНОВНОЙ ИНТЕРФЕЙС
# =============================================================================

# Вызывается игровым временем.
# tick_minutes — количество прошедших игровых минут.




func tick_actor(state: PlayerState, tick_minutes: float) -> void:
	if state == null or state.is_dead:
		return

	if not _valid_number(tick_minutes) or tick_minutes <= 0.0:
		return

	var actor_id: String = _get_actor_id(state)
	var hours: float = tick_minutes / 60.0

	# 1. Наружные кровотечения.
	var external_bleed_rate: float = _process_wounds(
		state,
		tick_minutes
	)

	# 2. Внутренние кровотечения органов.
	var internal_bleed_rate: float = (
		_process_internal_bleeding(state)
	)

	# 3. Общая скорость кровопотери.
	var total_bleed_rate: float = (
		external_bleed_rate + internal_bleed_rate
	)

	# 4. Списание крови за прошедшее игровое время.
	var blood_loss_ml: float = (
		total_bleed_rate * tick_minutes
	)

	if blood_loss_ml > 0.0:
		state.blood_volume_current = maxf(
			0.0,
			state.blood_volume_current - blood_loss_ml
		)

	# 5. Восстановление объёма крови.
	_process_blood_recovery(
		state,
		hours,
		total_bleed_rate
	)

	# 6. Изменения физиологических показателей.
	_process_hemodynamics(state, hours)
	_process_pain(state, hours)
	_process_stress(state, hours)
	_process_respiration(state, hours)

	# 7. Стадия циркуляторного шока.
	_update_shock_stage(state)

	# 8. Пересчёт производных показателей.
	state.recalculate_derived_physiology()

	# 9. Последствия физиологических нарушений для сознания.
	_process_consciousness(state, hours)

	# 10. Проверка критических состояний.
	_check_critical_conditions(state, actor_id)

	if not state.is_dead:
		physiology_updated.emit(actor_id)

# =============================================================================
# РАНЫ
# =============================================================================

## Возвращает суммарную скорость кровотечения обычных ран в мл/мин.
##
## Для ран, кровотечение которых уже представлено сосудистыми
## повреждениями, wound.bleed_rate должен быть равен 0.
## Иначе одна и та же кровопотеря будет учтена дважды.


func _process_wounds(
	state: PlayerState,
	tick_minutes: float
) -> float:
	var total_bleed: float = 0.0
	var delta_seconds: float = tick_minutes * 60.0

	for wound in state.wounds:
		if wound == null:
			continue

		wound.update_wound(delta_seconds)

		if wound.is_bleeding():
			total_bleed += wound.bleed_rate

	return total_bleed


# =============================================================================
# ВНУТРЕННИЕ КРОВОТЕЧЕНИЯ
# =============================================================================

## Возвращает общую скорость внутренних кровотечений органов в мл/мин.
## Не создаёт WoundData и не изменяет объём крови самостоятельно.

func _process_internal_bleeding(state: PlayerState) -> float:
	if state.organs == null:
		return 0.0

	return state.organs.get_total_internal_bleed_rate()


# =============================================================================
# ВОССТАНОВЛЕНИЕ ОБЪЁМА КРОВИ
# =============================================================================

func _process_blood_recovery(
	state: PlayerState,
	hours: float,
	total_bleed_rate: float
) -> void:

	if total_bleed_rate > 0.0:
		return

	if state.blood_volume_current >= state.blood_volume_max:
		return

	var recovery_multiplier: float = state.recovery_rate

	if state.thirst < 300:
		recovery_multiplier *= 0.5

	if state.hunger < 500:
		recovery_multiplier *= 0.5

	var blood_gain: float = (
		BLOOD_REGEN_PER_HOUR
		* hours
		* recovery_multiplier
	)

	state.blood_volume_current = minf(
		state.blood_volume_max,
		state.blood_volume_current + blood_gain
	)


# =============================================================================
# ГЕМОДИНАМИКА
# =============================================================================


func _process_hemodynamics(
	state: PlayerState,
	hours: float
) -> void:
	var actor_id := _get_actor_id(state)

	var blood_ratio: float = (
		state.blood_volume_current
		/ maxf(0.01, state.blood_volume_max)
	)

	var loss_ratio: float = clampf(
		1.0 - blood_ratio,
		0.0,
		1.0
	)

	var activity: float = clampf(
		state.physical_activity_load,
		0.0,
		1.0
	)

	# Естественные плавные колебания.
	state.physiology_variation_phase = fmod(
		state.physiology_variation_phase
		+ hours * TAU / 0.15,
		TAU
	)

	var phase: float = state.physiology_variation_phase

	var hr_variation: float = sin(phase) * 2.0
	var sys_variation: float = sin(phase * 0.83 + 0.7) * 2.0
	var dia_variation: float = sin(phase * 0.71 + 1.4) * 1.5

	# =========================================================
	# ЦЕЛЕВОЙ ПУЛЬС
	# =========================================================

	var target_hr: int = int(round(
		state.heart_rate_rest
		+ activity * 70.0
		+ hr_variation
	))

	# Компенсаторное учащение пульса при кровопотере.
	var blood_hr_bonus: int = mini(
		int(loss_ratio * 150.0),
		100
	)

	target_hr += blood_hr_bonus

	# Низкая сатурация.
	if state.spo2 < 90.0:
		target_hr = maxi(
			target_hr,
			state.heart_rate_rest + 30
		)

	# Боль.
	if state.pain >= 30:
		var pain_bonus: int = mini(
			int((state.pain - 30) * 0.6),
			60
		)

		target_hr = maxi(
			target_hr,
			state.heart_rate_rest + pain_bonus
		)

	# Физиологический стресс.
	if state.stress_physiological >= 30:
		var stress_bonus: int = mini(
			int((state.stress_physiological - 30) * 0.5),
			50
		)

		target_hr = maxi(
			target_hr,
			state.heart_rate_rest + stress_bonus
		)

	target_hr = clampi(target_hr, 30, 220)

	# =========================================================
	# ЦЕЛЕВОЕ АРТЕРИАЛЬНОЕ ДАВЛЕНИЕ
	# =========================================================

	var pressure_factor: float = 1.0

	# При выраженной кровопотере давление снижается.
	if blood_ratio < BLOOD_COMPENSATION_RATIO:
		pressure_factor = clampf(
			1.0 - (loss_ratio - 0.30) * 1.8,
			0.35,
			1.0
		)

	# Физическая нагрузка преимущественно повышает
	# систолическое давление.
	var target_sys: int = int(round(
		(
			state.blood_pressure_systolic_rest
			+ activity * 15.0
		) * pressure_factor
		+ sys_variation
	))

	var target_dia: int = int(round(
		(
			state.blood_pressure_diastolic_rest
			+ activity * 5.0
		) * pressure_factor
		+ dia_variation
	))

	target_sys = clampi(target_sys, 40, 240)
	target_dia = clampi(target_dia, 20, 160)

	# =========================================================
	# ПУЛЬС
	# =========================================================

	var hr_rate: float = HR_NORMALIZE_PER_HOUR

	if target_hr > state.heart_rate:
		hr_rate = HR_RESPONSE_PER_HOUR

	var hr_steps := accumulate(
		actor_id,
		"heart_rate",
		hr_rate * hours
	)

	if hr_steps > 0:
		state.heart_rate = _move_toward_int(
			state.heart_rate,
			target_hr,
			hr_steps
		)

	# =========================================================
	# СИСТОЛИЧЕСКОЕ ДАВЛЕНИЕ
	# =========================================================

	var sys_rate: float = BP_NORMALIZE_SYS_PER_HOUR

	if target_sys != state.blood_pressure_systolic:
		sys_rate = BP_RESPONSE_SYS_PER_HOUR

	var sys_steps := accumulate(
		actor_id,
		"blood_pressure_systolic",
		sys_rate * hours
	)

	if sys_steps > 0:
		state.blood_pressure_systolic = _move_toward_int(
			state.blood_pressure_systolic,
			target_sys,
			sys_steps
		)

	# =========================================================
	# ДИАСТОЛИЧЕСКОЕ ДАВЛЕНИЕ
	# =========================================================

	var dia_rate: float = BP_NORMALIZE_DIA_PER_HOUR

	if target_dia != state.blood_pressure_diastolic:
		dia_rate = BP_RESPONSE_DIA_PER_HOUR

	var dia_steps := accumulate(
		actor_id,
		"blood_pressure_diastolic",
		dia_rate * hours
	)

	if dia_steps > 0:
		state.blood_pressure_diastolic = _move_toward_int(
			state.blood_pressure_diastolic,
			target_dia,
			dia_steps
		)

# =============================================================================
# БОЛЬ
# =============================================================================

func _process_pain(
	state: PlayerState,
	hours: float
) -> void:

	var actor_id := _get_actor_id(state)

	var steps := accumulate(
		actor_id,
		"pain",
		PAIN_DECAY_PER_HOUR * hours
	)

	if steps > 0:
		state.pain = maxi(0, state.pain - steps)


# =============================================================================
# ФИЗИОЛОГИЧЕСКИЙ И ПСИХОЛОГИЧЕСКИЙ СТРЕСС
# =============================================================================

func _process_stress(
	state: PlayerState,
	hours: float
) -> void:

	var actor_id := _get_actor_id(state)

	var physical_steps := accumulate(
		actor_id,
		"stress_physical",
		STRESS_PHYS_DECAY_PER_HOUR * hours
	)

	if physical_steps > 0:
		state.stress_physiological = maxi(
			0,
			state.stress_physiological - physical_steps
		)

	var psychological_steps := accumulate(
		actor_id,
		"stress_psychological",
		STRESS_PSY_DECAY_PER_HOUR * hours
	)

	if psychological_steps > 0:
		state.stress_psychological = maxi(
			0,
			state.stress_psychological - psychological_steps
		)


# =============================================================================
# ДЫХАНИЕ
# =============================================================================

func _process_respiration(
	state: PlayerState,
	hours: float
) -> void:
	var activity: float = clampf(
		state.physical_activity_load,
		0.0,
		1.0
	)

	# При нагрузке дыхание учащается.
	var target_breathing_rate: float = (
		state.breathing_rate_rest
		+ activity * 18.0
	)

	# Существующие причины учащённого дыхания сохраняются.
	if state.spo2 < 90.0:
		target_breathing_rate = maxf(
			target_breathing_rate,
			24.0
		)

	if state.respiratory_effort > 0.5:
		target_breathing_rate = maxf(
			target_breathing_rate,
			22.0
		)

	if state.stress_physiological > 50:
		target_breathing_rate = maxf(
			target_breathing_rate,
			20.0
		)

	# Плавное изменение частоты дыхания.
	var breathing_step: float = 1200.0  * hours

	state.breathing_rate = move_toward(
		state.breathing_rate,
		target_breathing_rate,
		breathing_step
	)

	state.breathing_rate = clampf(
		state.breathing_rate,
		6.0,
		60.0
	)

	# SpO2 здорового организма практически не зависит
	# от обычной физической нагрузки.
	# Сохраняем небольшие естественные колебания.
	var phase: float = state.physiology_variation_phase

	var target_spo2: float = (
		state.spo2_rest
		+ sin(phase * 0.67 + 2.1) * 0.2
	)

	state.spo2 = move_toward(
		state.spo2,
		target_spo2,
		0.5 * hours
	)

	state.spo2 = clampf(
		state.spo2,
		70.0,
		100.0
	)

# =============================================================================
# СОЗНАНИЕ
# =============================================================================

func _process_consciousness(
	state: PlayerState,
	hours: float
) -> void:

	if state.mind == null:
		return

	var blood_ratio: float = clampf(
		state.blood_volume_current
		/ maxf(0.01, state.blood_volume_max),
		0.0,
		1.0
	)

	var blood_loss_ratio: float = 1.0 - blood_ratio

	# =========================================================
	# НАРУШЕНИЕ МОЗГОВОГО КРОВООБРАЩЕНИЯ
	# =========================================================

	# Влияние кровопотери.
	var blood_impairment: float = 0.0

	if blood_loss_ratio > 0.30:
		blood_impairment = (
			(blood_loss_ratio - 0.30) * 150.0
		)

	# Влияние низкого систолического давления.
	var pressure_impairment: float = 0.0

	if state.blood_pressure_systolic < 90:
		pressure_impairment = (
			(90.0 - state.blood_pressure_systolic) * 0.75
		)

	# Учитываем наиболее выраженное нарушение
	# циркуляции, чтобы не складывать дважды связанные причины.
	var circulation_impairment: float = maxf(
		blood_impairment,
		pressure_impairment
	)

	# =========================================================
	# НЕДОСТАТОК КИСЛОРОДА
	# =========================================================

	var oxygen_impairment: float = 0.0

	if state.spo2 < 90.0:
		oxygen_impairment = (
			(90.0 - state.spo2) * 1.5
		)

	# =========================================================
	# ЦЕЛЕВОЙ УРОВЕНЬ СОЗНАНИЯ
	# =========================================================

	var total_impairment: float = clampf(
		circulation_impairment + oxygen_impairment,
		0.0,
		100.0
	)

	var target_consciousness: float = (
		100.0 - total_impairment
	)

	var current_consciousness: float = (
		state.mind.consciousness_level
	)

	# =========================================================
	# ПОСТЕПЕННОЕ ИЗМЕНЕНИЕ
	# =========================================================

	var change_rate: float = (
		CONSCIOUSNESS_RECOVERY_PER_HOUR
	)

	if target_consciousness < current_consciousness:
		change_rate = CONSCIOUSNESS_DECLINE_PER_HOUR

	var new_consciousness: float = move_toward(
		current_consciousness,
		target_consciousness,
		change_rate * hours
	)

	state.mind.set_consciousness_level(
		new_consciousness
	)


# =============================================================================
# СТАДИИ ЦИРКУЛЯТОРНОГО ШОКА
# =============================================================================


func _update_shock_stage(state: PlayerState) -> void:

	var blood_max: float = maxf(
		0.01,
		state.blood_volume_max
	)

	var blood_loss_ratio: float = clampf(
		1.0 - state.blood_volume_current / blood_max,
		0.0,
		1.0
	)

	if blood_loss_ratio <= 0.0:
		state.shock_stage = 0

	elif blood_loss_ratio <= SHOCK_CLASS_I_LIMIT:
		state.shock_stage = 1

	elif blood_loss_ratio <= SHOCK_CLASS_II_LIMIT:
		state.shock_stage = 2

	elif blood_loss_ratio <= SHOCK_CLASS_III_LIMIT:
		state.shock_stage = 3

	else:
		state.shock_stage = 4

# =============================================================================
# КРИТИЧЕСКИЕ СОСТОЯНИЯ
# =============================================================================

func _check_critical_conditions(
	state: PlayerState,
	actor_id: String
) -> void:

	if state.blood_volume_current <= MIN_FATAL_BLOOD_VOLUME:
		state.die()
		clear_actor_accumulators(actor_id)
		_vessel_injuries.erase(actor_id)


# =============================================================================
# МАТЕМАТИЧЕСКИЕ ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# =============================================================================

func _move_toward_int(
	current: int,
	target: int,
	step: int
) -> int:

	if current < target:
		return mini(target, current + step)

	if current > target:
		return maxi(target, current - step)

	return current


func _move_toward_float(
	current: float,
	target: float,
	step: float
) -> float:

	return move_toward(current, target, step)


func _valid_number(value: float) -> bool:
	return is_finite(value)


func _error(message: String) -> Dictionary:
	return {
		"success": false,
		"error": message
	}
