class_name PoolItem
extends Resource

@export var item_id: String = ""
@export var rarity: int = 1
@export var weight: float = 1.0                     # Базовый вес для всех
@export var faction_weights: Array[FactionWeight] = []     # {"ss": 0.05, "raiders_wild": 15.0}
@export var min_region_level: int = 1
@export var max_region_level: int = 10
@export var faction_tags: Array[String] = []
@export var allowed_roles: Array[String] = []
