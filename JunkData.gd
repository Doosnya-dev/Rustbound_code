extends ItemData
class_name JunkData

# === ТИП ХЛАМА ===
@export var junk_type: String = ""              # functional, useless
@export var functional_for: Array[String] = []  # ID квестов/механик, где нужен
@export var can_be_scrapped: bool = true        # Можно ли разобрать на ресурсы

# === РАЗБОРКА ===
@export var scrap_materials: Dictionary = {}    # {"metal": 2, "plastic": 1, "electronics": 1}
