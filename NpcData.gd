extends Resource
class_name NpcData

@export var npc_id: String = ""
@export var race_id: String = ""
@export var display_name: String = ""
@export var sprite_frames: SpriteFrames
@export var max_hp: int = 10
@export var base_armor: int = 0
@export var base_speed: int = 3
@export var faction_id: String = ""
@export var is_aggressive: bool = true
@export var loot_table: LootTableData = null
@export var dialogue_id: String = ""
@export var sprite: Texture2D   # текстура для Sprites
@export var preferences: Array[Dictionary] = [] # Пример: [{"tag": "race_shark", "weight": 2}, {"tag": "gender_male", "weight": -1}]
@export var mind: MindState = null # При создании NPC можно сгенерировать MindState с рандомной личностью и т.п.

# Радиусы восприятия игрока
@export var view_radius: int = 15
@export var mind_check_radius: int = 4

# Торговля
@export var trade_item_pool: Array[String] = []  # item_id предметов на продажу
@export var base_caps: int = 100                 # стартовые гурты NPC
@export var trade_markup: float = 1.0            # множитель жадности (1.0 = базовый)
