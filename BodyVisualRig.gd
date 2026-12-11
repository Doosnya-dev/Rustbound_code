extends Node3D
class_name BodyVisualRig

# Узлы частей тела, к которым потом привяжем IK рук и Ragdoll
var torso: MeshInstance3D
var head: MeshInstance3D
var left_upper_arm: Node3D
var left_forearm: Node3D
var right_upper_arm: Node3D
var right_forearm: Node3D
var left_leg: Node3D
var right_leg: Node3D

@export var body_color: Color = Color(0.22, 0.25, 0.22) # Цвет комбинезона/тела
@export var is_local_player: bool = true

func _ready():
	_build_mannequin()

func _build_mannequin():
	var mat = StandardMaterial3D.new()
	mat.albedo_color = body_color
	mat.roughness = 0.85

	# 1. Торс (грудь + живот)
	torso = _make_limb(self, "Torso", Vector3(0, 1.15, 0), 0.16, 0.58, mat)

	# 2. Шея и Голова (слой 2, чтобы локальная камера её не видела, а зеркало/другие игроки видели)
	var neck = _make_limb(torso, "Neck", Vector3(0, 0.34, 0), 0.055, 0.14, mat)
	head = _make_limb(neck, "Head", Vector3(0, 0.14, 0.02), 0.105, 0.24, mat)
	if is_local_player:
		head.layers = 2 # Скрываем голову от основной камеры (у неё оставим слой 1)

	# 3. Ноги (бедро + голень)
	left_leg = _make_limb(self, "LeftThigh", Vector3(-0.11, 0.65, 0), 0.075, 0.45, mat)
	_make_limb(left_leg, "LeftShin", Vector3(0, -0.40, 0), 0.06, 0.44, mat)

	right_leg = _make_limb(self, "RightThigh", Vector3(0.11, 0.65, 0), 0.075, 0.45, mat)
	_make_limb(right_leg, "RightShin", Vector3(0, -0.40, 0), 0.06, 0.44, mat)

	# 4. Руки (плечевые суставы, плечо, предплечье)
	left_upper_arm = _make_limb(torso, "LeftUpperArm", Vector3(-0.22, 0.12, 0), 0.055, 0.30, mat)
	left_forearm = _make_limb(left_upper_arm, "LeftForearm", Vector3(0, -0.26, 0), 0.045, 0.28, mat)

	right_upper_arm = _make_limb(torso, "RightUpperArm", Vector3(0.22, 0.12, 0), 0.055, 0.30, mat)
	right_forearm = _make_limb(right_upper_arm, "RightForearm", Vector3(0, -0.26, 0), 0.045, 0.28, mat)

func _make_limb(parent: Node3D, part_name: String, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.name = part_name
	var cap = CapsuleMesh.new()
	cap.radius = radius
	cap.height = height
	mi.mesh = cap
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
