
extends Resource
class_name WoundData


enum BleedingType {
	NONE,
	MINOR,
	SEVERE
}


@export_group("Wound")
@export var body_zone: String = "torso"
@export var severity: int = 1
@export var type: String = "penetrating"

@export_group("Bleeding")
@export var bleeding_type: BleedingType = BleedingType.NONE
## Кровопотеря в миллилитрах в минуту.
@export_range(0.0, 5000.0, 0.1)
var bleed_rate: float = 0.0

@export var bleeding_active: bool = false
@export var is_bandaged: bool = false
@export var is_treated: bool = false

## Прогресс естественного свёртывания: 0.0–1.0.
@export_range(0.0, 1.0, 0.01)
var clotting_progress: float = 0.0

## Время существования раны.
@export var age_seconds: float = 0.0


const MINOR_BLEED_RATE: float = 2.0
const SEVERE_BLEED_RATE: float = 80.0

const MINOR_CLOTTING_TIME: float = 180.0
const SEVERE_CLOTTING_TIME: float = 900.0


func configure_bleeding(new_type: BleedingType) -> void:
	bleeding_type = new_type
	clotting_progress = 0.0
	is_bandaged = false
	is_treated = false

	match bleeding_type:
		BleedingType.NONE:
			bleed_rate = 0.0
			bleeding_active = false

		BleedingType.MINOR:
			bleed_rate = MINOR_BLEED_RATE
			bleeding_active = true

		BleedingType.SEVERE:
			bleed_rate = SEVERE_BLEED_RATE
			bleeding_active = true


func update_wound(delta: float) -> void:
	if delta <= 0.0:
		return

	age_seconds += delta

	if not bleeding_active or is_bandaged:
		return

	var clotting_time := MINOR_CLOTTING_TIME
	if bleeding_type == BleedingType.SEVERE:
		clotting_time = SEVERE_CLOTTING_TIME

	if is_treated:
		clotting_time *= 0.35

	clotting_progress = minf(
		clotting_progress + delta / clotting_time,
		1.0
	)

	bleed_rate = _get_base_bleed_rate() * (1.0 - clotting_progress)

	if clotting_progress >= 1.0:
		stop_bleeding()


func apply_bandage() -> void:
	is_bandaged = true
	is_treated = true
	stop_bleeding()


func apply_treatment() -> void:
	is_treated = true


func remove_bandage() -> void:
	is_bandaged = false


func stop_bleeding() -> void:
	bleeding_active = false
	bleed_rate = 0.0
	clotting_progress = 1.0


func is_bleeding() -> bool:
	return bleeding_active and not is_bandaged and bleed_rate > 0.0


func _get_base_bleed_rate() -> float:
	match bleeding_type:
		BleedingType.MINOR:
			return MINOR_BLEED_RATE
		BleedingType.SEVERE:
			return SEVERE_BLEED_RATE
		_:
			return 0.0


func get_display_name() -> String:
	match type:
		"penetrating":
			return "Проникающее ранение"
		"laceration":
			return "Рваная рана"
		"cut":
			return "Порез"
		"abrasion":
			return "Ссадина"
		"blunt":
			return "Ушиб"
		_:
			return "Повреждение"
