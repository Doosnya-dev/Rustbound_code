extends PopupPanel

signal item_equipped(item: ItemData, zone: String, layer: int)

var current_item: ItemData
var player_data   # теперь PlayerState

func _ready():
	player_data = PlayerManager.get_my_state()

func open_for(item: ItemData):
	current_item = item
	if item is ArmorData or item is ClothingData:
		var zone = item.body_zone
		var layer = item.clothing_layer
		if _try_equip(item, zone, layer):
			emit_signal("item_equipped", item, zone, layer)
			hide()
		else:
			print("Невозможно надеть предмет: зона занята или заблокирована")
	else:
		print("Экипировка оружия пока не поддерживается")
	queue_free()

func _try_equip(item, zone, layer) -> bool:
	if not player_data:
		return false
	return player_data.can_equip(item, zone) and player_data.equip_item(item, zone)
