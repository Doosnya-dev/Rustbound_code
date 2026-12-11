extends Area2D
class_name TargetDummy

# =============================================================================
# СТАТЫ
# =============================================================================
@export var max_hp: int = 100
@export var current_hp: int = max_hp
@export var level: int = 1

# Классы защиты по зонам
@export var zone_pc: Dictionary = {
	"head": 1,
	"torso": 2,
	"stomach": 2,
	"left_arm": 1,
	"right_arm": 1,
	"left_leg": 1,
	"right_leg": 1,
	"tail": 0
}

# Резисты по типам урона (DR %)
@export var zone_dr: Dictionary = {
	"head":   {"physical_pierce": 10, "physical_cut": 5,  "physical_blunt": 15, "fire": 10, "energy": 5,  "toxic": 5,  "radiation": 5,  "electric": 5,  "psychic": 0},
	"torso":  {"physical_pierce": 20, "physical_cut": 10, "physical_blunt": 25, "fire": 10, "energy": 10, "toxic": 5,  "radiation": 5,  "electric": 5,  "psychic": 0},
	"stomach":{"physical_pierce": 20, "physical_cut": 10, "physical_blunt": 25, "fire": 10, "energy": 10, "toxic": 5,  "radiation": 5,  "electric": 5,  "psychic": 0},
	"left_arm":  {"physical_pierce": 10, "physical_cut": 5,  "physical_blunt": 15, "fire": 5, "energy": 5, "toxic": 0, "radiation": 0, "electric": 0, "psychic": 0},
	"right_arm": {"physical_pierce": 10, "physical_cut": 5,  "physical_blunt": 15, "fire": 5, "energy": 5, "toxic": 0, "radiation": 0, "electric": 0, "psychic": 0},
	"left_leg":  {"physical_pierce": 10, "physical_cut": 5,  "physical_blunt": 15, "fire": 5, "energy": 5, "toxic": 0, "radiation": 0, "electric": 0, "psychic": 0},
	"right_leg": {"physical_pierce": 10, "physical_cut": 5,  "physical_blunt": 15, "fire": 5, "energy": 5, "toxic": 0, "radiation": 0, "electric": 0, "psychic": 0},
	"tail":      {"physical_pierce": 0,  "physical_cut": 0,  "physical_blunt": 0,  "fire": 0, "energy": 0, "toxic": 0, "radiation": 0, "electric": 0, "psychic": 0}
}

var loot_inventory: InventoryState
var hud: Node = null

# =============================================================================
# READY
# =============================================================================
func _ready():
	loot_inventory = InventoryState.new()
	var ammo = load("res://resources/itemsdata/ammo/6.5x39_ap.tres")
	if not ammo:
		ammo = load("res://resources/itemsdata/ammo/762x39_fmj_barnaul.tres")
	if ammo:
		ammo = ammo.duplicate()
		ammo.instance_id = str(randi()) + "_" + str(Time.get_unix_time_from_system())
		ammo.stack_count = 30
		loot_inventory.add_item(ammo)

	var main = get_tree().current_scene
	if main:
		hud = main.get_node_or_null("HUD_Layer/HUD")
	if not hud:
		printerr("TargetDummy: HUD не найден!")
	current_hp = max_hp

	if not has_node("CollisionShape2D"):
		var shape = CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = Vector2(32, 32)
		add_child(shape)

# =============================================================================
# ЗАЩИТА — НОВЫЕ МЕТОДЫ
# =============================================================================
func get_zone_pc(zone: String) -> int:
	return zone_pc.get(zone, 0)

func get_zone_dr(zone: String, damage_type: String) -> float:
	if not zone_dr.has(zone):
		return 0.0
	var dr_dict = zone_dr[zone]
	var val = dr_dict.get(damage_type, 0)
	return float(val) / 100.0

func get_facing() -> int:
	return 0

# =============================================================================
# УРОН
# =============================================================================
func apply_ranged_damage(damage: int, body_part: String, is_crit: bool, crit_level: int) -> void:
	current_hp -= damage
	if hud:
		if is_crit:
			hud.add_log_message("[color=orange][b]КРИТ![/b] Болванчик получает %d урона (ур. %d) в %s. HP: %d/%d[/color]" % [damage, crit_level, body_part, current_hp, max_hp], Color.WHITE)
		else:
			hud.add_log_message("Болванчик получает %d урона в %s. HP: %d/%d" % [damage, body_part, current_hp, max_hp], Color.WHITE)
	if current_hp <= 0:
		current_hp = 0
		die()

func apply_damage(amount: int, damage_type: String = "physical") -> void:
	current_hp -= amount
	if hud:
		hud.add_log_message("Болванчик получил %d урона (%s). Осталось %d/%d" % [amount, damage_type, current_hp, max_hp], Color.WHITE)
	if current_hp <= 0:
		current_hp = 0
		die()

func take_damage(amount: int, damage_type: String = "physical") -> void:
	apply_damage(amount, damage_type)

func die():
	var body = preload("res://scenes/LootableBody.tscn").instantiate()
	if body.has_method("setup"):
		var tex = null
		var dummy_dead = load("res://resources/sprites/dummy_dead.png")
		if dummy_dead:
			tex = dummy_dead
		body.setup(loot_inventory, tex)
	else:
		body.container_inventory = loot_inventory
	get_parent().add_child(body)
	body.global_position = global_position
	body.add_to_group("lootable_bodies")
	queue_free()
