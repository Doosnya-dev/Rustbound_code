extends ItemData
class_name BookData

# === НАВЫК ===
@export var skill_id: String = ""               # Ключ навыка (например, "pistols")
@export var skill_points_gain: int = 0          # Сколько % к навыку даёт (0 = не даёт)
@export var can_read_multiple: bool = false     # Можно ли прочитать несколько раз
@export var required_skill_max: int = 100       # Макс. значение навыка, до которого работает

# === ПРОЧИЕ БОНУСЫ ===
@export var experience_gain: int = 0            # Просто даёт опыт
@export var unlocks_map_location: String = ""   # ID локации, которую открывает
@export var grants_perk_id: String = ""         # ID перка, который даёт при прочтении
@export var teaches_weapon_modding: bool = false # Открывает знания о моддинге оружия
@export var weapon_knowledge_bonus: float = 1.0 # Множитель к скорости изучения оружия
