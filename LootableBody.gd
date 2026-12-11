extends Node2D
class_name LootableBody

var container_inventory: InventoryState
var is_looted: bool = false

@rpc("authority", "call_local", "reliable")
func sync_is_looted(new_state: bool):
	is_looted = new_state
	if is_looted:
		modulate.a = 0.5
		set_process_input(false)

func setup(inv: InventoryState, sprite_texture: Texture2D = null):
	container_inventory = inv
	
	# Ставим переданную текстуру. Если её нет — делаем красную заглушку.
	if sprite_texture:
		$Sprite2D.texture = sprite_texture
	else:
		var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
		img.fill(Color.RED)
		$Sprite2D.texture = ImageTexture.create_from_image(img)

@rpc("authority", "call_local", "reliable")
func sync_remove_body():
	queue_free()

@rpc("authority", "call_local", "reliable")
func sync_container_cleared():
	if container_inventory:
		container_inventory.items.clear()
	modulate.a = 0.5
