
extends Resource
class_name PlayerState

# =============================================================================
# NETWORK IDENTITY
# =============================================================================

var peer_id: int = 0
var is_dead: bool = false

# =============================================================================
# CHARACTER IDENTITY
# =============================================================================

var character_name: String = ""
var age: int = 25
var gender: String = "male"
var trans_status: String = ""
var orientation: String = "hetero"

var karma: int = 0
var tags: Array[String] = []
var traits: Array = []
var perks: Array = []
var mutations: Array = []

var mind: MindState = MindState.new()

# =============================================================================
# SKILLS AND WEAPON MASTERY
# =============================================================================

# 14 passive skills. Values are 0-100.
var skills: Dictionary = {
	"strength": 0,
	"endurance": 0,
	"mag_drills": 0,
	"melee": 0,
	"infected_adaptation": 0,
	"stress_resist": 0,
	"breath_control": 0,
	"immunity": 0,
	"cycling_transport": 0,
	"cold_resilience": 0,
	"field_tech": 0,
	"first_aid": 0,
	"stealth_tracking": 0,
	"excavation": 0
}

var skill_xp: Dictionary = {}

# Weapon mastery is separate from passive skills.
# Each mastery group has a level of 0-5 and its own XP.
var weapon_mastery: Dictionary = {}
var weapon_mastery_xp: Dictionary = {}

# =============================================================================
# ORGANS AND WOUNDS
# =============================================================================

var organs: CharacterOrgans = CharacterOrgans.new()
var wounds: Array[WoundData] = []

# =============================================================================
# BLOOD AND HEMODYNAMICS
# =============================================================================

var blood_pressure_systolic_rest: int = 120
var blood_pressure_diastolic_rest: int = 80

# Blood volume in liters.
var blood_volume_current: float = 5000.0
var blood_volume_max: float = 5000.0

var heart_rate: int = 70
var heart_rate_rest: int = 70

var blood_pressure_systolic: int = 120
var blood_pressure_diastolic: int = 80

# Hemodynamic values.
var cardiac_output_l_min: float = 5.0
var stroke_volume_ml: float = 71.0
var vascular_resistance: float = 1.0

# Compensatory response.
var shock_stage: int = 0
# 0 = no shock
# 1 = compensated
# 2 = decompensated
# 3 = critical

var circulatory_stress: float = 0.0

# =============================================================================
# OXYGEN TRANSPORT
# =============================================================================

var spo2: float = 98.0
var spo2_rest: float = 98.0

var hemoglobin_g_dl: float = 15.0

# Calculated oxygen transport indicators.
var oxygen_delivery_ml_min: float = 1000.0
var oxygen_consumption_ml_min: float = 250.0

# =============================================================================
# RESPIRATION
# =============================================================================
# Текущая физическая нагрузка от движения. 0.0–1.0.
var physical_activity_load: float = 0.0

# Фаза плавных естественных колебаний физиологических показателей.
var physiology_variation_phase: float = 0.0
var breathing_rate: float = 16.0
var breathing_rate_rest: float = 16.0

var respiratory_effort: float = 0.0
var oxygen_debt: float = 0.0

# =============================================================================
# ACID-BASE BALANCE
# =============================================================================

var blood_ph: float = 7.40
var blood_pco2_mmhg: float = 40.0
var bicarbonate_mmol_l: float = 24.0
var lactate_mmol_l: float = 1.0

# =============================================================================
# WATER AND ELECTROLYTE BALANCE
# =============================================================================

# Total body water, liters.
var body_water_l: float = 42.0
var body_water_target_l: float = 42.0

# Plasma electrolyte concentrations, mmol/L.
var sodium_mmol_l: float = 140.0
var potassium_mmol_l: float = 4.0
var chloride_mmol_l: float = 102.0

# Accumulated water losses, liters.
var water_loss_sweat_l: float = 0.0
var water_loss_urine_l: float = 0.0
var water_loss_respiration_l: float = 0.0

# Current sweating rate, liters per hour.
var sweating_rate_l_h: float = 0.0

# Compatibility indicator. 0-1000.
# Actual water balance is represented by body_water_l.
var hydration_level: int = 1000

# =============================================================================
# ENERGY AND NUTRITION
# =============================================================================

# Blood glucose, mmol/L.
var blood_glucose_mmol_l: float = 5.0

# Пища, находящаяся в процессе переваривания.
var digestion_queue: Array[Dictionary] = []

# Glycogen reserves, grams.
var liver_glycogen_g: float = 100.0
var liver_glycogen_max_g: float = 120.0

var muscle_glycogen_g: float = 350.0
var muscle_glycogen_max_g: float = 400.0

# Energy reserves.
var fat_reserve_g: float = 12000.0
var fat_reserve_max_g: float = 20000.0

# Body protein reserve, grams.
var body_protein_reserve_g: float = 12000.0
var body_protein_max_g: float = 12000.0

# Available amino acids, grams.
var amino_acid_pool_g: float = 100.0

# Cumulative energy balance, kcal.
var energy_balance_kcal: float = 0.0

# Current starvation severity, 0.0-1.0.
var starvation_level: float = 0.0

# Accumulated nutritional intake.
var daily_protein_g: float = 0.0
var daily_fat_g: float = 0.0
var daily_carbohydrates_g: float = 0.0
var daily_fiber_g: float = 0.0
var daily_water_ml: float = 0.0

# =============================================================================
# СОСУДИСТЫЕ ПОВРЕЖДЕНИЯ
# =============================================================================

var vascular_injuries: Array[Dictionary] = []
var vascular_injury_counter: int = 0


func add_vascular_injury(injury_data: Dictionary) -> String:
	if injury_data.is_empty():
		return ""

	vascular_injury_counter += 1

	var injury := injury_data.duplicate(true)
	var injury_id := "vascular_%d" % vascular_injury_counter

	injury["injury_id"] = injury_id
	injury["active"] = true

	vascular_injuries.append(injury)
	return injury_id


func update_vascular_injury(injury_id: String, changes: Dictionary) -> bool:
	for i in range(vascular_injuries.size()):
		if vascular_injuries[i].get("injury_id", "") == injury_id:
			for key in changes:
				vascular_injuries[i][key] = changes[key]
			return true

	return false


func remove_vascular_injury(injury_id: String) -> bool:
	for i in range(vascular_injuries.size()):
		if vascular_injuries[i].get("injury_id", "") == injury_id:
			vascular_injuries.remove_at(i)
			return true

	return false

# =============================================================================
# VITAMIN STORES
# =============================================================================

# Values are stored in their respective units.
# A, D, K, B12, folate and others use different units.

var vitamin_stores: Dictionary = {
	"vitamin_a_ug": 500.0,
	"vitamin_b1_mg": 1.2,
	"vitamin_b2_mg": 1.3,
	"vitamin_b3_mg": 16.0,
	"vitamin_b5_mg": 5.0,
	"vitamin_b6_mg": 1.3,
	"vitamin_b7_ug": 30.0,
	"vitamin_b9_ug": 400.0,
	"vitamin_b12_ug": 2.4,
	"vitamin_c_mg": 90.0,
	"vitamin_d_ug": 15.0,
	"vitamin_e_mg": 15.0,
	"vitamin_k_ug": 120.0
}

# =============================================================================
# MINERAL STORES
# =============================================================================

# Sodium, potassium and chloride are represented by plasma concentrations above.
# Other minerals are represented by body stores.

var mineral_stores: Dictionary = {
	"calcium_g": 1000.0,
	"magnesium_mg": 25000.0,
	"phosphorus_g": 600.0,
	"iron_mg": 4000.0,
	"zinc_mg": 2000.0,
	"copper_mg": 100.0,
	"manganese_mg": 12.0,
	"selenium_ug": 15000.0,
	"iodine_ug": 150000.0
}

# =============================================================================
# THERMOREGULATION
# =============================================================================

# Core temperature.
var core_temperature: float = 36.6

# Skin temperature.
var skin_temperature: float = 33.0

# Average extremity temperatures.
var arms_temperature: float = 32.0
var legs_temperature: float = 32.0

# Compatibility field. Represents core temperature.
var temperature_body: float = 36.6

# =============================================================================
# LOCAL PERFUSION AND ISCHEMIA
# =============================================================================

# Normalized local blood flow, 0.0-1.0.
var local_perfusion: Dictionary = {
	"left_arm": 1.0,
	"right_arm": 1.0,
	"left_leg": 1.0,
	"right_leg": 1.0
}

# Accumulated ischemia time in seconds.
var ischemia_time: Dictionary = {
	"left_arm": 0.0,
	"right_arm": 0.0,
	"left_leg": 0.0,
	"right_leg": 0.0
}

# Tourniquet state.
var tourniquets: Dictionary = {
	"left_arm": false,
	"right_arm": false,
	"left_leg": false,
	"right_leg": false
}

# =============================================================================
# PAIN, STRESS AND CONSCIOUSNESS
# =============================================================================

var pain: int = 0
var stress_physiological: int = 0
var stress_psychological: int = 0

# 0 = unconscious
# 1 = severely impaired
# 2 = impaired
# 3 = conscious
var consciousness_level: int = 3

var panic_chance: float = 0.0

# =============================================================================
# PHYSIOLOGICAL CONSEQUENCES
# =============================================================================

var accuracy_modifier: int = 0
var speed_modifier: float = 1.0
var recovery_rate: float = 1.0

# Hand tremor caused by exertion, hypoglycemia, stress etc.
# 0.0-1.0.
var hand_tremor: float = 0.0

# Remaining respiratory recovery after exertion.
var respiratory_recovery: float = 0.0

# General muscle fatigue. 0.0-1.0.
var muscle_fatigue: float = 0.0

# Muscle pain caused by prolonged exertion. 0-100.
# Separate from injury-related pain.
var muscle_pain: float = 0.0

# Stamina thresholds.
const STAMINA_BREATHLESS_PERCENT: float = 32.0
const STAMINA_EXHAUSTION_PERCENT: float = 10.0

# Additional energy expenditure under severe exhaustion.
const EXHAUSTION_ENERGY_MULTIPLIER: float = 1.25

# Muscle fatigue recovers five times slower than stamina.
const MUSCLE_FATIGUE_RECOVERY_RATIO: float = 5.0

# =============================================================================
# SURVIVAL NEEDS
# =============================================================================

# These represent subjective needs, not actual nutritional reserves.
var hunger: int = 2500
var thirst: int = 1000
var rest: int = 1000

# Radiation exposure, μSv.
var radiation_level: int = 0

# =============================================================================
# EQUIPMENT
# =============================================================================

var equipped: Dictionary = {
	"head":             {1: null, 2: null, 3: null, 4: null},
	"torso":            {1: null, 2: null, 3: null, 4: null},
	"tail":             {1: null, 2: null, 3: null, 4: null},
	"left_shoulder":    {1: null, 2: null, 3: null, 4: null},
	"left_forearm":     {1: null, 2: null, 3: null, 4: null},
	"left_hand":        {1: null, 2: null, 3: null, 4: null},
	"right_shoulder":   {1: null, 2: null, 3: null, 4: null},
	"right_forearm":    {1: null, 2: null, 3: null, 4: null},
	"right_hand":       {1: null, 2: null, 3: null, 4: null},
	"left_thigh":       {1: null, 2: null, 3: null, 4: null},
	"left_shin":        {1: null, 2: null, 3: null, 4: null},
	"left_foot":        {1: null, 2: null, 3: null, 4: null},
	"right_thigh":      {1: null, 2: null, 3: null, 4: null},
	"right_shin":       {1: null, 2: null, 3: null, 4: null},
	"right_foot":       {1: null, 2: null, 3: null, 4: null}
}

var equipped_weapon_main: WeaponData = null
var equipped_weapon_holster: WeaponData = null
# Runtime-состояния конкретных экземпляров оружия.
# Ключ — ItemData.instance_id, значение — WeaponRuntimeState.
var weapon_runtime_states: Dictionary = {}

# Carried mass is supplied by the physical inventory/carrying system.
var current_weight: float = 0.0

# =============================================================================
# ENVIRONMENT
# =============================================================================

var current_time_of_day: String = "day"
var current_weather_type: String = "clear"
var current_weather_rank: int = 0
var has_night_vision: bool = false
var active_debuffs: Dictionary = {}

# =============================================================================
# STAMINA AND MOVEMENT
# =============================================================================

var max_stamina_legs: float = 10000.0
var stamina_legs: float = 10000.0

var max_stamina_arms: float = 10000.0
var stamina_arms: float = 10000.0

var walk_speed_multiplier: float = 0.8
var _saved_walk_multiplier: float = 0.8
var is_sprinting: bool = false

# =============================================================================
# STAMINA HELPERS
# =============================================================================

func get_stamina_legs_percent() -> int:
	return int(round(
		(stamina_legs / maxf(1.0, max_stamina_legs)) * 100.0
	))


func get_stamina_arms_percent() -> int:
	return int(round(
		(stamina_arms / maxf(1.0, max_stamina_arms)) * 100.0
	))


func get_target_speed_ratio() -> float:
	if is_sprinting:
		return speed_modifier

	return clampf(walk_speed_multiplier, 0.0, 0.8) * speed_modifier


func can_sprint() -> bool:
	if is_dead:
		return false

	if consciousness_level < 3:
		return false

	if blood_volume_current <= blood_volume_max * 0.6:
		return false

	if spo2 < 85.0:
		return false

	if hand_tremor >= 0.95:
		return false

	var leg_zones: Array[String] = [
		"left_thigh",
		"left_shin",
		"left_foot",
		"right_thigh",
		"right_shin",
		"right_foot"
	]

	for wound in wounds:
		if wound.body_zone in leg_zones:
			if wound.severity >= 3 or wound.bleed_rate > 0.0:
				return false

	return true

# =============================================================================
# EQUIPMENT MASS
# =============================================================================

func update_current_weight() -> void:
	current_weight = 0.0

	var counted_ids: Dictionary = {}

	# Одежда и броня.
	for zone in equipped:
		for layer in equipped[zone]:
			var item: ItemData = equipped[zone][layer] as ItemData

			if item == null:
				continue

			var item_id: String = item.instance_id

			if not item_id.is_empty() and counted_ids.has(item_id):
				continue

			if not item_id.is_empty():
				counted_ids[item_id] = true

			current_weight += item.weight * maxi(1, item.stack_count)

	# Оружие в основном слоте и кобуре.
	var weapons: Array[WeaponData] = [
		equipped_weapon_main,
		equipped_weapon_holster
	]

	for weapon: WeaponData in weapons:
		if weapon == null:
			continue

		var weapon_id: String = weapon.instance_id

		if not weapon_id.is_empty() and counted_ids.has(weapon_id):
			continue

		if not weapon_id.is_empty():
			counted_ids[weapon_id] = true

		current_weight += weapon.weight

		var runtime: WeaponRuntimeState = get_weapon_runtime_state(weapon)

		if runtime == null:
			continue

		# Масса установленных физических компонентов.
		for component_value: Variant in runtime.installed_components.values():
			var component: WeaponComponentData = (
				component_value as WeaponComponentData
			)

			if component != null:
				current_weight += component.weight

		# Масса установленного магазина.
		var magazine: MagazineData = runtime.current_magazine

		if magazine == null:
			continue

		if not magazine.instance_id.is_empty():
			if counted_ids.has(magazine.instance_id):
				continue

			counted_ids[magazine.instance_id] = true

		current_weight += magazine.weight

		# Масса патронов внутри магазина.
		for ammo_id: String in magazine.ammo_stack:
			var ammo_path: String = (
				"res://resources/itemsdata/ammo/"
				+ ammo_id
				+ ".tres"
			)

			var ammo_data: AmmoData = load(ammo_path) as AmmoData

			if ammo_data != null:
				current_weight += ammo_data.weight

# =============================================================================
# PHYSIOLOGY INITIALIZATION
# =============================================================================

func initialize_physiology() -> void:
	blood_volume_max = 5000.0
	blood_volume_current = blood_volume_max

	heart_rate_rest = 70
	heart_rate = heart_rate_rest

	blood_pressure_systolic_rest = 120
	blood_pressure_diastolic_rest = 80

	blood_pressure_systolic = blood_pressure_systolic_rest
	blood_pressure_diastolic = blood_pressure_diastolic_rest
	physical_activity_load = 0.0
	physiology_variation_phase = 0.0
	spo2_rest = 98.0
	spo2 = spo2_rest
	hemoglobin_g_dl = 15.0

	breathing_rate = 16.0
	breathing_rate_rest = 16.0

	core_temperature = 36.6
	temperature_body = core_temperature
	skin_temperature = 33.0
	arms_temperature = 32.0
	legs_temperature = 32.0

	blood_ph = 7.40
	blood_pco2_mmhg = 40.0
	bicarbonate_mmol_l = 24.0
	lactate_mmol_l = 1.0

	body_water_l = 42.0
	body_water_target_l = 42.0

	sodium_mmol_l = 140.0
	potassium_mmol_l = 4.0
	chloride_mmol_l = 102.0

	pain = 0
	stress_physiological = 0
	stress_psychological = 0

	shock_stage = 0
	circulatory_stress = 0.0

	oxygen_debt = 0.0
	respiratory_effort = 0.0
	respiratory_recovery = 0.0
	muscle_fatigue = 0.0
	muscle_pain = 0.0
	hand_tremor = 0.0

	recalculate_derived_physiology()


# =============================================================================
# DERIVED PHYSIOLOGY
# =============================================================================

func recalculate_derived_physiology() -> void:
	_update_consciousness()
	_update_accuracy()
	_update_speed()
	_update_panic()
	_update_recovery()


func _update_consciousness() -> void:
	if is_dead:
		consciousness_level = 0
		return

	var blood_ratio = blood_volume_current / maxf(0.01, blood_volume_max)

	if blood_ratio <= 0.3 or spo2 <= 55.0 or blood_ph <= 7.0:
		consciousness_level = 0
	elif blood_ratio <= 0.5 or spo2 <= 75.0 or blood_glucose_mmol_l < 2.0:
		consciousness_level = 1
	elif blood_ratio <= 0.7 or spo2 < 90.0 or pain >= 70:
		consciousness_level = 2
	else:
		consciousness_level = 3


func _update_accuracy() -> void:
	accuracy_modifier = 0

	if pain >= 30:
		accuracy_modifier -= int((pain - 30) * 0.3)

	if stress_physiological >= 50:
		accuracy_modifier -= int((stress_physiological - 50) * 0.4)

	if stress_psychological >= 50:
		accuracy_modifier -= int((stress_psychological - 50) * 0.3)

	if spo2 < 95.0:
		accuracy_modifier -= int((95.0 - spo2) * 2.0)

	accuracy_modifier -= int(hand_tremor * 30.0)

	if consciousness_level == 1:
		accuracy_modifier -= 30
	elif consciousness_level == 2:
		accuracy_modifier -= 15


func _update_speed() -> void:
	speed_modifier = 1.0

	if pain >= 50:
		speed_modifier -= (pain - 50) * 0.005

	var blood_ratio = blood_volume_current / maxf(0.01, blood_volume_max)

	if blood_ratio < 0.7:
		speed_modifier -= (1.0 - blood_ratio) * 0.5

	speed_modifier -= muscle_fatigue * 0.3

	if core_temperature < 35.0:
		speed_modifier -= (35.0 - core_temperature) * 0.05

	# Снижение скорости при истощении организма.
	speed_modifier -= starvation_level * 0.25

	if consciousness_level <= 1:
		speed_modifier *= 0.5

	speed_modifier = clampf(speed_modifier, 0.2, 1.0)


func _update_panic() -> void:
	panic_chance = 0.0

	panic_chance += stress_physiological / 500.0
	panic_chance += stress_psychological / 400.0
	panic_chance += pain / 400.0

	panic_chance = clampf(panic_chance, 0.0, 0.9)


func _update_recovery() -> void:
	recovery_rate = 1.0

	if rest < 300:
		recovery_rate -= 0.5

	if hunger < 500:
		recovery_rate -= 0.3

	if thirst < 300:
		recovery_rate -= 0.3

	if blood_glucose_mmol_l < 3.5:
		recovery_rate -= 0.2

	if muscle_fatigue > 0.5:
		recovery_rate -= muscle_fatigue * 0.3

	# Замедление восстановления при истощении организма.
	recovery_rate -= starvation_level * 0.5

	recovery_rate = clampf(recovery_rate, 0.1, 1.0)

# =============================================================================
# PHYSIOLOGY SNAPSHOT
# =============================================================================

func get_physiology_snapshot() -> Dictionary:
	return {
		"blood_volume_current": blood_volume_current,
		"blood_volume_max": blood_volume_max,
		"heart_rate": heart_rate,
		"heart_rate_rest": heart_rate_rest,
		"blood_pressure_systolic": blood_pressure_systolic,
		"blood_pressure_diastolic": blood_pressure_diastolic,
		"cardiac_output_l_min": cardiac_output_l_min,
		"stroke_volume_ml": stroke_volume_ml,
		"vascular_resistance": vascular_resistance,
		"shock_stage": shock_stage,
		"blood_pressure_systolic_rest": blood_pressure_systolic_rest,
		"blood_pressure_diastolic_rest": blood_pressure_diastolic_rest,
		"spo2_rest": spo2_rest,
		"physical_activity_load": physical_activity_load,
		"spo2": spo2,
		"hemoglobin_g_dl": hemoglobin_g_dl,
		"oxygen_delivery_ml_min": oxygen_delivery_ml_min,
		"oxygen_consumption_ml_min": oxygen_consumption_ml_min,

		"breathing_rate": breathing_rate,
		"respiratory_effort": respiratory_effort,
		"oxygen_debt": oxygen_debt,

		"blood_ph": blood_ph,
		"blood_pco2_mmhg": blood_pco2_mmhg,
		"bicarbonate_mmol_l": bicarbonate_mmol_l,
		"lactate_mmol_l": lactate_mmol_l,

		"body_water_l": body_water_l,
		"sodium_mmol_l": sodium_mmol_l,
		"potassium_mmol_l": potassium_mmol_l,
		"chloride_mmol_l": chloride_mmol_l,
		"hydration_level": hydration_level,

		"blood_glucose_mmol_l": blood_glucose_mmol_l,
		"liver_glycogen_g": liver_glycogen_g,
		"muscle_glycogen_g": muscle_glycogen_g,
		"fat_reserve_g": fat_reserve_g,
		"body_protein_reserve_g": body_protein_reserve_g,
		"amino_acid_pool_g": amino_acid_pool_g,
		"starvation_level": starvation_level,

		"core_temperature": core_temperature,
		"skin_temperature": skin_temperature,
		"arms_temperature": arms_temperature,
		"legs_temperature": legs_temperature,

		"pain": pain,
		"stress_physiological": stress_physiological,
		"stress_psychological": stress_psychological,
		"consciousness_level": consciousness_level,

		"accuracy_modifier": accuracy_modifier,
		"speed_modifier": speed_modifier,
		"panic_chance": panic_chance,
		"recovery_rate": recovery_rate,

		"hand_tremor": hand_tremor,
		"respiratory_recovery": respiratory_recovery,
		"muscle_fatigue": muscle_fatigue,
		"muscle_pain": muscle_pain,
		"breathless": is_breathless(),
		"exhausted": is_exhausted(),
		"exertion_energy_multiplier": get_exertion_energy_multiplier(),
		"stamina_legs_percent": get_stamina_legs_percent(),
		"stamina_arms_percent": get_stamina_arms_percent()
	}

# =============================================================================
# NUTRITION HELPERS
# =============================================================================

func get_vitamin_store(vitamin_id: String) -> float:
	return float(vitamin_stores.get(vitamin_id, 0.0))


func set_vitamin_store(vitamin_id: String, amount: float) -> void:
	if vitamin_stores.has(vitamin_id):
		vitamin_stores[vitamin_id] = maxf(0.0, amount)


func add_vitamin(vitamin_id: String, amount: float) -> void:
	if not vitamin_stores.has(vitamin_id):
		return

	vitamin_stores[vitamin_id] = maxf(
		0.0,
		float(vitamin_stores[vitamin_id]) + amount
	)


func get_mineral_store(mineral_id: String) -> float:
	return float(mineral_stores.get(mineral_id, 0.0))


func set_mineral_store(mineral_id: String, amount: float) -> void:
	if mineral_stores.has(mineral_id):
		mineral_stores[mineral_id] = maxf(0.0, amount)


func add_mineral(mineral_id: String, amount: float) -> void:
	if not mineral_stores.has(mineral_id):
		return

	mineral_stores[mineral_id] = maxf(
		0.0,
		float(mineral_stores[mineral_id]) + amount
	)


func get_water_balance_ratio() -> float:
	return clampf(
		body_water_l / maxf(0.01, body_water_target_l),
		0.0,
		1.5
	)


func get_liver_glycogen_ratio() -> float:
	return clampf(
		liver_glycogen_g / maxf(1.0, liver_glycogen_max_g),
		0.0,
		1.0
	)


func get_muscle_glycogen_ratio() -> float:
	return clampf(
		muscle_glycogen_g / maxf(1.0, muscle_glycogen_max_g),
		0.0,
		1.0
	)


# =============================================================================
# EQUIPMENT
# =============================================================================

func can_equip(item: ItemData, primary_zone: String) -> bool:
	if not (item is ArmorData) and not (item is ClothingData):
		return false

	if not equipped.has(primary_zone):
		return false

	var layer: int = item.clothing_layer
	if layer < 1 or layer > 4:
		return false

	var zones_to_occupy: Array = [primary_zone]

	if item is ArmorData or item is ClothingData:
		zones_to_occupy.append_array(item.additional_zones)

	for zone in zones_to_occupy:
		if not equipped.has(zone):
			return false

		if equipped[zone][layer] != null:
			return false

	if "blocks_slots" in item:
		for block in item.blocks_slots:
			var blocked_zone = block.get("zone", "")
			var blocked_layer = block.get("layer", 0)

			if equipped.has(blocked_zone):
				if blocked_layer >= 1 and blocked_layer <= 4:
					if equipped[blocked_zone][blocked_layer] != null:
						return false

	if layer != 4:
		for zone in zones_to_occupy:
			var outer_item = equipped[zone].get(4, null)

			if outer_item is ArmorData and "blocks_slots" in outer_item:
				for block in outer_item.blocks_slots:
					var blocked_zone = block.get("zone", "")
					var blocked_layer = block.get("layer", 0)

					if blocked_zone == zone and blocked_layer == layer:
						return false

	return true


func equip_item(item: ItemData, primary_zone: String) -> bool:
	if not can_equip(item, primary_zone):
		return false

	var layer: int = item.clothing_layer
	var zones_to_occupy: Array = [primary_zone]

	if item is ArmorData or item is ClothingData:
		zones_to_occupy.append_array(item.additional_zones)

	item.set_meta("equipped_zones", zones_to_occupy)

	for zone in zones_to_occupy:
		equipped[zone][layer] = item

	update_current_weight()
	return true


func unequip_item(zone: String, layer: int) -> void:
	if not equipped.has(zone):
		return

	if layer < 1 or layer > 4:
		return

	var item = equipped[zone][layer]

	if item == null:
		return

	var zones_to_clear: Array = [zone]

	if item.has_meta("equipped_zones"):
		zones_to_clear = item.get_meta("equipped_zones")

	for occupied_zone in zones_to_clear:
		if equipped.has(occupied_zone):
			if equipped[occupied_zone][layer] == item:
				equipped[occupied_zone][layer] = null

	item.remove_meta("equipped_zones")

	update_current_weight()


func equip_weapon(weapon: WeaponData, slot: String) -> bool:
	if weapon == null:
		return false

	if slot == "main":
		if equipped_weapon_main != null:
			return false

		equipped_weapon_main = weapon

	elif slot == "holster":
		if equipped_weapon_holster != null:
			return false

		equipped_weapon_holster = weapon

	else:
		return false

	set_weapon_equipped(weapon, true)

	update_current_weight()
	return true

func get_weapon_runtime_state(
	weapon: WeaponData
) -> WeaponRuntimeState:
	if weapon == null:
		return null

	if weapon.instance_id.is_empty():
		weapon.instance_id = (
			"weapon_%d_%d"
			% [Time.get_ticks_usec(), randi()]
		)

	var weapon_id: String = weapon.instance_id

	var runtime: WeaponRuntimeState = (
		weapon_runtime_states.get(weapon_id, null)
		as WeaponRuntimeState
	)

	if runtime == null:
		runtime = WeaponRuntimeState.new()
		runtime.weapon_data = weapon
		runtime.current_durability = float(
			weapon.current_durability
		)

		# Однократный перенос магазина из старого WeaponData.
		runtime.current_magazine = weapon.current_magazine
		weapon.current_magazine = null

		weapon_runtime_states[weapon_id] = runtime

	else:
		runtime.weapon_data = weapon

	return runtime

func set_weapon_equipped(
	weapon: WeaponData,
	equipped_state: bool
) -> void:
	var runtime := get_weapon_runtime_state(weapon)

	if runtime == null:
		return

	runtime.is_equipped = equipped_state


func remove_weapon_runtime_state(weapon: WeaponData) -> void:
	if weapon == null or weapon.instance_id.is_empty():
		return

	var weapon_id: String = weapon.instance_id

	if weapon_runtime_states.has(weapon_id):
		weapon_runtime_states.erase(weapon_id)

# =============================================================================
# ZONE PROTECTION
# =============================================================================

func get_zone_pc(zone: String) -> int:
	var total_pc: int = 0

	for layer in range(4, 0, -1):
		var item = equipped.get(zone, {}).get(layer, null)

		if item is ArmorData:
			total_pc += item.get_zone_pc(zone)

	return total_pc


func get_zone_dr(zone: String, damage_type: String) -> float:
	var resists: Array = []

	for layer in range(4, 0, -1):
		var item = equipped.get(zone, {}).get(layer, null)

		if item is ArmorData:
			var dr_value = item.get_zone_dr(zone, damage_type)

			if dr_value > 0:
				resists.append(dr_value / 100.0)

		elif item is ClothingData:
			var clothing_resist = item.get(damage_type + "_resist")

			if clothing_resist != null and clothing_resist > 0:
				resists.append(float(clothing_resist) / 100.0)

	return Formulas.calculate_diminishing_resist(resists)


# =============================================================================
# RADIATION
# =============================================================================

func add_radiation(dose_mksv: int) -> void:
	radiation_level = maxi(0, radiation_level + dose_mksv)


func heal_radiation(amount_mksv: int) -> void:
	radiation_level = maxi(0, radiation_level - amount_mksv)


func get_radiation_display() -> String:
	if radiation_level < 1000:
		return str(radiation_level) + " мкЗв"

	elif radiation_level < 1000000:
		return "%.1f мЗв" % (radiation_level / 1000.0)

	return "%.2f Зв" % (radiation_level / 1000000.0)


# =============================================================================
# ENVIRONMENT
# =============================================================================

func update_environment(
	p_time_of_day: String,
	p_weather_type: String,
	p_weather_rank: int
) -> void:
	current_time_of_day = p_time_of_day
	current_weather_type = p_weather_type
	current_weather_rank = p_weather_rank


# =============================================================================
# TAGS
# =============================================================================

func update_tags() -> void:
	tags.clear()

	tags.append("gender_" + gender)

	if trans_status != "":
		var status_tag = trans_status.to_lower()
		status_tag = status_tag.replace(" ", "_")
		status_tag = status_tag.replace("(", "")
		status_tag = status_tag.replace(")", "")
		tags.append("trans_" + status_tag)

	tags.append("orientation_" + orientation)

	if age <= 25:
		tags.append("age_young")
	elif age <= 40:
		tags.append("age_mid")
	else:
		tags.append("age_old")

	for trait_data in traits:
		if trait_data is PerkData:
			tags.append("trait_" + trait_data.perk_id)

	for perk_data in perks:
		if perk_data is PerkData:
			tags.append("perk_" + perk_data.perk_id)


# =============================================================================
# ORGANS
# =============================================================================

func get_organs() -> CharacterOrgans:
	return organs


func init_organs() -> void:
	organs = CharacterOrgans.new()

	var directory = DirAccess.open("res://resources/itemsdata/organs/")

	if directory == null:
		push_warning("PlayerState: organs directory not found.")
		return

	directory.list_dir_begin()

	var file_name = directory.get_next()

	while file_name != "":
		if not directory.current_is_dir() and file_name.ends_with(".tres"):
			var organ_path = "res://resources/itemsdata/organs/" + file_name
			var organ_data = load(organ_path) as OrganData

			if organ_data:
				organs.install_organ(
					organ_data.organ_slot,
					organ_data,
					true
				)

		file_name = directory.get_next()

	directory.list_dir_end()


# =============================================================================
# WOUNDS AND BLEEDING
# =============================================================================

func add_wound(wound: WoundData) -> void:
	if wound == null:
		return

	wounds.append(wound)


func remove_wound(wound: WoundData) -> void:
	wounds.erase(wound)


func get_total_bleed_rate() -> float:
	var total: float = 0.0

	for wound in wounds:
		if wound == null:
			continue

		if wound.is_bleeding():
			total += wound.bleed_rate

	return total


# =============================================================================
# LOCAL PERFUSION AND TOURNIQUETS
# =============================================================================

func set_tourniquet(limb: String, applied: bool) -> void:
	if not tourniquets.has(limb):
		return

	tourniquets[limb] = applied

	if applied:
		local_perfusion[limb] = 0.0


func get_limb_perfusion(limb: String) -> float:
	return clampf(
		float(local_perfusion.get(limb, 1.0)),
		0.0,
		1.0
	)


func get_limb_ischemia_time(limb: String) -> float:
	return float(ischemia_time.get(limb, 0.0))


# =============================================================================
# DEATH
# =============================================================================

func die() -> void:
	if is_dead:
		return

	is_dead = true
	consciousness_level = 0
	is_sprinting = false

func get_stamina_legs_ratio() -> float:
	return clampf(
		stamina_legs / maxf(1.0, max_stamina_legs),
		0.0,
		1.0
	)


func get_stamina_arms_ratio() -> float:
	return clampf(
		stamina_arms / maxf(1.0, max_stamina_arms),
		0.0,
		1.0
	)


# Начальная одышка: игроку пора снизить интенсивность движения.
func is_breathless() -> bool:
	return get_stamina_legs_ratio() <= STAMINA_BREATHLESS_PERCENT / 100.0


# Критическое истощение.
func is_exhausted() -> bool:
	return get_stamina_legs_ratio() <= STAMINA_EXHAUSTION_PERCENT / 100.0


# Дополнительная стоимость активности при истощении.
func get_exertion_energy_multiplier() -> float:
	if is_exhausted():
		return EXHAUSTION_ENERGY_MULTIPLIER

	return 1.0


# Добавление мышечной усталости.
func add_muscle_fatigue(amount: float) -> void:
	if amount <= 0.0:
		return

	muscle_fatigue = clampf(muscle_fatigue + amount, 0.0, 1.0)
	_update_muscle_pain()


# Восстановление мышц.
# recovery_amount — количество восстановления стамины за секунду.
# Мышечная усталость восстанавливается в пять раз медленнее.
func recover_muscle_fatigue(
	delta: float,
	recovery_amount: float
) -> void:
	if delta <= 0.0 or recovery_amount <= 0.0:
		return

	var recovery := recovery_amount * delta
	recovery /= MUSCLE_FATIGUE_RECOVERY_RATIO

	muscle_fatigue = maxf(0.0, muscle_fatigue - recovery)
	_update_muscle_pain()


func _update_muscle_pain() -> void:
	# Заметная мышечная боль появляется при накоплении усталости.
	muscle_pain = clampf(
		(muscle_fatigue - 0.2) * 125.0,
		0.0,
		100.0
	)
