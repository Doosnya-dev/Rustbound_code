
extends Node

signal metabolism_updated(actor_id: String)

# =============================================================================
# НАСТРОЙКИ
# Все временные величины заданы в игровых часах.
# =============================================================================

# Временные тестовые потребности.
# Пока сохраняем до подключения полноценного расхода воды и потребностей.
const TEST_HUNGER_LOSS_PER_HOUR: float = 1.4
const TEST_THIRST_LOSS_PER_HOUR: float = 10.0
const TEST_WATER_LOSS_PER_HOUR: float = 0.08

var _need_accumulators: Dictionary = {}

# Энергетический обмен.
const BASAL_ENERGY_KCAL_PER_HOUR: float = 70.0

const DIGESTION_DURATION_HOURS: float = 4.0

const KCAL_PER_GRAM_PROTEIN: float = 4.0
const KCAL_PER_GRAM_CARBOHYDRATE: float = 4.0
const KCAL_PER_GRAM_FAT: float = 9.0

const GLYCOGEN_KCAL_PER_GRAM: float = 4.0
const FAT_KCAL_PER_GRAM: float = 9.0

# Доля расхода энергии, покрываемая гликогеном.
# Мышечный гликоген преимущественно используется при активности.
const BASAL_GLYCOGEN_SHARE: float = 0.15
const ACTIVITY_GLYCOGEN_SHARE: float = 0.50

# Катаболизм белков начинает усиливаться,
# когда жировой резерв опускается ниже этого отношения.
const PROTEIN_CATABOLISM_THRESHOLD: float = 0.30
const MAX_PROTEIN_ENERGY_SHARE: float = 0.25

# Скорость восстановления белков организма.
const PROTEIN_SYNTHESIS_PER_HOUR: float = 1.0

# Глюкоза крови.
const GLUCOSE_RECOVERY_RATE: float = 0.25
const GLUCOSE_MIN: float = 3.5
const GLUCOSE_MAX: float = 7.0

# =============================================================================
# ОСНОВНОЙ ИНТЕРФЕЙС
# =============================================================================

func tick_actor(state: PlayerState, delta_game_hours: float) -> void:
	if state == null or state.is_dead:
		return

	if delta_game_hours <= 0.0:
		return

	_process_digestion(state, delta_game_hours)
	_process_test_needs(state, delta_game_hours)
	_process_energy_balance(state, delta_game_hours)
	_process_protein_synthesis(state, delta_game_hours)
	_process_glucose(state, delta_game_hours)
	_update_starvation(state)
	_update_hydration_level(state)

	state.recalculate_derived_physiology()

	metabolism_updated.emit(_get_actor_id(state))


# =============================================================================
# ПОТРЕБЛЕНИЕ ПИЩИ
# =============================================================================

func consume_nutrients(
	state: PlayerState,
	nutrients: Dictionary
) -> bool:
	if state == null or state.is_dead:
		return false

	var portion: Dictionary = nutrients.duplicate(true)
	portion["_remaining_hours"] = DIGESTION_DURATION_HOURS

	state.digestion_queue.append(portion)

	return true


# =============================================================================
# ПЕРЕВАРИВАНИЕ И УСВОЕНИЕ
# =============================================================================

func _process_digestion(
	state: PlayerState,
	delta_game_hours: float
) -> void:
	for i in range(state.digestion_queue.size() - 1, -1, -1):
		var portion: Dictionary = state.digestion_queue[i]

		var remaining: float = float(
			portion.get("_remaining_hours", 0.0)
		)

		if remaining <= 0.0:
			state.digestion_queue.remove_at(i)
			continue

		var elapsed: float = minf(delta_game_hours, remaining)
		var fraction: float = elapsed / remaining

		_absorb_portion(state, portion, fraction)

		remaining -= elapsed
		portion["_remaining_hours"] = remaining

		if remaining <= 0.001:
			state.digestion_queue.remove_at(i)


func _absorb_portion(
	state: PlayerState,
	portion: Dictionary,
	fraction: float
) -> void:
	var protein := _take_fraction(portion, "protein_g", fraction)
	var fat := _take_fraction(portion, "fat_g", fraction)
	var carbohydrates := _take_fraction(
		portion,
		"carbohydrates_g",
		fraction
	)
	var fiber := _take_fraction(portion, "fiber_g", fraction)

	var water := _take_fraction(portion, "water_ml", fraction)

	var sodium := _take_fraction(portion, "sodium_mg", fraction)
	var potassium := _take_fraction(portion, "potassium_mg", fraction)
	var chloride := _take_fraction(portion, "chloride_mg", fraction)

	# Белки поступают в доступный пул аминокислот.
	state.amino_acid_pool_g += protein

	# Жиры постепенно пополняют жировой резерв.
	state.fat_reserve_g = minf(
		state.fat_reserve_max_g,
		state.fat_reserve_g + fat
	)

	# Углеводы пополняют гликоген.
	_store_carbohydrates(state, carbohydrates)

	# Вода.
	state.body_water_l = minf(
		state.body_water_target_l * 1.15,
		state.body_water_l + water / 1000.0
	)

	state.daily_protein_g += protein
	state.daily_fat_g += fat
	state.daily_carbohydrates_g += carbohydrates
	state.daily_fiber_g += fiber
	state.daily_water_ml += water

	# Электролиты.
	_absorb_electrolytes(
		state,
		sodium,
		potassium,
		chloride
	)

	# Витамины.
	var vitamins: Dictionary = portion.get("vitamins", {})

	for vitamin_id in vitamins:
		var amount := _take_nested_fraction(
			portion,
			"vitamins",
			vitamin_id,
			fraction
		)

		state.add_vitamin(vitamin_id, amount)

	# Минералы.
	var minerals: Dictionary = portion.get("minerals", {})

	for mineral_id in minerals:
		var amount := _take_nested_fraction(
			portion,
			"minerals",
			mineral_id,
			fraction
		)

		state.add_mineral(mineral_id, amount)

	# Энергетическая ценность усвоенной пищи.
	var gained_energy := (
		protein * KCAL_PER_GRAM_PROTEIN
		+ carbohydrates * KCAL_PER_GRAM_CARBOHYDRATE
		+ fat * KCAL_PER_GRAM_FAT
	)

	state.energy_balance_kcal += gained_energy


# =============================================================================
# ИЗВЛЕЧЕНИЕ ЧАСТИ ПИТАТЕЛЬНОГО ВЕЩЕСТВА
# =============================================================================

func _take_fraction(
	portion: Dictionary,
	key: String,
	fraction: float
) -> float:
	var remaining := float(portion.get(key, 0.0))
	var amount := remaining * fraction

	portion[key] = remaining - amount

	return amount


func _take_nested_fraction(
	portion: Dictionary,
	dictionary_key: String,
	key: String,
	fraction: float
) -> float:
	var values: Dictionary = portion.get(dictionary_key, {})

	var remaining := float(values.get(key, 0.0))
	var amount := remaining * fraction

	values[key] = remaining - amount
	portion[dictionary_key] = values

	return amount


# =============================================================================
# УГЛЕВОДНЫЙ ОБМЕН
# =============================================================================

func _store_carbohydrates(
	state: PlayerState,
	carbohydrates: float
) -> void:
	if carbohydrates <= 0.0:
		return

	var glycogen_amount := carbohydrates * 0.8
	var glucose_amount := carbohydrates * 0.2

	# Сначала печёночный гликоген.
	var liver_space := maxf(
		0.0,
		state.liver_glycogen_max_g - state.liver_glycogen_g
	)

	var liver_gain := minf(liver_space, glycogen_amount)

	state.liver_glycogen_g += liver_gain
	glycogen_amount -= liver_gain

	# Затем мышечный гликоген.
	var muscle_space := maxf(
		0.0,
		state.muscle_glycogen_max_g - state.muscle_glycogen_g
	)

	var muscle_gain := minf(muscle_space, glycogen_amount)

	state.muscle_glycogen_g += muscle_gain
	glycogen_amount -= muscle_gain

	# Избыток углеводов может пополнять жировой резерв.
	if glycogen_amount > 0.0:
		var converted_fat := (
			glycogen_amount
			* KCAL_PER_GRAM_CARBOHYDRATE
			/ KCAL_PER_GRAM_FAT
		)

		state.fat_reserve_g = minf(
			state.fat_reserve_max_g,
			state.fat_reserve_g + converted_fat
		)

	# Временное повышение глюкозы крови.
	state.blood_glucose_mmol_l = clampf(
		state.blood_glucose_mmol_l + glucose_amount * 0.02,
		2.0,
		15.0
	)


# =============================================================================
# ЭНЕРГЕТИЧЕСКИЙ ОБМЕН
# =============================================================================

func _process_energy_balance(
	state: PlayerState,
	delta_game_hours: float
) -> void:
	var expenditure := (
		BASAL_ENERGY_KCAL_PER_HOUR
		* delta_game_hours
	)

	_apply_energy_expenditure(state, expenditure, false)


# Единый механизм расхода энергии.
# Используется базовым обменом и физической активностью.

func _apply_energy_expenditure(
	state: PlayerState,
	kcal: float,
	is_activity: bool
) -> void:
	if kcal <= 0.0:
		return

	state.energy_balance_kcal -= kcal

	# Определяем степень истощения жирового резерва.
	var fat_ratio := clampf(
		state.fat_reserve_g / maxf(1.0, state.fat_reserve_max_g),
		0.0,
		1.0
	)

	# При истощении жира организм постепенно увеличивает
	# использование белков в качестве источника энергии.
	var protein_share := 0.0

	if fat_ratio < PROTEIN_CATABOLISM_THRESHOLD:
		protein_share = (
			1.0 - fat_ratio / PROTEIN_CATABOLISM_THRESHOLD
		) * MAX_PROTEIN_ENERGY_SHARE

	var protein_energy := kcal * protein_share
	var used_protein_energy := _consume_protein_energy(
		state,
		protein_energy
	)

	var remaining_energy := kcal - used_protein_energy

	# Распределяем расход гликогена.
	if is_activity:
		# При активности преимущественно расходуется мышечный гликоген.
		var glycogen_budget := (
			remaining_energy * ACTIVITY_GLYCOGEN_SHARE
		)

		var muscle_energy := minf(
			glycogen_budget,
			state.muscle_glycogen_g * GLYCOGEN_KCAL_PER_GRAM
		)

		state.muscle_glycogen_g -= (
			muscle_energy / GLYCOGEN_KCAL_PER_GRAM
		)

		remaining_energy -= muscle_energy

	else:
		# При базовом обмене используется печёночный гликоген.
		var glycogen_budget := (
			remaining_energy * BASAL_GLYCOGEN_SHARE
		)

		var liver_energy := minf(
			glycogen_budget,
			state.liver_glycogen_g * GLYCOGEN_KCAL_PER_GRAM
		)

		state.liver_glycogen_g -= (
			liver_energy / GLYCOGEN_KCAL_PER_GRAM
		)

		remaining_energy -= liver_energy

	# Остаток покрывается жировым резервом.
	if remaining_energy > 0.0:
		var fat_used := minf(
			state.fat_reserve_g,
			remaining_energy / FAT_KCAL_PER_GRAM
		)

		state.fat_reserve_g -= fat_used

		remaining_energy -= fat_used * FAT_KCAL_PER_GRAM


# Расход доступных аминокислот и белков организма.
# Сначала используется свободный аминокислотный пул,
# затем белки тканей.

func _consume_protein_energy(
	state: PlayerState,
	kcal: float
) -> float:
	if kcal <= 0.0:
		return 0.0

	var grams_needed := kcal / KCAL_PER_GRAM_PROTEIN

	var amino_used := minf(
		state.amino_acid_pool_g,
		grams_needed
	)

	state.amino_acid_pool_g -= amino_used
	grams_needed -= amino_used

	var body_protein_used := minf(
		state.body_protein_reserve_g,
		grams_needed
	)

	state.body_protein_reserve_g -= body_protein_used

	return (
		amino_used + body_protein_used
	) * KCAL_PER_GRAM_PROTEIN


# =============================================================================
# ВОССТАНОВЛЕНИЕ БЕЛКОВ ОРГАНИЗМА
# =============================================================================

func _process_protein_synthesis(
	state: PlayerState,
	delta_game_hours: float
) -> void:
	if state.amino_acid_pool_g <= 0.0:
		return

	if state.body_protein_reserve_g >= state.body_protein_max_g:
		return

	# При выраженном обезвоживании восстановление замедляется.
	var hydration_ratio := state.get_water_balance_ratio()

	if hydration_ratio < 0.8:
		return

	var synthesis_rate := PROTEIN_SYNTHESIS_PER_HOUR

	var available_space := (
		state.body_protein_max_g
		- state.body_protein_reserve_g
	)

	var synthesized := minf(
		state.amino_acid_pool_g,
		minf(
			available_space,
			synthesis_rate * delta_game_hours
		)
	)

	state.amino_acid_pool_g -= synthesized
	state.body_protein_reserve_g += synthesized


# =============================================================================
# ПОСЛЕДСТВИЯ ГОЛОДАНИЯ
# =============================================================================

func _update_starvation(state: PlayerState) -> void:
	var fat_ratio := clampf(
		state.fat_reserve_g / maxf(1.0, state.fat_reserve_max_g),
		0.0,
		1.0
	)

	var protein_ratio := clampf(
		state.body_protein_reserve_g / maxf(
			1.0,
			state.body_protein_max_g
		),
		0.0,
		1.0
	)

	# Общая тяжесть истощения.
	# Потеря жира влияет раньше, потеря белков усиливает состояние.
	state.starvation_level = clampf(
		(1.0 - fat_ratio) * 0.6
		+ (1.0 - protein_ratio) * 0.4,
		0.0,
		1.0
	)

	# Критическое истощение организма.
	if (
		state.fat_reserve_g <= 0.0
		and state.body_protein_reserve_g
			<= state.body_protein_max_g * 0.10
	):
		state.die()


# =============================================================================
# ГЛЮКОЗА КРОВИ
# =============================================================================

func _process_glucose(
	state: PlayerState,
	delta_game_hours: float
) -> void:
	if state.blood_glucose_mmol_l < GLUCOSE_MIN:
		var missing := (
			GLUCOSE_MIN - state.blood_glucose_mmol_l
		)

		var recovery := minf(
			missing,
			GLUCOSE_RECOVERY_RATE * delta_game_hours
		)

		# Печень поддерживает уровень глюкозы.
		var glycogen_cost := recovery * 2.0

		if state.liver_glycogen_g >= glycogen_cost:
			state.liver_glycogen_g -= glycogen_cost
			state.blood_glucose_mmol_l += recovery

	elif state.blood_glucose_mmol_l > GLUCOSE_MAX:
		var excess := (
			state.blood_glucose_mmol_l - GLUCOSE_MAX
		)

		state.blood_glucose_mmol_l = maxf(
			GLUCOSE_MAX,
			state.blood_glucose_mmol_l
			- excess * 0.1 * delta_game_hours
		)


# =============================================================================
# ЭЛЕКТРОЛИТЫ
# =============================================================================

func _absorb_electrolytes(
	state: PlayerState,
	sodium_mg: float,
	potassium_mg: float,
	chloride_mg: float
) -> void:
	var water_volume := maxf(1.0, state.body_water_l)

	var sodium_mmol := sodium_mg / 22.99
	var potassium_mmol := potassium_mg / 39.10
	var chloride_mmol := chloride_mg / 35.45

	state.sodium_mmol_l = clampf(
		state.sodium_mmol_l + sodium_mmol / water_volume * 0.1,
		100.0,
		180.0
	)

	state.potassium_mmol_l = clampf(
		state.potassium_mmol_l + potassium_mmol / water_volume * 0.1,
		2.0,
		8.0
	)

	state.chloride_mmol_l = clampf(
		state.chloride_mmol_l + chloride_mmol / water_volume * 0.1,
		70.0,
		130.0
	)


# =============================================================================
# ГИДРАТАЦИЯ
# =============================================================================

func _update_hydration_level(state: PlayerState) -> void:
	var ratio := state.get_water_balance_ratio()

	state.hydration_level = clampi(
		int(ratio * 1000.0),
		0,
		1500
	)


# =============================================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# =============================================================================

func _get_actor_id(state: PlayerState) -> String:
	if state.peer_id > 0:
		return str(state.peer_id)

	return str(state.get_instance_id())


# =============================================================================
# РАСХОД ЭНЕРГИИ ОТ АКТИВНОСТИ
# =============================================================================

func apply_activity_energy(
	state: PlayerState,
	kcal: float
) -> void:
	if state == null or state.is_dead or kcal <= 0.0:
		return

	_apply_energy_expenditure(state, kcal, true)
	_update_starvation(state)

	state.recalculate_derived_physiology()


# =============================================================================
# ВРЕМЕННЫЕ ТЕСТОВЫЕ ПОТРЕБНОСТИ
# =============================================================================

func _accumulate_need(
	actor_id: String,
	field: String,
	amount: float
) -> int:
	if not _need_accumulators.has(actor_id):
		_need_accumulators[actor_id] = {}

	var actor_data: Dictionary = _need_accumulators[actor_id]
	var current := float(actor_data.get(field, 0.0)) + amount

	var whole := int(floor(current))
	actor_data[field] = current - whole

	return whole


func _process_test_needs(
	state: PlayerState,
	delta_game_hours: float
) -> void:
	var actor_id := _get_actor_id(state)

	var hunger_loss := _accumulate_need(
		actor_id,
		"hunger",
		TEST_HUNGER_LOSS_PER_HOUR * delta_game_hours
	)

	var thirst_loss := _accumulate_need(
		actor_id,
		"thirst",
		TEST_THIRST_LOSS_PER_HOUR * delta_game_hours
	)

	if hunger_loss > 0:
		state.hunger = maxi(0, state.hunger - hunger_loss)

	if thirst_loss > 0:
		state.thirst = maxi(0, state.thirst - thirst_loss)

	# Временная базовая потеря воды.
	state.body_water_l = maxf(
		0.0,
		state.body_water_l
		- TEST_WATER_LOSS_PER_HOUR * delta_game_hours
	)
