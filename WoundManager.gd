
extends RefCounted
class_name WoundManager


signal wound_created(wound: WoundData)
signal wound_updated(wound: WoundData)
signal wound_removed(wound: WoundData)


const MINOR_BLEED_RATE_THRESHOLD: float = 20.0


# --------------------------------------------------
# СОЗДАНИЕ РАН
# --------------------------------------------------

func create_wound(
	state: PlayerState,
	body_zone: String,
	wound_type: String = "penetrating",
	severity: int = 1,
	initial_bleed_rate: float = 0.0
) -> Dictionary:

	if state == null:
		return _error("PlayerState is null.")

	if state.is_dead:
		return _error("Actor is dead.")

	if not _valid_number(initial_bleed_rate):
		return _error("Invalid initial bleed rate.")

	if initial_bleed_rate < 0.0:
		return _error("Initial bleed rate cannot be negative.")

	var wound := WoundData.new()

	wound.body_zone = body_zone
	wound.type = wound_type
	wound.severity = maxi(1, severity)

	var bleeding_type: int = WoundData.BleedingType.NONE

	if initial_bleed_rate > 0.0:
		if initial_bleed_rate < MINOR_BLEED_RATE_THRESHOLD:
			bleeding_type = WoundData.BleedingType.MINOR
		else:
			bleeding_type = WoundData.BleedingType.SEVERE

	wound.configure_bleeding(bleeding_type)

	state.add_wound(wound)

	wound_created.emit(wound)

	return {
		"success": true,
		"wound": wound
	}


# Создание раны непосредственно из impact.
# Используется DamageManager.

func create_wound_from_impact(
	state: PlayerState,
	impact: Dictionary
) -> Dictionary:

	var body_zone: String = str(
		impact.get("body_zone", "torso")
	)

	var wound_type: String = str(
		impact.get("wound_type", "penetrating")
	)

	var severity: int = int(
		impact.get("wound_severity", 1)
	)

	var bleed_rate: float = float(
		impact.get("bleed_rate", 0.0)
	)

	return create_wound(
		state,
		body_zone,
		wound_type,
		severity,
		bleed_rate
	)


# --------------------------------------------------
# ПЕРЕВЯЗКА
# --------------------------------------------------

func apply_bandage(
	state: PlayerState,
	wound: WoundData
) -> Dictionary:

	var validation := _validate_wound(state, wound)

	if not validation["success"]:
		return validation

	wound.apply_bandage()

	wound_updated.emit(wound)

	return {
		"success": true,
		"wound": wound,
		"bleeding_stopped": true
	}


# --------------------------------------------------
# МЕДИЦИНСКАЯ ОБРАБОТКА
# --------------------------------------------------

func apply_treatment(
	state: PlayerState,
	wound: WoundData
) -> Dictionary:

	var validation := _validate_wound(state, wound)

	if not validation["success"]:
		return validation

	wound.apply_treatment()

	wound_updated.emit(wound)

	return {
		"success": true,
		"wound": wound,
		"treated": true
	}


# --------------------------------------------------
# СНЯТИЕ ПОВЯЗКИ
# --------------------------------------------------

func remove_bandage(
	state: PlayerState,
	wound: WoundData
) -> Dictionary:

	var validation := _validate_wound(state, wound)

	if not validation["success"]:
		return validation

	wound.remove_bandage()

	wound_updated.emit(wound)

	return {
		"success": true,
		"wound": wound,
		"bandage_removed": true
	}


# --------------------------------------------------
# ОСТАНОВКА КРОВОТЕЧЕНИЯ
# --------------------------------------------------

func stop_bleeding(
	state: PlayerState,
	wound: WoundData
) -> Dictionary:

	var validation := _validate_wound(state, wound)

	if not validation["success"]:
		return validation

	wound.stop_bleeding()

	wound_updated.emit(wound)

	return {
		"success": true,
		"wound": wound,
		"bleeding_stopped": true
	}


# --------------------------------------------------
# УДАЛЕНИЕ РАНЫ ИЗ СОСТОЯНИЯ
# --------------------------------------------------

func remove_wound(
	state: PlayerState,
	wound: WoundData
) -> Dictionary:

	var validation := _validate_wound(state, wound)

	if not validation["success"]:
		return validation

	state.remove_wound(wound)

	wound_removed.emit(wound)

	return {
		"success": true,
		"wound": wound,
		"removed": true
	}


# --------------------------------------------------
# ПОЛУЧЕНИЕ РАН ПО ЗОНЕ
# --------------------------------------------------

func get_wounds_in_zone(
	state: PlayerState,
	body_zone: String
) -> Array[WoundData]:

	var result: Array[WoundData] = []

	if state == null:
		return result

	for wound in state.wounds:
		if wound == null:
			continue

		if wound.body_zone == body_zone:
			result.append(wound)

	return result


# --------------------------------------------------
# ПРОВЕРКА РАНЫ
# --------------------------------------------------

func has_wound(
	state: PlayerState,
	wound: WoundData
) -> bool:

	if state == null or wound == null:
		return false

	return state.wounds.has(wound)


func _validate_wound(
	state: PlayerState,
	wound: WoundData
) -> Dictionary:

	if state == null:
		return _error("PlayerState is null.")

	if wound == null:
		return _error("WoundData is null.")

	if not state.wounds.has(wound):
		return _error("Wound does not belong to this actor.")

	return {
		"success": true
	}


# --------------------------------------------------
# ВАЛИДАЦИЯ
# --------------------------------------------------

static func _valid_number(value: float) -> bool:
	return is_finite(value)


static func _error(message: String) -> Dictionary:
	return {
		"success": false,
		"error": message
	}
