extends Node
class_name WeaponConditionManager

const FAILURE_MISFIRE: String = "misfire"
const FAILURE_FEED: String = "feed_malfunction"
const FAILURE_EJECTION: String = "ejection_malfunction"
const DEFAULT_DURABILITY: float = 100.0


# =============================================================================
# UPDATE
# =============================================================================

func update_weapon(runtime: WeaponRuntimeState, delta: float) -> void:
	if runtime == null or runtime.weapon_data == null or delta <= 0.0:
		return
	_update_cooling(runtime, delta)


# =============================================================================
# SHOT PROCESSING
# =============================================================================

func try_fire(runtime: WeaponRuntimeState) -> bool:
	if runtime == null or runtime.weapon_data == null:
		return false
	if runtime.is_jammed or not runtime.active_failures.is_empty():
		return false

	var profile: WeaponFailureData = runtime.weapon_data.failure_profile
	if profile == null:
		return true

	var chance: float = _get_failure_chance(runtime, profile.misfire_chance)
	if _roll_chance(chance):
		_add_failure(runtime, FAILURE_MISFIRE)
		return false
	return true


func register_successful_shot(runtime: WeaponRuntimeState) -> void:
	if runtime == null or runtime.weapon_data == null:
		return
	var profile: WeaponThermalProfileData = runtime.weapon_data.thermal_profile
	if profile == null or profile.heat_generation <= 0.0 or profile.heat_capacity <= 0.0:
		return
	runtime.current_temperature += profile.heat_generation / profile.heat_capacity


func try_feed(runtime: WeaponRuntimeState) -> bool:
	return _try_mechanical_failure(runtime, FAILURE_FEED)


func try_ejection(runtime: WeaponRuntimeState) -> bool:
	return _try_mechanical_failure(runtime, FAILURE_EJECTION)


func _try_mechanical_failure(runtime: WeaponRuntimeState, failure_id: String) -> bool:
	if runtime == null or runtime.weapon_data == null or runtime.is_jammed:
		return false

	var profile: WeaponFailureData = runtime.weapon_data.failure_profile
	if profile == null:
		return true

	var base_chance: float = 0.0
	match failure_id:
		FAILURE_FEED:
			base_chance = profile.feed_malfunction_chance
		FAILURE_EJECTION:
			base_chance = profile.ejection_malfunction_chance
		_:
			return false

	var chance: float = _get_failure_chance(runtime, base_chance)
	if _roll_chance(chance):
		_add_failure(runtime, failure_id)
		return false
	return true


# =============================================================================
# FAILURE MANAGEMENT
# =============================================================================

func clear_failure(runtime: WeaponRuntimeState, failure_id: String) -> bool:
	if runtime == null or not runtime.active_failures.has(failure_id):
		return false
	runtime.active_failures.erase(failure_id)
	runtime.is_jammed = not runtime.active_failures.is_empty()
	return true


func clear_all_failures(runtime: WeaponRuntimeState) -> void:
	if runtime == null:
		return
	runtime.active_failures.clear()
	runtime.is_jammed = false


func has_failure(runtime: WeaponRuntimeState, failure_id: String) -> bool:
	return runtime != null and runtime.active_failures.has(failure_id)


func can_fire(runtime: WeaponRuntimeState) -> bool:
	if runtime == null or runtime.weapon_data == null:
		return false
	return not runtime.is_jammed and runtime.active_failures.is_empty()


func _add_failure(runtime: WeaponRuntimeState, failure_id: String) -> void:
	if not runtime.active_failures.has(failure_id):
		runtime.active_failures.append(failure_id)
	runtime.is_jammed = true


# =============================================================================
# THERMAL MODEL
# =============================================================================

func _update_cooling(runtime: WeaponRuntimeState, delta: float) -> void:
	var profile: WeaponThermalProfileData = runtime.weapon_data.thermal_profile
	if profile == null or profile.cooling_rate <= 0.0:
		return
	runtime.current_temperature = maxf(
		0.0,
		runtime.current_temperature - profile.cooling_rate * delta
	)


func get_heat_ratio(runtime: WeaponRuntimeState) -> float:
	if runtime == null or runtime.weapon_data == null:
		return 0.0
	var profile: WeaponThermalProfileData = runtime.weapon_data.thermal_profile
	if profile == null or profile.critical_temperature <= 0.0:
		return 0.0
	return maxf(0.0, runtime.current_temperature / profile.critical_temperature)


func get_thermal_level(runtime: WeaponRuntimeState) -> int:
	if runtime == null or runtime.weapon_data == null:
		return 0
	var profile: WeaponThermalProfileData = runtime.weapon_data.thermal_profile
	if profile == null:
		return 0
	var heat_ratio: float = get_heat_ratio(runtime)
	if heat_ratio >= profile.critical_threshold:
		return 3
	if heat_ratio >= profile.danger_threshold:
		return 2
	if heat_ratio >= profile.warning_threshold:
		return 1
	return 0


# =============================================================================
# FAILURE PROBABILITY
# =============================================================================

func _get_failure_chance(runtime: WeaponRuntimeState, base_chance: float) -> float:
	if base_chance <= 0.0:
		return 0.0
	var profile: WeaponFailureData = runtime.weapon_data.failure_profile
	if profile == null:
		return 0.0

	var reliability: float = clampf(profile.reliability, 0.0, 1.0)
	var reliability_multiplier: float = 2.0 - reliability
	var wear_ratio: float = _get_wear_ratio(runtime)
	var wear_multiplier: float = 1.0 + wear_ratio * profile.wear_failure_multiplier
	var heat_ratio: float = get_heat_ratio(runtime)
	var heat_multiplier: float = 1.0 + heat_ratio * profile.heat_failure_multiplier

	return clampf(
		base_chance * reliability_multiplier * wear_multiplier * heat_multiplier,
		0.0,
		1.0
	)


func _get_wear_ratio(runtime: WeaponRuntimeState) -> float:
	return clampf(
		1.0 - runtime.current_durability / DEFAULT_DURABILITY,
		0.0,
		1.0
	)


func _roll_chance(chance: float) -> bool:
	return chance > 0.0 and randf() < clampf(chance, 0.0, 1.0)
