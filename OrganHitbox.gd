
extends Area3D
class_name OrganHitbox


@export_group("Organ")
@export var organ_slot: String = ""
@export var body_zone: String = ""

@export_group("Hitbox")
@export var hit_multiplier: float = 1.0


func get_hit_data() -> Dictionary:
	return {
		"organ_slot": organ_slot,
		"body_zone": body_zone,
		"hit_multiplier": hit_multiplier
	}


func is_configured() -> bool:
	return (
		not organ_slot.is_empty()
		and not body_zone.is_empty()
		and hit_multiplier > 0.0
	)
