extends Camera2D

@export var player: Node2D
@export var offset_strength: float = 200.0

func _process(_delta):
	if not player:
		return
	var dir = Vector2(
		Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left"),
		Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	)
	var offset = dir.normalized() * offset_strength if dir.length() > 0 else Vector2.ZERO
	global_position = player.global_position + offset
