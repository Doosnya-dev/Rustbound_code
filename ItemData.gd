
extends Resource
class_name ItemData


# === ОСНОВНОЕ ===
@export var item_id: String = ""
@export var item_name: String = ""
@export_multiline var description: String = ""

# Временная совместимость со старыми паспортами.
# Новые предметы должны использовать item_name.
@export var display_name: String = ""

@export var category: String = ""

@export var icon: Texture2D = null
@export var weight: float = 0.0
@export var base_value: int = 0
@export var stackable: bool = false
@export var max_stack_size: int = 1
@export var quest: bool = false
@export var rarity_level: int = 0


# === 3D-ПРЕДСТАВЛЕНИЕ ===
# Для обычных предметов.
# Для оружия используется WeaponData.weapon_scene.
@export var world_model: PackedScene = null

# Старое поле. Оставлено для совместимости со старыми предметами.
@export_file("*.glb", "*.gltf") var world_model_path: String = ""


# === ОСОБЕННОСТИ ПРЕДМЕТА ===
@export var is_smart_helmet: bool = true


# === ИНВЕНТАРЬ ===
@export var grid_size: Vector2i = Vector2i(1, 1)
@export var inventory_icon: Texture2D = null

# Наследие старой 2D-системы.
@export var world_sprite: Texture2D = null
@export var loot_sprites: Array[Texture2D] = []
@export var sprite_sheet: Texture2D = null

@export var inventory_width: int = 1
@export var inventory_height: int = 1
@export var stack_count: int = 1
@export var icon_frames: Array[Texture2D] = []


# === ЭКЗЕМПЛЯР ===
@export var instance_id: String = ""
@export var tags: Array[String] = []
@export var region_tags: Dictionary = {}

var tier: int = 3
var current_durability: int = 100
