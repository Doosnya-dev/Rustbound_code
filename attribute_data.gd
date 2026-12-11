extends Resource
class_name AttributeData

# === ОСНОВНАЯ ИНФОРМАЦИЯ ===
@export var attribute_id: String = ""       # Уникальный ключ атрибута (например "strength")
@export var display_name: String = ""       # Отображаемое имя (например "Сила")

# === ПОРОГИ ЗНАЧЕНИЙ ===
@export var soft_cap: int = 50              # После этого значения накладывается первый дебафф
@export var hard_cap: int = 70              # Максимальное значение атрибута (без учёта бонусов)
@export var second_debuff_threshold: int = 60   # После этого значения накладывается второй дебафф

# === ССЫЛКИ НА ДЕБАФФЫ ===
@export var debuff_at_soft_cap: DebuffData      # Первый дебафф (при soft_cap)
@export var debuff_at_second_threshold: DebuffData  # Второй дебафф (при second_debuff_threshold)

# === ДОПОЛНИТЕЛЬНЫЕ СВОЙСТВА ===
@export var is_physical: bool = false       # Является ли атрибут физическим (влияет на возрастные штрафы)
