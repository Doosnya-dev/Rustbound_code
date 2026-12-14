
extends RigidBody3D
class_name WeaponProjectile

@export var velocity: float = 715.0
@export var lifetime: float = 5.0

var ammo_id: String = ""

var damage: int = 20
var damage_type: String = "physical"

var shooter: Node3D = null

var _life_timer: float = 0.0
var _has_hit: bool = false


func _ready() -> void:
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 1

	collision_layer = 0
	collision_mask = 1

	body_entered.connect(_on_body_entered)


func launch(
	direction: Vector3,
	shooter_node: Node3D
) -> void:
	shooter = shooter_node

	var normalized_direction := direction.normalized()

	linear_velocity = normalized_direction * velocity


func _physics_process(delta: float) -> void:
	_life_timer += delta

	if _life_timer >= lifetime:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if _has_hit:
		return

	if body == shooter:
		return

	_has_hit = true

	if body.has_method("apply_damage"):
		body.apply_damage(damage, damage_type)

	elif body.has_method("take_damage"):
		body.take_damage(damage, damage_type)

	queue_free()
