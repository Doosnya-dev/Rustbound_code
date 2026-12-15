
extends RefCounted
class_name WeaponAssemblyBuilder


const COMPONENT_META := &"weapon_assembly_component"


# =============================================================================
# PUBLIC API
# =============================================================================

func build_assembly(
	assembly_data: WeaponAssemblyData,
	base_part_mount: Node3D
) -> Node3D:
	if assembly_data == null:
		push_error("[WeaponAssemblyBuilder] AssemblyData не назначен.")
		return null

	if assembly_data.root_part == null:
		push_error("[WeaponAssemblyBuilder] RootPart не назначен.")
		return null

	if base_part_mount == null or not is_instance_valid(base_part_mount):
		push_error("[WeaponAssemblyBuilder] BasePartMount недоступен.")
		return null

	var assembly_root := Node3D.new()
	assembly_root.name = "BuiltAssembly"

	base_part_mount.add_child(assembly_root)
	assembly_root.transform = Transform3D.IDENTITY

	var root_component := _instantiate_component(
		assembly_data.root_part.component_data
	)

	if root_component == null:
		assembly_root.queue_free()
		return null

	assembly_root.add_child(root_component)
	root_component.transform = Transform3D.IDENTITY

	if not _build_children(assembly_data.root_part, root_component):
		assembly_root.queue_free()
		return null

	return assembly_root


# =============================================================================
# RECURSIVE ASSEMBLY
# =============================================================================

func _build_children(
	parent_part: WeaponAssemblyPartData,
	parent_component: Node3D
) -> bool:
	for child_part: WeaponAssemblyPartData in parent_part.children:
		if child_part == null:
			push_error("[WeaponAssemblyBuilder] Обнаружен пустой элемент сборки.")
			return false

		if child_part.component_data == null:
			push_error(
				"[WeaponAssemblyBuilder] У элемента сборки отсутствует ComponentData."
			)
			return false

		var mount_transform: Variant = _get_mount_transform(
			parent_component,
			child_part
		)

		if mount_transform == null:
			return false

		var child_component := _instantiate_component(
			child_part.component_data
		)

		if child_component == null:
			return false

		parent_component.add_child(child_component)
		child_component.global_transform = mount_transform

		if not _build_children(child_part, child_component):
			return false

	return true


# =============================================================================
# COMPONENT INSTANTIATION
# =============================================================================

func _instantiate_component(
	component_data: WeaponComponentData
) -> Node3D:
	if component_data == null:
		push_error("[WeaponAssemblyBuilder] ComponentData отсутствует.")
		return null

	if component_data.model_scene == null:
		push_error(
			"[WeaponAssemblyBuilder] Для компонента '%s' не назначена model_scene."
			% component_data.component_id
		)
		return null

	var instance: Node = component_data.model_scene.instantiate()

	if not instance is Node3D:
		push_error(
			"[WeaponAssemblyBuilder] Модель '%s' должна иметь корневой Node3D."
			% component_data.component_id
		)
		instance.free()
		return null

	var component_node := instance as Node3D
	component_node.name = component_data.component_id
	component_node.set_meta(COMPONENT_META, true)

	return component_node


# =============================================================================
# MOUNT TRANSFORM
# =============================================================================

func _get_mount_transform(
	parent_component: Node3D,
	part_data: WeaponAssemblyPartData
) -> Variant:
	if part_data.parent_socket_name.is_empty():
		push_error(
			"[WeaponAssemblyBuilder] Не задан parent_socket_name для '%s'."
			% part_data.component_data.component_id
		)
		return null

	var start_node := _find_socket(
		parent_component,
		part_data.parent_socket_name
	)

	if start_node == null:
		push_error(
			"[WeaponAssemblyBuilder] Сокет '%s' не найден в компоненте '%s'."
			% [
				part_data.parent_socket_name,
				parent_component.name
			]
		)
		_print_component_tree(parent_component)
		return null

	if not part_data.is_rail_mount:
		return start_node.global_transform

	if part_data.rail_end_socket_name.is_empty():
		push_error(
			"[WeaponAssemblyBuilder] Для рельсового крепления "
			+ "не задан rail_end_socket_name."
		)
		return null

	var end_node := _find_socket(
		parent_component,
		part_data.rail_end_socket_name
	)

	if end_node == null:
		push_error(
			"[WeaponAssemblyBuilder] Конечный сокет '%s' не найден в '%s'."
			% [
				part_data.rail_end_socket_name,
				parent_component.name
			]
		)
		_print_component_tree(parent_component)
		return null

	return _interpolate_rail_transform(
		start_node,
		end_node,
		part_data.rail_position
	)


# =============================================================================
# RAIL TRANSFORM
# =============================================================================

func _interpolate_rail_transform(
	start_socket: Node3D,
	end_socket: Node3D,
	position: float
) -> Transform3D:
	var weight := clampf(position, 0.0, 1.0)

	var start_transform := start_socket.global_transform
	var end_transform := end_socket.global_transform

	var interpolated_position := start_transform.origin.lerp(
		end_transform.origin,
		weight
	)

	var start_rotation := start_transform.basis.get_rotation_quaternion()
	var end_rotation := end_transform.basis.get_rotation_quaternion()

	var interpolated_rotation := start_rotation.slerp(
		end_rotation,
		weight
	)

	return Transform3D(
		Basis(interpolated_rotation),
		interpolated_position
	)


# =============================================================================
# SOCKET SEARCH
# =============================================================================

func _find_socket(
	parent: Node,
	socket_name: String
) -> Node3D:
	# Первый проход: ищем только в самой детали.
	# ВАЖНО: корень parent_component проверяется, несмотря на COMPONENT_META.
	# Пропускаются только дочерние корни уже установленных компонентов.
	var result := _find_socket_recursive(
		parent,
		socket_name,
		true,
		true
	)

	if result != null:
		return result

	# Второй проход: резервный поиск по всему дереву,
	# включая дочерние компоненты.
	result = _find_socket_recursive(
		parent,
		socket_name,
		false,
		true
	)

	return result


func _find_socket_recursive(
	current_node: Node,
	socket_name: String,
	skip_installed_components: bool,
	is_root: bool = true
) -> Node3D:
	# Не отбрасываем сам корень детали из-за COMPONENT_META.
	# Проверяем имя независимо от того, является ли узел промежуточным.
	if current_node is Node3D:
		if String(current_node.name).to_lower() == socket_name.to_lower():
			return current_node as Node3D

	for child: Node in current_node.get_children():
		# Пропускаем только корни уже установленных компонентов.
		# Сам parent_component никогда не пропускается.
		if skip_installed_components and child.has_meta(COMPONENT_META):
			continue

		var result := _find_socket_recursive(
			child,
			socket_name,
			skip_installed_components,
			false
		)

		if result != null:
			return result

	return null


# =============================================================================
# DEBUG
# =============================================================================

func _print_component_tree(component_root: Node) -> void:
	push_warning(
		"[WeaponAssemblyBuilder] Фактическое дерево компонента '%s':"
		% component_root.name
	)

	_print_node_recursive(component_root, 0)


func _print_node_recursive(node: Node, depth: int) -> void:
	var indent := "  ".repeat(depth)
	var node_type := node.get_class()
	var node_name := String(node.name)
	var component_marker := ""

	if node.has_meta(COMPONENT_META):
		component_marker = " [INSTALLED COMPONENT]"

	print(
		"[WeaponAssemblyBuilder] %s%s <%s>%s"
		% [
			indent,
			node_name,
			node_type,
			component_marker
		]
	)

	for child: Node in node.get_children():
		_print_node_recursive(child, depth + 1)
