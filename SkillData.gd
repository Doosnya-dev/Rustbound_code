extends Resource
class_name SkillData

# =============================================================================
# SKILL DEFINITION
# =============================================================================

var skill_id: String = ""
var display_name: String = ""
var actions: Array = []
var max_effects: Dictionary = {}


static func make(
	p_id: String,
	p_name: String,
	p_actions: Array,
	p_effects: Dictionary
) -> SkillData:
	var data := SkillData.new()
	data.skill_id = p_id
	data.display_name = p_name
	data.actions = p_actions.duplicate()
	data.max_effects = p_effects.duplicate(true)
	return data


# =============================================================================
# XP CURVE: LEVEL 0-100
# XP COST IS THE COST OF THE NEXT LEVEL
# =============================================================================

static func get_xp_for_next_level(level: int) -> int:
	var current_level := clampi(level, 0, 99)

	if current_level <= 9:
		return (current_level + 1) * 100

	if current_level <= 29:
		return 1000

	return int(round(
		1000.0 * (1.0 + (current_level - 27) * 0.1)
	))


static func get_total_xp_for_level(target_level: int) -> int:
	var level := clampi(target_level, 0, 100)
	var total_xp := 0

	for current_level in range(level):
		total_xp += get_xp_for_next_level(current_level)

	return total_xp


# =============================================================================
# WEAPON MASTERY XP
# XP COST FOR EACH SUCCESSIVE LEVEL: 500 / 1500 / 3500 / 7000 / 12000
# =============================================================================

static func get_weapon_mastery_xp_for_next_level(level: int) -> int:
	var costs: Array[int] = [
		500,
		1500,
		3500,
		7000,
		12000
	]

	if level < 0 or level >= costs.size():
		return 0

	return costs[level]


static func get_total_weapon_xp_for_level(target_level: int) -> int:
	var level := clampi(target_level, 0, 5)
	var total_xp := 0

	for current_level in range(level):
		total_xp += get_weapon_mastery_xp_for_next_level(current_level)

	return total_xp


# =============================================================================
# PASSIVE SKILL CATALOG
# Effects are maximum values at level 100.
# All effect values are positive bonus/reduction magnitudes.
# =============================================================================

static func build_catalog() -> Dictionary:
	var catalog: Dictionary = {}

	catalog["strength"] = make(
		"strength",
		"Сила",
		[
			"overloaded_running",
			"throw_objects",
			"carry_bodies",
			"carry_crates"
		],
		{
			"comfortable_weight_bonus": 0.12,
			"throw_strength_bonus": 0.10,
			"front_heavy_weapon_arm_penalty_reduction": 0.08
		}
	)

	catalog["endurance"] = make(
		"endurance",
		"Выносливость",
		[
			"light_sprinting",
			"long_distance_travel",
			"physical_work"
		],
		{
			"leg_stamina_capacity_bonus": 0.15,
			"arm_stamina_capacity_bonus": 0.10,
			"stamina_regeneration_bonus": 0.12,
			"exertion_water_calorie_cost_reduction": 0.08
		}
	)

	catalog["mag_drills"] = make(
		"mag_drills",
		"Набивка магазинов",
		[
			"insert_cartridge",
			"remove_cartridge",
			"magazine_change",
			"magazine_check"
		],
		{
			"magazine_loading_speed_bonus": 0.15,
			"handling_drop_chance_reduction": 0.65
		}
	)

	catalog["melee"] = make(
		"melee",
		"Рукопашный бой",
		[
			"melee_attack",
			"melee_block",
			"melee_parry",
			"melee_chamber"
		],
		{
			"arm_stamina_cost_reduction": 0.10,
			"weapon_ready_speed_bonus": 0.07
		}
	)

	catalog["infected_adaptation"] = make(
		"infected_adaptation",
		"Адаптация к заражённым",
		[
			"infected_melee_encounter",
			"infected_kill",
			"survive_infected_rage",
			"survive_frozen_infected_grab"
		],
		{
			"infected_proximity_tremor_reduction": 0.15,
			"infected_mental_loss_reduction": 0.14,
			"screamer_heart_rate_spike_reduction": 0.10
		}
	)

	catalog["stress_resist"] = make(
		"stress_resist",
		"Хладнокровие",
		[
			"remain_in_darkness",
			"survive_under_fire",
			"survive_blizzard"
		],
		{
			"general_mental_loss_reduction": 0.12,
			"aim_tremor_heart_rate_threshold_bonus": 10.0
		}
	)

	catalog["breath_control"] = make(
		"breath_control",
		"Контроль дыхания",
		[
			"hold_breath_in_ads"
		],
		{
			"breath_hold_duration_bonus": 0.15,
			"post_apnea_breathing_sway_reduction": 0.10
		}
	)

	catalog["immunity"] = make(
		"immunity",
		"Метаболизм и иммунитет",
		[
			"survive_poisoning",
			"survive_radiation_exposure",
			"survive_hypothermia",
			"experience_stimulant_effects"
		],
		{
			"toxin_radiation_clearance_bonus": 0.10,
			"stimulant_side_effect_duration_reduction": 0.08
		}
	)

	catalog["cycling_transport"] = make(
		"cycling_transport",
		"Езда на велосипеде",
		[
			"cycle_on_snow",
			"cycle_on_slush",
			"cycle_on_ice",
			"cycle_with_trailer"
		],
		{
			"pedaling_leg_stamina_cost_reduction": 0.12,
			"slip_fall_resistance_bonus": 0.10
		}
	)

	catalog["cold_resilience"] = make(
		"cold_resilience",
		"Акклиматизация",
		[
			"survive_extreme_cold",
			"survive_blizzard",
			"remain_below_minus_15"
		],
		{
			"body_heat_loss_reduction": 0.10,
			"cold_hand_tremor_onset_delay_bonus": 0.15,
			"frostbite_pneumonia_resistance_bonus": 0.12
		}
	)

	catalog["field_tech"] = make(
		"field_tech",
		"Моторика и брезент",
		[
			"disassemble_weapon",
			"assemble_weapon",
			"disassemble_armor",
			"assemble_armor",
			"clean_weapon",
			"repair_bicycle"
		],
		{
			"tool_work_speed_bonus": 0.15,
			"small_part_failure_chance_reduction": 0.35
		}
	)

	catalog["first_aid"] = make(
		"first_aid",
		"Полевая медицина",
		[
			"bandage_wound",
			"apply_tourniquet",
			"apply_splint",
			"administer_injection"
		],
		{
			"medical_procedure_speed_bonus": 0.15,
			"dressing_slip_chance_reduction": 0.20
		}
	)

	catalog["stealth_tracking"] = make(
		"stealth_tracking",
		"Скрытность движения",
		[
			"crouch_near_enemy",
			"slow_walk_near_enemy"
		],
		{
			"movement_noise_reduction": 0.12
		}
	)

	catalog["excavation"] = make(
		"excavation",
		"Работа лопатой",
		[
			"dig_snow",
			"dig_frozen_ground",
			"excavate_container",
			"clear_debris",
			"dig_shelter"
		],
		{
			"digging_speed_bonus": 0.15,
			"digging_arm_back_stamina_cost_reduction": 0.10
		}
	)

	return catalog


# =============================================================================
# WEAPON MASTERY EFFECTS
# Maximum values at mastery level 5.
# =============================================================================

static func get_weapon_mastery_max_effects() -> Dictionary:
	return {
		"ergonomics_bonus": 7.5,
		"ads_speed_bonus": 0.10,
		"stance_ads_sway_reduction": 0.125,
		"sling_draw_speed_bonus": 0.125,
		"reload_speed_bonus": 0.10,
		"magazine_cartridge_drop_chance_reduction": 0.35,
		"jam_check_fix_speed_bonus": 0.15,
		"vertical_recoil_reduction": 0.075,
		"horizontal_recoil_reduction": 0.06,
		"weapon_balance_stance_penalty_reduction": 0.125
	}
