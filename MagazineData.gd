extends ItemData
class_name MagazineData

@export var capacity: int = 30
@export var reload_ap_cost: int = 2             # ОД на смену магазина
@export var compatible_weapons: Array[String] = [] # ID оружия

# === ЭНЕРГЕТИЧЕСКИЕ МАГАЗИНЫ (РЕЛЬСОТРОНЫ, ЛАЗЕРЫ) ===
@export var is_energy_cell: bool = false       # Является ли магазин аккумулятором
@export var max_energy: int = 0                # Максимальный запас энергии (0 = не используется)
@export var current_energy: int = 0            # Текущий заряд (будет обновляться в runtime)
#@export var rounds_loaded: int = 0           # Сколько патронов заряжено в магазине сейчас (УСТАРЕВШАЯ МОДЕЛ) 
#(можете использовать но конфликтует с массивом)
@export var compatible_ammo_ids: Array[String] = []   # ID совместимых патронов (например, "6.5x39_ap")
@export var ammo_stack: Array[String] = []   # массив item_id патронов. Последний элемент = следующий на вылет.
@export var round_capacity: int = 40         # максимальная вместимость (дублирует capacity, но для ясности)
