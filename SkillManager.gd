
extends Node

# =============================================================================
# SIGNALS
# =============================================================================

signal skill_xp_gained(
	peer_id: int,
	skill_id: String,
	amount: float,
	total_xp: float
)

signal skill_level_changed(
	peer_id: int,
	skill_id: String,
	old_level: int,
	new_level: int
)

signal weapon_mastery_xp_gained(
	peer_id: int,
	group_id: String,
	amount: float,
	total_xp: float
)

signal weapon_mastery_level_changed(
	peer_id: int,
	group_id: String,
	old_level: int,
	new_level: int
)


# =============================================================================
# DATA
# =============================================================================

var skill_catalog: Dictionary = {}
var weapon_mastery_effects: Dictionary = {}


func _ready() -> void:
	skill_catalog = SkillData.build_catalog()
	weapon_mastery_effects = SkillData.get_weapon_mastery_max_effects()


# =============================================================================
# STATE INITIALIZATION
# =============================================================================

func initialize_state(state: PlayerState) -> void:
	if state == null:
		return

	for skill_id in skill_catalog:
		var current_level := clampi(
			int(state.skills.get(skill_id, 0)),
			0,
			100
		)

		if not state.skill_xp.has(skill_id):
			state.skill_xp[skill_id] = float(
				SkillData.get_total_xp_for_level(current_level)
			)

		var total_xp := maxf(
			0.0,
			float(state.skill_xp[skill_id])
		)

		state.skill_xp[skill_id] = total_xp
		state.skills[skill_id] = _get_skill_level_from_xp(total_xp)

	# Preserve all existing weapon groups.
	# Each group has independent XP and mastery level.

	for group_id in state.weapon_mastery.keys():
		var group_level := clampi(
			int(state.weapon_mastery[group_id]),
			0,
			5
		)

		if not state.weapon_mastery_xp.has(group_id):
			state.weapon_mastery_xp[group_id] = float(
				SkillData.get_total_weapon_xp_for_level(group_level)
			)

	for group_id in state.weapon_mastery_xp.keys():
		var total_xp := maxf(
			0.0,
			float(state.weapon_mastery_xp[group_id])
		)

		state.weapon_mastery_xp[group_id] = total_xp
		state.weapon_mastery[group_id] = _get_weapon_level_from_xp(total_xp)


# =============================================================================
# SKILL LEVEL CALCULATION
# =============================================================================

func _get_skill_level_from_xp(total_xp: float) -> int:
	var remaining_xp := maxf(0.0, total_xp)
	var level := 0

	while level < 100:
		var required_xp := SkillData.get_xp_for_next_level(level)

		if remaining_xp < required_xp:
			break

		remaining_xp -= required_xp
		level += 1

	return level


func _get_weapon_level_from_xp(total_xp: float) -> int:
	var remaining_xp := maxf(0.0, total_xp)
	var level := 0

	while level < 5:
		var required_xp := SkillData.get_weapon_mastery_xp_for_next_level(level)

		if remaining_xp < required_xp:
			break

		remaining_xp -= required_xp
		level += 1

	return level


# =============================================================================
# SKILL XP
# =============================================================================

func award_skill_xp(
	state: PlayerState,
	skill_id: String,
	amount: float
) -> bool:
	if state == null or state.is_dead:
		return false

	if not skill_catalog.has(skill_id):
		push_warning("SkillManager: unknown skill: " + skill_id)
		return false

	if amount <= 0.0:
		return false

	initialize_state(state)

	var old_level := int(state.skills.get(skill_id, 0))
	var total_xp := float(state.skill_xp.get(skill_id, 0.0))

	total_xp += amount

	state.skill_xp[skill_id] = total_xp

	var new_level := _get_skill_level_from_xp(total_xp)
	state.skills[skill_id] = new_level

	skill_xp_gained.emit(
		state.peer_id,
		skill_id,
		amount,
		total_xp
	)

	if new_level != old_level:
		skill_level_changed.emit(
			state.peer_id,
			skill_id,
			old_level,
			new_level
		)

	return true


# =============================================================================
# ACTION-BASED XP ROUTING
#
# The gameplay system reports a verified action.
# XP amount is supplied by that gameplay system.
# One action may develop multiple skills.
# =============================================================================

func award_action_xp(
	state: PlayerState,
	action_id: String,
	amount: float
) -> int:
	if state == null or state.is_dead or amount <= 0.0:
		return 0

	initialize_state(state)

	var awarded_count := 0

	for skill_id in skill_catalog:
		var skill_data: SkillData = skill_catalog[skill_id]

		if skill_data.actions.has(action_id):
			if award_skill_xp(state, skill_id, amount):
				awarded_count += 1

	return awarded_count


# =============================================================================
# SKILL QUERIES
# =============================================================================

func get_skill_level(state: PlayerState, skill_id: String) -> int:
	if state == null or not skill_catalog.has(skill_id):
		return 0

	return clampi(
		int(state.skills.get(skill_id, 0)),
		0,
		100
	)


func get_skill_total_xp(state: PlayerState, skill_id: String) -> float:
	if state == null or not skill_catalog.has(skill_id):
		return 0.0

	return maxf(
		0.0,
		float(state.skill_xp.get(skill_id, 0.0))
	)


func get_skill_progress(state: PlayerState, skill_id: String) -> Dictionary:
	if state == null or not skill_catalog.has(skill_id):
		return {}

	var level := get_skill_level(state, skill_id)
	var total_xp := get_skill_total_xp(state, skill_id)

	if level >= 100:
		return {
			"level": 100,
			"total_xp": total_xp,
			"current_level_xp": 0.0,
			"required_xp": 0,
			"progress": 1.0,
			"is_max_level": true
		}

	var xp_before_level := float(
		SkillData.get_total_xp_for_level(level)
	)

	var current_level_xp := maxf(0.0, total_xp - xp_before_level)
	var required_xp := SkillData.get_xp_for_next_level(level)

	return {
		"level": level,
		"total_xp": total_xp,
		"current_level_xp": current_level_xp,
		"required_xp": required_xp,
		"progress": clampf(
			current_level_xp / float(required_xp),
			0.0,
			1.0
		),
		"is_max_level": false
	}


func get_skill_effect(
	state: PlayerState,
	skill_id: String,
	effect_id: String
) -> float:
	if state == null or not skill_catalog.has(skill_id):
		return 0.0

	var skill_data: SkillData = skill_catalog[skill_id]

	if not skill_data.max_effects.has(effect_id):
		return 0.0

	var level := get_skill_level(state, skill_id)
	var max_effect := float(skill_data.max_effects[effect_id])

	return max_effect * (float(level) / 100.0)


func get_skill_effects(
	state: PlayerState,
	skill_id: String
) -> Dictionary:
	if state == null or not skill_catalog.has(skill_id):
		return {}

	var skill_data: SkillData = skill_catalog[skill_id]
	var level := get_skill_level(state, skill_id)
	var multiplier := float(level) / 100.0

	var result: Dictionary = {}

	for effect_id in skill_data.max_effects:
		result[effect_id] = (
			float(skill_data.max_effects[effect_id]) * multiplier
		)

	return result


# =============================================================================
# WEAPON MASTERY XP
# =============================================================================

func award_weapon_mastery_xp(
	state: PlayerState,
	group_id: String,
	amount: float
) -> bool:
	if state == null or state.is_dead:
		return false

	if group_id.is_empty() or amount <= 0.0:
		return false

	initialize_state(state)

	var old_level := int(state.weapon_mastery.get(group_id, 0))
	var total_xp := float(state.weapon_mastery_xp.get(group_id, 0.0))

	total_xp += amount

	state.weapon_mastery_xp[group_id] = total_xp

	var new_level := _get_weapon_level_from_xp(total_xp)
	state.weapon_mastery[group_id] = new_level

	weapon_mastery_xp_gained.emit(
		state.peer_id,
		group_id,
		amount,
		total_xp
	)

	if new_level != old_level:
		weapon_mastery_level_changed.emit(
			state.peer_id,
			group_id,
			old_level,
			new_level
		)

	return true


# =============================================================================
# WEAPON MASTERY QUERIES
# =============================================================================

func get_weapon_mastery_level(
	state: PlayerState,
	group_id: String
) -> int:
	if state == null:
		return 0

	return clampi(
		int(state.weapon_mastery.get(group_id, 0)),
		0,
		5
	)


func get_weapon_mastery_total_xp(
	state: PlayerState,
	group_id: String
) -> float:
	if state == null:
		return 0.0

	return maxf(
		0.0,
		float(state.weapon_mastery_xp.get(group_id, 0.0))
	)


func get_weapon_mastery_progress(
	state: PlayerState,
	group_id: String
) -> Dictionary:
	if state == null:
		return {}

	var level := get_weapon_mastery_level(state, group_id)
	var total_xp := get_weapon_mastery_total_xp(state, group_id)

	if level >= 5:
		return {
			"level": 5,
			"total_xp": total_xp,
			"current_level_xp": 0.0,
			"required_xp": 0,
			"progress": 1.0,
			"is_max_level": true
		}

	var xp_before_level := float(
		SkillData.get_total_weapon_xp_for_level(level)
	)

	var current_level_xp := maxf(0.0, total_xp - xp_before_level)
	var required_xp := SkillData.get_weapon_mastery_xp_for_next_level(level)

	return {
		"level": level,
		"total_xp": total_xp,
		"current_level_xp": current_level_xp,
		"required_xp": required_xp,
		"progress": clampf(
			current_level_xp / float(required_xp),
			0.0,
			1.0
		),
		"is_max_level": false
	}


func get_weapon_mastery_effect(
	state: PlayerState,
	group_id: String,
	effect_id: String
) -> float:
	if state == null or not weapon_mastery_effects.has(effect_id):
		return 0.0

	var level := get_weapon_mastery_level(state, group_id)
	var max_effect := float(weapon_mastery_effects[effect_id])

	return max_effect * (float(level) / 5.0)


func get_weapon_mastery_effects(
	state: PlayerState,
	group_id: String
) -> Dictionary:
	if state == null:
		return {}

	var level := get_weapon_mastery_level(state, group_id)
	var multiplier := float(level) / 5.0

	var result: Dictionary = {}

	for effect_id in weapon_mastery_effects:
		result[effect_id] = (
			float(weapon_mastery_effects[effect_id]) * multiplier
		)

	return result
