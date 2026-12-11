extends Resource
class_name RaceData

# === БАЗОВАЯ ИНФОРМАЦИЯ ===
@export var race_id: String = ""            # Уникальный ключ расы (gecko, shark, dragon, ...)
@export var race_name: String = "Название расы"
@export_multiline var description: String = "Описание расы для игрока"
@export_multiline var short_description: String = ""  # Краткое описание для подсказок

# === РАЗБЛОКИРОВКА ===
@export var is_unlockable: bool = false     # Если true, раса изначально недоступна в редакторе персонажа
@export var unlock_condition_id: String = "" # Идентификатор условия (например, "met_all_rare_npcs")

# === БАЗОВАЯ ФИЗИОЛОГИЯ ===
@export var base_blood_volume: float = 5.0            # литров
@export var base_heart_rate: int = 70                 # уд/мин
@export var base_blood_pressure_systolic: int = 120   # мм рт. ст.
@export var base_blood_pressure_diastolic: int = 80   # мм рт. ст.
@export var max_safe_heart_rate: int = 180            # порог тахикардии
@export var metabolism_rate: float = 1.0              # множитель расхода калорий/воды
@export var hypoxia_resistance: int = 0               # % устойчивости к гипоксии
@export var pain_resistance: int = 0                  # % снижения боли
@export var vision_features: Array[String] = []       # ["night_vision", "thermal", ...]
@export var body_features: Array[String] = []         # ["gills", "wings", ...]

# === БОНУСЫ К ХАРАКТЕРИСТИКАМ ===
@export var heat_resistance: int = 0          # +% устойчивость к жаре
@export var heat_stroke_delay: int = 0        # + ходов до теплового удара
@export var no_heat_thirst_penalty: bool = false  # игнор штрафа к жажде от жары
@export var cold_resistance: int = 0          # +% устойчивость к холоду
@export var radiation_resistance: int = 0     # +% устойчивость к радиации
@export var toxin_resistance: int = 0         # +% устойчивость к ядам
@export var storm_resistance: int = 0         # +% устойчивость к бурям (песчаным/радио)
@export var negative_effect_resistance: int = 0 # +% к скорости спадания негативных эффектов
@export var damage_resistance: int = 0        # +% устойчивость ко всем типам урона

# === БОЕВЫЕ И ДЕЙСТВИЯ ===
@export var action_points_bonus_snow: int = 0     # +ОД в снежных регионах
@export var action_points_bonus_desert: int = 0   # +ОД в пустыне
@export var unarmed_bonus: int = 0                # + к навыку "Бой без оружия"
@export var health_regen_day_percent: int = 0     # +% к регенерации здоровья днём (при комфортной температуре)

# === БОНУСЫ К НАВЫКАМ ===
@export var persuasion_bonus: int = 0
@export var barter_bonus: int = 0
@export var lockpick_bonus: int = 0
@export var stealth_bonus: int = 0
@export var intimidation_bonus: int = 0
@export var crafting_bonus: int = 0
@export var light_step_bonus: int = 0
@export var reaction_bonus: int = 0
@export var theft_bonus: int = 0
@export var nimble_fingers_bonus: int = 0

# === СОЦИАЛЬНЫЕ БОНУСЫ ===
@export var same_race_attraction: int = 0        # + к сексуальности со своей расой
@export var mutant_attraction: int = 0           # + к сексуальности с мутантами

# === ОСОБЫЕ ФЛАГИ ===
@export var cannot_use_bloodpack: bool = false   # не может лечиться пакетами крови
@export var fire_damage_taken_percent: int = 0   # +% получаемого урона от огня
@export var hp_on_melee_kill: int = 0            # +ОЗ при убийстве в ближнем бою
@export var dodge_chance_percent: int = 0        # +шанс избежать урона
@export var no_critiсal_damage: bool = false   # Полностью отключает критический урон

# === ДОПОЛНИТЕЛЬНЫЕ ПОЛЯ ДЛЯ НОВЫХ РАС ===
@export var max_health_percent: int = 0
@export var health_regen_night_penalty_percent: int = 0   # Штраф к регенерации ночью (%)
@export var unarmed_bonus_percent: int = 0                # Бонус к навыку боя без оружия (%)
@export var special_fetish_chance_percent: int = 0        # Шанс фетиша у NPC (+15 сексуальности)
@export var hit_chance_night_bonus_percent: int = 0       # Бонус к попаданию ночью (%)
@export var no_darkness_penalty: bool = false             # Темнота не влияет на меткость
@export var cannot_use_medicine: bool = false             # Запрет на использование медицины
@export var can_craft_acid_pack: bool = false             # Возможность крафта кислотного пакета
@export var melee_reflect_damage_multiplier: float = 1.0  # Множитель отражённого урона в ближнем бою
@export var reflect_damage_type: String = "physical"      # Тип отражённого урона (toxic)

# =============================================================================
# ТЕЛО
# =============================================================================
@export var height_min_cm: int = 160
@export var height_max_cm: int = 190
@export var weight_min_kg: float = 45.0
@export var weight_ideal_kg: float = 75.0
@export var weight_max_kg: float = 120.0

# =============================================================================
# ЕСТЕСТВЕННАЯ БРОНЯ
# =============================================================================
# pc по зонам (0-9). Обычно 0, но у мутантов/танков выше.
@export var natural_pc: Dictionary = {
	"head": 0, "thorax": 0, "stomach": 0,
	"left_arm": 0, "right_arm": 0,
	"left_leg": 0, "right_leg": 0, "tail": 0
}
# dr по зонам: { zone: { damage_type: percent } }
@export var natural_dr: Dictionary = {}
