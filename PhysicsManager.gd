extends Node

const DEFAULT_GRAVITY: float = 9.8
const REFERENCE_BODY_MASS_KG: float = 75.0

func calculate_body_physics(state: PlayerState) -> Dictionary:
	if not state:
		return {"total_mass_kg": 75.0, "inertia_mult": 1.0, "jump_mult": 1.0, "overload_speed_mult": 1.0}

	var body_mass: float = state.body_weight_kg
	var gear_mass: float = _get_total_gear_mass(state)
	var total_mass: float = body_mass + gear_mass

	var max_carry: float = maxf(float(state.carry_weight), 10.0)
	var load_ratio: float = gear_mass / max_carry
	var body_ratio: float = body_mass / REFERENCE_BODY_MASS_KG

	var inertia_mult: float = clampf((body_ratio * 0.55 + 0.45) + (load_ratio * 0.65), 0.75, 2.5)
	var jump_mult: float = clampf(1.0 / sqrt(inertia_mult), 0.45, 1.15)
	var overload_speed_mult: float = clampf(1.0 - (load_ratio - 1.0) * 0.5, 0.25, 1.0) if load_ratio > 1.0 else 1.0

	return {
		"total_mass_kg": total_mass,
		"inertia_mult": inertia_mult,
		"jump_mult": jump_mult,
		"overload_speed_mult": overload_speed_mult
	}

func _get_total_gear_mass(state: PlayerState) -> float:
	var total: float = 0.0
	var counted: Array = []
	for zone in state.equipped:
		for layer in state.equipped[zone]:
			var item = state.equipped[zone][layer]
			if item != null and not item in counted:
				counted.append(item)
				if "weight" in item:
					total += float(item.weight)
	if state.equipped_weapon_main and "weight" in state.equipped_weapon_main:
		total += float(state.equipped_weapon_main.weight)
	if state.equipped_weapon_holster and "weight" in state.equipped_weapon_holster:
		total += float(state.equipped_weapon_holster.weight)
	if state.inventory and state.inventory.has_method("get_total_weight"):
		total += float(state.inventory.get_total_weight())
	return total
