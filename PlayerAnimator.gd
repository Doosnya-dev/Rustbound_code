extends Node3D

@onready var anim_tree: AnimationTree = $AnimationTree
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var anim_state: AnimationNodeStateMachinePlayback = anim_tree.get("parameters/playback")

var _smooth_blend: Vector2 = Vector2.ZERO

func _ready() -> void:
	if anim_player:
		for anim_name in anim_player.get_animation_list():
			var anim: Animation = anim_player.get_animation(anim_name)
			if anim:
				if "jump" in anim_name.to_lower():
					anim.loop_mode = Animation.LOOP_NONE
				else:
					anim.loop_mode = Animation.LOOP_LINEAR

	if anim_tree:
		anim_tree.active = true

func update_locomotion(velocity: Vector3, input_dir: Vector2, is_on_floor: bool, _speed_ratio: float) -> void:
	if not anim_tree or not anim_state:
		return
	
	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	
	if input_dir.length() < 0.1 and horiz_speed < 0.25:
		_smooth_blend = _smooth_blend.lerp(Vector2.ZERO, get_process_delta_time() * 8.0)
		anim_state.travel("Idle")
		return
	
	if not is_on_floor:
		anim_state.travel("Jump")
		return
		
	anim_state.travel("BlendSpace2D")
	
	var local_vel: Vector3 = get_parent().global_transform.basis.inverse() * velocity
	var move_vec := Vector2(local_vel.x, -local_vel.z)
	if move_vec.length() < 0.1:
		move_vec = Vector2(input_dir.x, -input_dir.y)
		
	var max_y: float = 8.0 if move_vec.y >= 0.0 else (8.0 * 0.45)
	var max_x: float = 8.0 * 0.55
	var target_blend: Vector2 = Vector2(move_vec.x / max_x, move_vec.y / max_y).limit_length(1.0)
	_smooth_blend = _smooth_blend.lerp(target_blend, get_process_delta_time() * 7.0)
	
	anim_tree.set("parameters/BlendSpace2D/blend_position", _smooth_blend)
