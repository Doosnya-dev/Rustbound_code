class_name ArchetypeData
extends Resource

# ------------------------------------------------------------
# ОСНОВНАЯ ИНФОРМАЦИЯ
# ------------------------------------------------------------
@export var archetype_id: String = ""          # "raider_melee", "ss_heavy"
@export var display_name: String = ""          # "Бандит", "Тяжёлый штурмовик СС"
@export_multiline var description: String = ""

# ------------------------------------------------------------
# ТЕГИ ФРАКЦИЙ (с кем ассоциирован этот архетип)
# ------------------------------------------------------------
@export var faction_tags: Array[String] = []   # ["ss"], ["raiders_wild", "ash_clans"]

# ------------------------------------------------------------
# БОЕВЫЕ ПРЕДПОЧТЕНИЯ (для фильтрации оружия)
# ------------------------------------------------------------
@export var preferred_weapon_types: Array[String] = []   # ["rifles", "heavy_weapons"]
@export var preferred_armor_weight: Array[String] = []   # ["heavy"], ["light"]

# ------------------------------------------------------------
# БАЗОВЫЕ ХАРАКТЕРИСТИКИ (умножаются на ранг локации)
# ------------------------------------------------------------
@export var base_max_hp: int = 50
@export var base_armor: int = 0
@export var base_speed: int = 3
@export var base_strength: int = 5
@export var base_perception: int = 5
@export var base_endurance: int = 5
@export var base_charisma: int = 5
@export var base_intelligence: int = 5
@export var base_wisdom: int = 5
@export var base_luck: int = 5

# ------------------------------------------------------------
# ПОВЕДЕНИЕ
# ------------------------------------------------------------
@export var is_aggressive: bool = true
@export var prefer_range: bool = false         # Любит держать дистанцию
@export var can_use_grenades: bool = false     # Может кидать гранаты
@export var can_use_medkits: bool = false      # Может лечиться во время боя

# ------------------------------------------------------------
# НАВЫКИ (множители к базовым значениям от ранга)
# ------------------------------------------------------------
@export var skill_mult_melee: float = 1.0
@export var skill_mult_rifles: float = 1.0
@export var skill_mult_smg: float = 1.0
@export var skill_mult_shotguns: float = 1.0
@export var skill_mult_heavy: float = 1.0
@export var skill_mult_energy: float = 1.0
@export var skill_mult_medicine: float = 1.0

# ------------------------------------------------------------
# ШАНСЫ НА ДОПОЛНИТЕЛЬНОЕ СНАРЯЖЕНИЕ
# ------------------------------------------------------------
@export var extra_mag_chance: float = 0.3       # Шанс на дополнительный магазин
@export var mod_chance: float = 0.1             # Шанс на обвес
@export var grenade_chance: float = 0.0
@export var medkit_chance: float = 0.0
