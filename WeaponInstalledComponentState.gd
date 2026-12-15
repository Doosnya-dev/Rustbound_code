
extends Resource
class_name WeaponInstalledComponentState


# =============================================================================
# INSTANCE IDENTITY
# =============================================================================

@export_group("Instance Identity")

# Уникальный ID конкретного установленного экземпляра.
@export var instance_id: String = ""

# Паспорт установленного компонента.
@export var component_data: WeaponComponentData


# =============================================================================
# PARENT CONNECTION
# =============================================================================

@export_group("Parent Connection")

# ID родительского установленного компонента.
# Для корневой детали оружия остаётся пустым.
@export var parent_instance_id: String = ""

# Имя сокета родительского компонента.
@export var parent_socket_name: String = ""


# =============================================================================
# RAIL MOUNT
# =============================================================================

@export_group("Rail Mount")

@export var is_rail_mount: bool = false

# Имя второго сокета, определяющего конец направляющей.
@export var rail_end_socket_name: String = ""

# Нормализованное положение компонента на направляющей.
@export_range(0.0, 1.0, 0.001)
var rail_position: float = 0.5


# =============================================================================
# INSTALLED CHILDREN
# =============================================================================

@export_group("Children")

@export var children: Array[WeaponInstalledComponentState] = []


# =============================================================================
# COMPONENT CONDITION
# =============================================================================

@export_group("Condition")

@export_range(0.0, 100.0, 0.1)
var durability: float = 100.0

@export var wear: float = 0.0

@export var temperature: float = 0.0


# =============================================================================
# CHILD MANAGEMENT
# =============================================================================

func add_child_component(
	component: WeaponInstalledComponentState
) -> bool:
	if component == null:
		return false

	if component.instance_id.is_empty():
		return false

	if _find_component_recursive(component.instance_id) != null:
		return false

	component.parent_instance_id = instance_id
	children.append(component)

	return true


func remove_child_component(
	target_instance_id: String
) -> WeaponInstalledComponentState:
	for index: int in range(children.size()):
		var component := children[index]

		if component.instance_id == target_instance_id:
			children.remove_at(index)
			component.parent_instance_id = ""
			return component

		var removed := component.remove_child_component(
			target_instance_id
		)

		if removed != null:
			return removed

	return null


func find_component(
	target_instance_id: String
) -> WeaponInstalledComponentState:
	return _find_component_recursive(target_instance_id)


func _find_component_recursive(
	target_instance_id: String
) -> WeaponInstalledComponentState:
	if instance_id == target_instance_id:
		return self

	for component: WeaponInstalledComponentState in children:
		if component == null:
			continue

		var result := component._find_component_recursive(
			target_instance_id
		)

		if result != null:
			return result

	return null
