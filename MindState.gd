
extends Resource
class_name MindState

# =============================================================================
# СОЗНАНИЕ
# =============================================================================

# 100 — нормальное сознание.
# 0 — отсутствие сознательной реакции.
# Промежуточные значения отражают степень нарушения сознания.
var consciousness_level: float = 100.0

# =============================================================================
# ЧУВСТВИТЕЛЬНОСТЬ И АДАПТАЦИЯ
# =============================================================================

# Каждая категория хранит накопленный опыт и текущую чувствительность.
# exposure растёт от пережитого опыта.
# sensitivity постепенно снижается при повторении знакомых событий.

var sensitivity: Dictionary = {
	"infected": {
		"exposure": 0.0,
		"sensitivity": 100.0
	},
	"violence": {
		"exposure": 0.0,
		"sensitivity": 100.0
	},
	"death": {
		"exposure": 0.0,
		"sensitivity": 100.0
	},
	"blood": {
		"exposure": 0.0,
		"sensitivity": 70.0
	},
	"pain": {
		"exposure": 0.0,
		"sensitivity": 60.0
	},
	"threat": {
		"exposure": 0.0,
		"sensitivity": 100.0
	},
	"isolation": {
		"exposure": 0.0,
		"sensitivity": 50.0
	},
	"loss": {
		"exposure": 0.0,
		"sensitivity": 100.0
	},
	"betrayal": {
		"exposure": 0.0,
		"sensitivity": 100.0
	}
}


# =============================================================================
# ТЕКУЩЕЕ ПСИХИЧЕСКОЕ СОСТОЯНИЕ
# =============================================================================

var state: Dictionary = {
	"stress_physiological": 0.0,
	"stress_psychological": 0.0,

	"exhaustion": {
		"physical": 0.0,
		"nervous": 0.0
	},

	"trauma": 0.0,

	# Временные эффекты веществ и других воздействий.
	# { type, intensity, duration, origin }
	"active_effects": [],

	"disorders": []
}


# =============================================================================
# АДАПТАЦИЯ
# =============================================================================

func register_exposure(
	category: String,
	exposure_amount: float = 1.0
) -> void:
	if category.is_empty() or exposure_amount <= 0.0:
		return

	var entry: Dictionary = sensitivity.get(category, {
		"exposure": 0.0,
		"sensitivity": 100.0
	}).duplicate()

	var exposure := maxf(
		0.0,
		float(entry.get("exposure", 0.0)) + exposure_amount
	)

	# Нелинейная адаптация:
	# первые столкновения сильнее меняют чувствительность,
	# последующие дают всё меньший эффект.
	var adaptation := 1.0 - exp(-exposure / 20.0)

	var current_sensitivity := lerpf(
		100.0,
		15.0,
		adaptation
	)

	entry["exposure"] = exposure
	entry["sensitivity"] = clampf(
		current_sensitivity,
		15.0,
		100.0
	)

	sensitivity[category] = entry


func get_sensitivity(category: String) -> float:
	var entry = sensitivity.get(category, null)

	if entry is Dictionary:
		return clampf(
			float(entry.get("sensitivity", 100.0)),
			0.0,
			100.0
		)

	# Поддержка старого формата, если где-то остались числовые значения.
	if entry != null:
		return clampf(float(entry), 0.0, 100.0)

	return 100.0


func get_exposure(category: String) -> float:
	var entry = sensitivity.get(category, null)

	if entry is Dictionary:
		return maxf(0.0, float(entry.get("exposure", 0.0)))

	return 0.0


func get_all_sensitivities() -> Dictionary:
	var result := {}

	for category in sensitivity:
		result[category] = get_sensitivity(category)

	return result


# =============================================================================
# ВРЕМЕННЫЕ ЭФФЕКТЫ
# =============================================================================

func add_effect(
	effect_type: String,
	intensity: float,
	duration_minutes: float,
	origin: String = ""
) -> void:
	if effect_type.is_empty() or duration_minutes <= 0.0:
		return

	state["active_effects"].append({
		"type": effect_type,
		"intensity": clampf(intensity, 0.0, 1.0),
		"duration": duration_minutes,
		"origin": origin
	})


func remove_expired_effects() -> void:
	var effects: Array = state.get("active_effects", [])

	effects = effects.filter(
		func(effect):
			return (
				effect is Dictionary
				and float(effect.get("duration", 0.0)) > 0.0
			)
	)

	state["active_effects"] = effects


func get_active_effects() -> Array:
	return state.get("active_effects", []).duplicate()


# =============================================================================
# КОГНИТИВНЫЕ МОДИФИКАТОРЫ
# =============================================================================

func get_cognitive_modifiers() -> Dictionary:
	var exhaustion: Dictionary = state.get("exhaustion", {})

	var nervous := clampf(
		float(exhaustion.get("nervous", 0.0)),
		0.0,
		10000.0
	)

	var stress := clampf(
		float(state.get("stress_psychological", 0.0)),
		0.0,
		100.0
	)

	var nervous_ratio := nervous / 10000.0

	var consciousness_impairment := (
		get_consciousness_impairment()
	)

	return {
		"accuracy": -int(round(
			nervous_ratio * 20.0
			+ stress * 0.10
			+ consciousness_impairment * 30.0
		)),
		"attention": -int(round(
			nervous_ratio * 25.0
			+ stress * 0.25
			+ consciousness_impairment * 60.0
		)),
		"self_control": -int(round(
			nervous_ratio * 25.0
			+ stress * 0.20
			+ consciousness_impairment * 50.0
		))
	}


# =============================================================================
# СОВМЕСТИМОСТЬ И ИНИЦИАЛИЗАЦИЯ
# =============================================================================

func initialize() -> void:
	for category in sensitivity.keys():
		var entry = sensitivity[category]

		if entry is Dictionary:
			entry["exposure"] = maxf(
				0.0,
				float(entry.get("exposure", 0.0))
			)
			entry["sensitivity"] = clampf(
				float(entry.get("sensitivity", 100.0)),
				0.0,
				100.0
			)
		else:
			# Перевод старого числового формата в новый.
			sensitivity[category] = {
				"exposure": 0.0,
				"sensitivity": clampf(float(entry), 0.0, 100.0)
			}

	var exhaustion: Dictionary = state.get("exhaustion", {})

	exhaustion["physical"] = clampf(
		float(exhaustion.get("physical", 0.0)),
		0.0,
		10000.0
	)

	exhaustion["nervous"] = clampf(
		float(exhaustion.get("nervous", 0.0)),
		0.0,
		10000.0
	)

	state["exhaustion"] = exhaustion
	state["stress_physiological"] = clampf(
		float(state.get("stress_physiological", 0.0)),
		0.0,
		100.0
	)
	state["stress_psychological"] = clampf(
		float(state.get("stress_psychological", 0.0)),
		0.0,
		100.0
	)
	state["trauma"] = clampf(
		float(state.get("trauma", 0.0)),
		0.0,
		100.0
	)

	if not state.get("active_effects", []) is Array:
		state["active_effects"] = []

	if not state.get("disorders", []) is Array:
		state["disorders"] = []

	consciousness_level = clampf(
		consciousness_level,
		0.0,
		100.0
	)

# =============================================================================
# СОЗНАНИЕ
# =============================================================================

func set_consciousness_level(value: float) -> void:
	consciousness_level = clampf(value, 0.0, 100.0)


func is_unconscious() -> bool:
	return consciousness_level <= 10.0


func get_consciousness_impairment() -> float:
	return 1.0 - consciousness_level / 100.0
