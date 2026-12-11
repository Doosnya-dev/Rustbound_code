extends Node3D

const MOUSE_SENSITIVITY: float = 0.002

@onready var shake_pivot: Node3D = $CameraShakePivot
@onready var camera: Camera3D = $CameraShakePivot/Camera3D
@export var skeleton: Skeleton3D

@export var head_bone_name: StringName = &"mixamorig_Head"
@export var eye_forward_offset: float = -0.28

var lean_amount: float = 0.0
var target_lean: float = 0.0
var tactical_lean_target: float = 0.0
var turn_sway: float = 0.0
var sway_velocity: float = 0.0
var bob_time: float = 0.0
var landing_impact: float = 0.0
var was_on_floor: bool = true
var noise := FastNoiseLite.new()

var head_bone_attachment: BoneAttachment3D = null

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if camera:
		camera.position.z = eye_forward_offset
		camera.near = 0.02
		
	if not skeleton:
		skeleton = get_parent().get_node_or_null("%GeneralSkeleton") as Skeleton3D
	if not skeleton:
		skeleton = get_parent().find_child("GeneralSkeleton", true, false) as Skeleton3D
		
	if skeleton:
		head_bone_attachment = skeleton.get_node_or_null("HeadBoneTracker") as BoneAttachment3D
		if not head_bone_attachment:
			head_bone_attachment = BoneAttachment3D.new()
			head_bone_attachment.name = "HeadBoneTracker"
			skeleton.add_child(head_bone_attachment)
		head_bone_attachment.override_pose = false
		head_bone_attachment.bone_name = head_bone_name
	
	noise.seed = randi()
	noise.frequency = 2.0

# Вызывается из PlayerController с готовыми данными
func update_camera_state(velocity: Vector3, on_floor: bool, stance_ratio: float, camera_height: float, delta: float):
	var actual_velocity: float = Vector2(velocity.x, velocity.z).length()
	var speed_ratio: float = clamp(actual_velocity / 16.0, 0.0, 1.0)
	
	# Привязка к кости головы
	if head_bone_attachment and head_bone_attachment.bone_name != "":
		global_position = global_position.lerp(head_bone_attachment.global_position, delta * 30.0)
	else:
		position.y = camera_height

	# Пружина поворота (turn_sway) — ВОЗВРАЩЕНА
	sway_velocity -= turn_sway * 40.0 * delta
	sway_velocity *= exp(-10.0 * delta)
	turn_sway += sway_velocity * delta
	turn_sway = clamp(turn_sway, -0.1, 0.1)

	# Плавный возврат головы, когда Alt отпущен (ЧИНИМ БАГ)
	if not Input.is_action_pressed("free_look"):
		rotation.y = lerp(rotation.y, 0.0, delta * 8.0)
		rotation.x = lerp(rotation.x, 0.0, delta * 8.0)

	# Логика наклонов
	if Input.is_action_pressed("free_look"):
		target_lean = tactical_lean_target
	else:
		if Input.is_action_pressed("lean_left"): target_lean = 1.0
		elif Input.is_action_pressed("lean_right"): target_lean = -1.0
		else: target_lean = 0.0
	lean_amount = lerp(lean_amount, target_lean, delta * 8.0)
	
	# Приземление
	if not was_on_floor and on_floor:
		var fall_speed: float = abs(velocity.y)
		if fall_speed > 2.0:
			landing_impact = clamp(fall_speed * 0.015, 0.0, 0.1)
	was_on_floor = on_floor
	landing_impact = lerp(landing_impact, 0.0, delta * 6.0)
	
	# Бобинг (учитываем стойку, чтобы при приседе не трясло)
	var bob_y = 0.0; var bob_x = 0.0; var bob_roll = 0.0
	if on_floor and actual_velocity > 0.1:
		bob_time += delta * (8.0 + speed_ratio * 10.0)
		var amp: float = 0.015 * pow(speed_ratio, 2.0) * stance_ratio 
		bob_y = sin(bob_time * 2.0) * amp
		bob_x = cos(bob_time) * amp * 0.5
		bob_roll = sin(bob_time) * 0.01 * speed_ratio * stance_ratio
	
	# Применение к тряске
	shake_pivot.position.x = (-lean_amount * 0.5) + bob_x
	shake_pivot.position.y = bob_y - landing_impact + sin(Time.get_ticks_msec() / 1000.0 * 2.0) * 0.001
	shake_pivot.rotation.z = (lean_amount * 0.4) + turn_sway + bob_roll
	shake_pivot.rotation.x = (landing_impact * 0.5)

func _unhandled_input(event: InputEvent) -> void:
	# 1. Движение мыши (Крутим либо тело, либо шею)
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		sway_velocity -= event.relative.x * 0.003
		
		if Input.is_action_pressed("free_look"):
			# Alt зажат - крутим только шею
			rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
			camera.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
			rotation.y = clamp(rotation.y, deg_to_rad(-80), deg_to_rad(80))
			camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-85), deg_to_rad(85))
		else:
			# Alt отпущен - крутим тело
			get_parent().rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
			camera.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
			camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-85), deg_to_rad(85))

	# 2. Обработка Alt (ВЫНЕСЕНО ИЗ БЛОКА МЫШИ)
	if event.is_action_pressed("free_look"):
		tactical_lean_target = target_lean
	if event.is_action_released("free_look"):
		tactical_lean_target = 0.0
