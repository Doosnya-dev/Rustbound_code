extends Resource
class_name DebuffData

# === ОСНОВНОЕ ===
@export var debuff_id: String = ""          # Уникальный ключ дебаффа
@export var debuff_name: String = "Название дебафа"
@export_multiline var description: String = "Описание эффекта"
@export var is_permanent: bool = false      # Если true, дебафф не снимается никогда

# === МОДИФИКАТОРЫ SPECIAL (ПЛОСКИЕ, НЕ ПРОЦЕНТЫ) ===
@export var strength_modifier: int = 0
@export var dexterity_modifier: int = 0
@export var endurance_modifier: int = 0
@export var charisma_modifier: int = 0
@export var intelligence_modifier: int = 0
@export var wisdom_modifier: int = 0
@export var luck_modifier: int = 0

# === МОДИФИКАТОРЫ НАВЫКОВ (ПЛОСКИЕ) ===
@export var all_skills_modifier: int = 0   # Универсальный штраф/бонус ко всем навыкам (в процентах)
@export var specific_skill_modifiers: Dictionary = {}  # Для продвинутых

# === ПЕРИОДИЧЕСКИЙ УРОН ===
@export var damage_per_turn: int = 0
@export var damage_type: String = "physical"

# === ДОПОЛНИТЕЛЬНЫЕ МЕХАНИКИ (из лора) ===

@export var action_points_cost_modifier: int = 0
@export var carry_weight_percent_modifier: int = 0
@export var exp_gain_percent_modifier: int = 0

@export var no_medium_heavy_armor: bool = false
@export var no_strength_melee_weapons: bool = false

@export var reaction_always_one: bool = false
@export var stealth_disabled_forever: bool = false
@export var auto_fail_lockpick_if_npc_nearby: bool = false
@export var play_groan_on_stealth_attempt: bool = false

@export var incoming_crit_multiplier: float = 1.0
@export var incoming_melee_damage_percent: int = 0

@export var heart_attack_chance_percent: int = 0
@export var heart_attack_hp_threshold_percent: int = 0

@export var all_food_causes_poison: bool = false
@export var passive_heal_reduction_percent: int = 0

@export var generic_npcs_refuse_dialogue: bool = false
@export var unique_npcs_become_hostile: bool = false

@export var cannot_hack_or_repair: bool = false
@export var fail_intelligence_checks: bool = false
@export var damage_on_read: int = 0
@export var only_moan_in_dialogue: bool = false

@export var map_reset_on_exit: bool = false
@export var quest_notes_fade_hours: int = 0
@export var forget_recipe_chance_percent: int = 0

@export var critical_miss_multiplier: float = 1.0
@export var enemy_crit_chance_multiplier: float = 1.0
@export var instant_death_chance_percent_per_level: float = 0.0

# === НОВЫЕ ПОЛЯ ДЛЯ ВОСПРИЯТИЯ (РЫБИЙ ГЛАЗ) ===
@export var black_and_white_vision: bool = false      # Эффект ч/б экрана
@export var hit_chance_penalty_percent: int = 0       # Штраф к шансу попадания (например -55)
@export var reload_fail_chance_percent: int = 0       # Шанс, что перезарядка не сработает, но ОД потратятся

# === НОВЫЕ ПОЛЯ ДЛЯ СЕНСОРНОЙ ПЕРЕГРУЗКИ ===
@export var perception_organ_damage_chance_percent: int = 0   # Шанс травмы органов восприятия при получении урона
@export var has_tremor: bool = false                           # Постоянный эффект тремор
@export var drop_item_chance_per_cell_percent: int = 0        # Шанс потерять экипированный предмет за каждую пройденную клетку
@export var weapon_explode_chance_percent: int = 0            # Шанс взрыва оружия в руках (ломает оружие, наносит урон)
