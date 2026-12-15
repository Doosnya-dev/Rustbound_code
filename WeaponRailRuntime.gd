
extends Node
class_name WeaponRailRuntime


var _mounts: Array[Dictionary] = []


# Регистрирует установленный компонент на рельсе.
# Компоненты с rail_free_slide = false остаются неподвижными,
# но при включённом overlap_check занимают место на рельсе.
func register_component(
	component: Node3D,
	start_socket: Node3D,
	end_socket: Node3D,
	component_length_m: float,
	initial_position_normalized: float,
	snap_step_m: float,
	free_slide: bool,
	overlap_check: bool
) -> bool:
	if (
		component == null
		or start_socket == null
		or end_socket == null
		or not is_instance_valid(component)
		or not is_instance_valid(start_socket)
		or not is_instance_valid(end_socket)
	):
		push_error(
			"[WeaponRailRuntime] Не удалось зарегистрировать крепление: отсутствует узел."
		)
		return false

	if start_socket == end_socket:
		push_error(
			"[WeaponRailRuntime] Начальный и конечный сокеты рельсы совпадают."
		)
		return false

	if _find_mount_index(component) != -1:
		push_error(
			"[WeaponRailRuntime] Компонент '%s' уже зарегистрирован."
			% component.name
		)
		return false

	if component_length_m <= 0.0:
		push_error(
			"[WeaponRailRuntime] Для компонента '%s' не задана rail_component_length_m."
			% component.name
		)
		return false

	if snap_step_m <= 0.0:
		push_error(
			"[WeaponRailRuntime] Некорректный шаг перемещения у '%s'."
			% component.name
		)
		return false

	var rail_length_m := start_socket.global_position.distance_to(
		end_socket.global_position
	)

	if rail_length_m <= 0.0001:
		push_error(
			"[WeaponRailRuntime] Длина рельсы равна нулю."
		)
		return false

	if component_length_m > rail_length_m:
		push_error(
			"[WeaponRailRuntime] Компонент '%s' длиннее рельсы."
			% component.name
		)
		return false

	var rail_key := _get_rail_key(
		start_socket,
		end_socket
	)

	# rail_position — нормализованная позиция центра компонента.
	var requested_position_m := (
		clampf(initial_position_normalized, 0.0, 1.0)
		* rail_length_m
	)

	var occupied_ranges := _get_occupied_ranges(rail_key)

	var resolved_position_m := resolve_position(
		requested_position_m,
		rail_length_m,
		component_length_m,
		snap_step_m,
		occupied_ranges,
		overlap_check
	)

	if resolved_position_m < 0.0:
		push_error(
			"[WeaponRailRuntime] Начальная позиция '%s' пересекается с другим компонентом."
			% component.name
		)
		return false

	var entry := {
		"component": component,
		"start_socket": start_socket,
		"end_socket": end_socket,
		"rail_key": rail_key,
		"rail_length_m": rail_length_m,
		"component_length_m": component_length_m,
		"snap_step_m": snap_step_m,
		"free_slide": free_slide,
		"overlap_check": overlap_check,
		"position_m": resolved_position_m
	}

	_mounts.append(entry)

	component.global_transform = get_rail_transform(
		start_socket,
		end_socket,
		resolved_position_m
	)

	return true


# Перемещает ранее зарегистрированный компонент.
# requested_position_m — позиция центра в метрах от начала рельсы.
func move_component(
	component: Node3D,
	requested_position_m: float
) -> bool:
	if component == null or not is_instance_valid(component):
		return false

	var mount_index := _find_mount_index(component)

	if mount_index == -1:
		push_warning(
			"[WeaponRailRuntime] Компонент '%s' не зарегистрирован на рельсе."
			% component.name
		)
		return false

	var entry: Dictionary = _mounts[mount_index]

	if not bool(entry["free_slide"]):
		return false

	var start_socket: Node3D = entry["start_socket"]
	var end_socket: Node3D = entry["end_socket"]

	if (
		not is_instance_valid(start_socket)
		or not is_instance_valid(end_socket)
	):
		return false

	var rail_length_m := start_socket.global_position.distance_to(
		end_socket.global_position
	)

	if rail_length_m <= 0.0001:
		return false

	var rail_key: String = entry["rail_key"]

	var occupied_ranges := _get_occupied_ranges(
		rail_key,
		component
	)

	var resolved_position_m := resolve_position(
		requested_position_m,
		rail_length_m,
		float(entry["component_length_m"]),
		float(entry["snap_step_m"]),
		occupied_ranges,
		bool(entry["overlap_check"])
	)

	if resolved_position_m < 0.0:
		return false

	component.global_transform = get_rail_transform(
		start_socket,
		end_socket,
		resolved_position_m
	)

	_mounts[mount_index]["position_m"] = resolved_position_m
	_mounts[mount_index]["rail_length_m"] = rail_length_m

	return true


# Удаляет компонент из Runtime.
# Сам узел компонента эта функция не удаляет.
func unregister_component(component: Node3D) -> bool:
	if component == null:
		return false

	var mount_index := _find_mount_index(component)

	if mount_index == -1:
		return false

	_mounts.remove_at(mount_index)
	return true


# Получает текущую позицию центра компонента на рельсе.
func get_component_position_m(component: Node3D) -> float:
	var index := _find_mount_index(component)

	if index == -1:
		return -1.0

	return float(_mounts[index]["position_m"])


# Возвращает допустимую позицию центра компонента.
# -1.0 означает, что установка или перемещение невозможны.
static func resolve_position(
	requested_position_m: float,
	rail_length_m: float,
	component_length_m: float,
	snap_step_m: float,
	occupied_ranges: Array[Vector2],
	overlap_check: bool = true
) -> float:
	if rail_length_m <= 0.0:
		return -1.0

	if component_length_m <= 0.0:
		return -1.0

	if component_length_m > rail_length_m:
		return -1.0

	if snap_step_m <= 0.0:
		return -1.0

	var half_length := component_length_m * 0.5

	var snapped_position := snappedf(
		requested_position_m,
		snap_step_m
	)

	# Не допускаем выхода физических границ компонента
	# за начало и конец рельсы.
	var clamped_position := clampf(
		snapped_position,
		half_length,
		rail_length_m - half_length
	)

	if overlap_check:
		var candidate_start := clamped_position - half_length
		var candidate_end := clamped_position + half_length

		for occupied_range: Vector2 in occupied_ranges:
			var occupied_start := minf(
				occupied_range.x,
				occupied_range.y
			)

			var occupied_end := maxf(
				occupied_range.x,
				occupied_range.y
			)

			# Касание границ разрешено.
			# Блокируется только реальное пересечение интервалов.
			var overlaps := (
				candidate_start < occupied_end - 0.0001
				and candidate_end > occupied_start + 0.0001
			)

			if overlaps:
				return -1.0

	return clamped_position


# Строит трансформ компонента по его позиции на рельсе.
# Позиция задаётся в метрах от начального сокета.
static func get_rail_transform(
	start_socket: Node3D,
	end_socket: Node3D,
	component_position_m: float
) -> Transform3D:
	if (
		start_socket == null
		or end_socket == null
		or not is_instance_valid(start_socket)
		or not is_instance_valid(end_socket)
	):
		return Transform3D.IDENTITY

	var start_transform := start_socket.global_transform
	var end_transform := end_socket.global_transform

	var rail_length := start_transform.origin.distance_to(
		end_transform.origin
	)

	if rail_length <= 0.0001:
		return start_transform

	var weight := clampf(
		component_position_m / rail_length,
		0.0,
		1.0
	)

	var position := start_transform.origin.lerp(
		end_transform.origin,
		weight
	)

	var start_rotation := (
		start_transform.basis.get_rotation_quaternion()
	)

	var end_rotation := (
		end_transform.basis.get_rotation_quaternion()
	)

	var rotation := start_rotation.slerp(
		end_rotation,
		weight
	)

	return Transform3D(
		Basis(rotation),
		position
	)


# Возвращает занятые интервалы только на указанной рельсе.
# Компоненты с overlap_check = false не участвуют
# в проверке пересечений и не блокируют другие компоненты.
func _get_occupied_ranges(
	rail_key: String,
	excluded_component: Node3D = null
) -> Array[Vector2]:
	var ranges: Array[Vector2] = []

	for entry: Dictionary in _mounts:
		if String(entry["rail_key"]) != rail_key:
			continue

		if not bool(entry["overlap_check"]):
			continue

		var component: Node3D = entry["component"]

		if not is_instance_valid(component):
			continue

		if component == excluded_component:
			continue

		var center := float(entry["position_m"])
		var half_length := (
			float(entry["component_length_m"]) * 0.5
		)

		ranges.append(
			Vector2(
				center - half_length,
				center + half_length
			)
		)

	return ranges


func _find_mount_index(component: Node3D) -> int:
	for i in range(_mounts.size()):
		var mounted_component: Node3D = _mounts[i]["component"]

		if mounted_component == component:
			return i

	return -1


# Два конца одной физической направляющей образуют её ключ.
# Поэтому проверки не затрагивают другие направляющие
# на том же компоненте.
func _get_rail_key(
	start_socket: Node3D,
	end_socket: Node3D
) -> String:
	return "%s:%s" % [
		start_socket.get_instance_id(),
		end_socket.get_instance_id()
	]
