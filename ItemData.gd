extends Resource
class_name ItemData

# === ОСНОВНОЕ ===
@export var item_id: String = ""                # Уникальный строковый идентификатор (например, "ak47")
@export var display_name: String = ""           # Отображаемое имя ("АК-47")
@export_multiline var description: String = ""  # Описание
@export var icon: Texture2D = null              # Иконка
@export var weight: float = 0.0                 # Вес (кг)
@export var base_value: int = 0                 # Базовая стоимость (гурты)
@export var stackable: bool = false             # Стакается ли
@export var max_stack_size: int = 1             # Размер стака
@export var quest: bool = false          
@export var rarity_level: int = 0   # Уровень редкости (0 = барахло, 10 = уникальный артефакт)
# === НОВЫЕ ПОЛЯ ДЛЯ ИНВЕНТАРЯ ===
@export var grid_size: Vector2i = Vector2i(1, 1)  # Размер в клетках (ширина, высота)
@export var inventory_icon: Texture2D = null       # Иконка для рюкзака (может совпадать с icon)
@export var world_sprite: Texture2D = null         # Спрайт для отображения на земле/в руках
@export var loot_sprites: Array[Texture2D] = []    # 6 вариантов спрайтов для лута на земле
@export var sprite_sheet: Texture2D = null         # Спрайт-лист для детального осмотра (8 кадров)
@export var inventory_width: int = 1   # ширина предмета в ячейках инвентаря
@export var inventory_height: int = 1  # высота предмета в ячейках инвентаря
@export var stack_count: int = 1   # Текущее количество в стаке (для стакающихся предметов)
@export var icon_frames: Array[Texture2D] = []   # 8-кадровая анимация предмета (направления)
@export var instance_id: String = ""  # Уникальный ключ экземпляра
@export var tags: Array[String] = []   # Теги предмета: "generated", "quest", "unique", "craftable", "tradable", "scrapable"
@export var region_tags: Dictionary = {}  # Предпочтения предмета по регионам, например: {"military": 10.0, "farm": 0.1}
var tier: int = 3
var current_durability: int = 100
