extends ItemData
class_name ConsumableData

# === ТИП ===
@export var consumable_type: String = ""        # food, drink, chem, medicine, poison

# === НАСЫЩЕНИЕ И ЖАЖДА ===
@export var calories: int = 0                   # Восполняет сытость (ккал)
@export var hydration: int = 0                  # Восполняет жажду (мл)

# === ЭФФЕКТЫ ПРИ ИСПОЛЬЗОВАНИИ ===
@export var heal_hp: int = 0                    # Мгновенное лечение
@export var heal_hp_percent: int = 0            # % от макс. HP
@export var heal_over_time: int = 0             # Лечение за ход (если duration_turns > 0)
@export var duration_turns: int = 0             # Длительность эффекта (0 = мгновенный)

# === ВРЕМЕННЫЕ БАФФЫ/ДЕБАФФЫ (к атрибутам) ===
@export var strength_mod: int = 0
@export var dexterity_mod: int = 0
@export var endurance_mod: int = 0
@export var perception_mod: int = 0
@export var charisma_mod: int = 0
@export var intelligence_mod: int = 0
@export var wisdom_mod: int = 0
@export var luck_mod: int = 0
@export var ap_mod: int = 0                     # Бонус к ОД
@export var radiation_dose: int = 0             # Добавляет радиации
@export var radiation_heal: int = 0             # Убирает радиацию

# === РИСКИ ===
@export var addiction_chance: int = 0           # Шанс привыкания (%)
@export var addiction_id: String = ""           # ID зависимости (дебаффа)
@export var side_effect_chance: int = 0         # Шанс побочного эффекта (%)
@export var side_effect_id: String = ""         # ID дебаффа
