extends ItemData
class_name QuestItemData

# === ОСОБЫЕ СВОЙСТВА ===
@export var quest_id: String = ""               # ID квеста, к которому относится
@export var is_unique: bool = true              # Уникальный предмет (не генерируется случайно)
@export var can_be_discarded: bool = true       # Можно ли выбросить/продать (по умолчанию да)
