class_name NpcStatsConfig
extends Resource

# ------------------------------------------------------------
# РАСЧЁТ УРОВНЯ
# ------------------------------------------------------------
@export var base_level: int = 1
@export var level_per_rank: int = 5

# ------------------------------------------------------------
# БАЗОВЫЕ АТРИБУТЫ (SPECIAL) – для 1-го ранга
# ------------------------------------------------------------
@export var base_strength: int = 5
@export var base_dexterity: int = 5
@export var base_endurance: int = 5
@export var base_perception: int = 5
@export var base_charisma: int = 5
@export var base_intelligence: int = 5
@export var base_wisdom: int = 5
@export var base_luck: int = 5

# ------------------------------------------------------------
# БОНУСЫ К АТРИБУТАМ ЗА РАНГ
# ------------------------------------------------------------
@export var bonus_strength_per_rank: int = 1
@export var bonus_dexterity_per_rank: int = 1
@export var bonus_endurance_per_rank: int = 1
@export var bonus_perception_per_rank: int = 1
@export var bonus_charisma_per_rank: int = 0
@export var bonus_intelligence_per_rank: int = 0
@export var bonus_wisdom_per_rank: int = 0
@export var bonus_luck_per_rank: int = 0

# ------------------------------------------------------------
# НАВЫКИ (БАЗОВЫЕ ЗНАЧЕНИЯ ДЛЯ 1-ГО РАНГА)
# ------------------------------------------------------------
@export var base_skill_explosives: int = 10
@export var base_skill_heavy_weapons: int = 20
@export var base_skill_marksman: int = 30
@export var base_skill_melee: int = 30
@export var base_skill_pistols: int = 30
@export var base_skill_rifles: int = 30
@export var base_skill_shotguns: int = 30
@export var base_skill_smg: int = 30
@export var base_skill_throwing: int = 15
@export var base_skill_unarmed: int = 20

# ------------------------------------------------------------
# БОНУСЫ К НАВЫКАМ ЗА РАНГ
# ------------------------------------------------------------
@export var bonus_skill_per_rank: int = 10

# ------------------------------------------------------------
# ПЕРКИ (ШАНСЫ ПОЛУЧЕНИЯ)
# ------------------------------------------------------------
@export var perk_chance: float = 0.3
@export var available_perks: Array[String] = []

# ------------------------------------------------------------
# ОСОБЕННОСТИ (TRAITS) – ШАНС ПОЛУЧЕНИЯ
# ------------------------------------------------------------
@export var trait_chance: float = 0.1
@export var available_traits: Array[String] = []

# ------------------------------------------------------------
# ДИАПАЗОНЫ АТРИБУТОВ (min / max)
# ------------------------------------------------------------
@export var strength_min: int = 8
@export var strength_max: int = 20
@export var dexterity_min: int = 8
@export var dexterity_max: int = 20
@export var endurance_min: int = 8
@export var endurance_max: int = 20
@export var perception_min: int = 8
@export var perception_max: int = 20
@export var charisma_min: int = 8
@export var charisma_max: int = 20
@export var intelligence_min: int = 8
@export var intelligence_max: int = 20
@export var wisdom_min: int = 8
@export var wisdom_max: int = 20
@export var luck_min: int = 8
@export var luck_max: int = 20

# ------------------------------------------------------------
# ДИАПАЗОНЫ НАВЫКОВ
# ------------------------------------------------------------
@export var skill_explosives_min: int = 0
@export var skill_explosives_max: int = 100
@export var skill_heavy_weapons_min: int = 0
@export var skill_heavy_weapons_max: int = 100
@export var skill_marksman_min: int = 0
@export var skill_marksman_max: int = 100
@export var skill_melee_min: int = 0
@export var skill_melee_max: int = 100
@export var skill_pistols_min: int = 0
@export var skill_pistols_max: int = 100
@export var skill_rifles_min: int = 0
@export var skill_rifles_max: int = 100
@export var skill_shotguns_min: int = 0
@export var skill_shotguns_max: int = 100
@export var skill_smg_min: int = 0
@export var skill_smg_max: int = 100
@export var skill_throwing_min: int = 0
@export var skill_throwing_max: int = 100
@export var skill_unarmed_min: int = 0
@export var skill_unarmed_max: int = 100

# ------------------------------------------------------------
# ПРИОРИТЕТНОЕ СНАРЯЖЕНИЕ
# ------------------------------------------------------------
@export var priority_gear_ids: Array[String] = []
@export var priority_gear_multiplier: float = 3.0
