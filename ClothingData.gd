extends ItemData
class_name ClothingData

# === СЛОТ И СЛОЙ ===
@export var body_zone: String = ""               # Основная зона
@export var clothing_layer: int = 1               # 1, 2 или 3

# === МУЛЬТИЗОННОСТЬ ===
@export var additional_zones: Array[String] = []

# === БЛОКИРОВКИ ===
@export var blocks_slots: Array[Dictionary] = []

# === ХАРАКТЕРИСТИКИ ЗАЩИТЫ (обычно 0, кроме слоя 3) ===
@export var armor_class: int = 0
@export var energy_resist: int = 0
@export var fire_resist: int = 0
@export var toxic_resist: int = 0
@export var radiation_resist: int = 0
@export var electric_resist: int = 0
@export var psychic_resist: int = 0

# === ВЛИЯНИЕ НА ПЕРСОНАЖА ===
@export var dexterity_penalty: int = 0
@export var stealth_penalty: int = 0
@export var movement_ap_penalty: int = 0
@export var heat_resist_mod: int = 0
@export var cold_resist_mod: int = 0
@export var carry_weight_bonus: int = 0
@export var charisma_bonus: int = 0
