extends Resource
class_name WeaponRankData

# === РАНГ ===
@export var rank: int = 0                       # 0, 1, 2, 3, 4
@export var rank_name: String = ""              # "Металлолом", "Покорёженное", "Поношенное", "Боевое", "Идеальное"

# === МОДИФИКАТОРЫ (относительно 3-го ранга, который считается 100%) ===
@export var damage_multiplier: float = 1.0      # Множитель урона (1.15 для 4 ранга = +15%)
@export var accuracy_bonus_percent: int = 0     # Бонус к точности (добавляется, не умножается)
@export var crit_chance_bonus_percent: int = 0  # Доп. шанс крита (%)
@export var crit_damage_multiplier: float = 1.0 # Множитель крит. урона
@export var ap_cost_modifier: int = 0           # Изменение стоимости ОД (отрицательное = уменьшение)
@export var jam_chance_percent: int = 0         # Шанс осечки/клина (%)
@export var spread_modifier_percent: int = 0    # Модификатор разброса (отрицательное = лучше)
@export var durability_drain_multiplier: float = 1.0 # Множитель расхода прочности при выстреле

# === ТРЕБОВАНИЯ К УЛУЧШЕНИЮ ДО ЭТОГО РАНГА ===
@export var required_repair_skill: int = 0      # Мин. навык Ремонта
@export var required_workbench_type: String = ""# "field_kit", "repair_table", "weapon_bench", "none"
@export var required_components: Dictionary = {} # {"metal": 5, "springs": 2}
@export var upgrade_chance_base: int = 0         # Базовый шанс успеха (%)

# === РАЗБЛОКИРУЕМЫЕ СЛОТЫ ОБВЕСОВ ===
# Массив названий слотов, которые становятся доступны на этом ранге.
# Примеры: "sight", "muzzle", "body", "underbarrel".
# Если массив пуст – на этом ранге слоты не добавляются.
@export var unlocks_attachment_slots: Array[String] = []
