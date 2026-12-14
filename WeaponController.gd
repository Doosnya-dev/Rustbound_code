
extends Node
class_name WeaponController

signal reload_requested(weapon: WeaponData)
signal magazine_ejected(magazine: MagazineData)
signal weapon_fired(weapon: WeaponData)

@export_group("References")
@export var camera_path: NodePath = ^"../HeadPivot/CameraShakePivot/Camera3D"
@export var weapon_rig_path: NodePath = ^"../WeaponSystem/WeaponRig"
@export var weapon_motion_path: NodePath = ^"../WeaponSystem/WeaponMotion"
@export var weapon_instance_path: NodePath = ^"../WeaponSystem/WeaponInstance"

var condition_manager: WeaponConditionManager = null

@export_group("Projectile")
@export var projectile_scene: PackedScene
@export var projectile_velocity: float = 715.0
@export var projectile_lifetime: float = 5.0

@export_group("Recoil")
@export var recoil_position_kick: Vector3 = Vector3(0.0, 0.006, 0.045)
@export var recoil_rotation_min: Vector3 = Vector3(
	deg_to_rad(2.2),
	deg_to_rad(-1.0),
	deg_to_rad(-1.5)
)
@export var recoil_rotation_max: Vector3 = Vector3(
	deg_to_rad(3.5),
	deg_to_rad(1.0),
	deg_to_rad(1.5)
)

var camera: Camera3D = null
var weapon_rig: WeaponRig = null
var weapon_motion: WeaponMotion = null
var weapon_instance: Node3D = null

var player: Node3D = null
var player_fps: CollisionObject3D = null
var player_state: PlayerState = null

var current_weapon: WeaponData = null
var weapon_runtime_state: WeaponRuntimeState = null
var weapon_model: Node3D = null
var muzzle: Marker3D = null
var mesh_magazine: Node3D = null

var is_firing: bool = false
var is_aiming: bool = false
var is_burst_firing: bool = false

var default_fov: float = 75.0


func _ready() -> void:
	player = get_parent() as Node3D

	camera = get_node_or_null(camera_path) as Camera3D
	weapon_rig = get_node_or_null(weapon_rig_path) as WeaponRig
	weapon_motion = get_node_or_null(weapon_motion_path) as WeaponMotion
	weapon_instance = get_node_or_null(weapon_instance_path) as Node3D

	if camera == null:
		push_error("[WeaponController] Camera3D не найдена.")

	if weapon_rig == null:
		push_error("[WeaponController] WeaponRig не найден.")

	if weapon_motion == null:
		push_error("[WeaponController] WeaponMotion не найден.")

	if weapon_instance == null:
		push_error("[WeaponController] WeaponInstance не найден.")

	_find_player_body()
	_find_player_state()

	get_condition_manager()

	if camera != null:
		default_fov = camera.fov

	# Оружие больше не поднимается автоматически из main-слота.
	# В руки оно попадает через WorldItem.take.

func _find_player_body() -> void:
	var node: Node = get_parent()

	while node != null:
		if node is CollisionObject3D:
			player_fps = node as CollisionObject3D
			return

		node = node.get_parent()


func _find_player_state() -> void:
	var manager: Node = get_node_or_null("/root/PlayerManager")

	if manager != null and manager.has_method("get_my_state"):
		player_state = manager.get_my_state() as PlayerState


# =============================================================================
# ЭКИПИРОВКА
# =============================================================================


func equip_weapon(weapon: WeaponData) -> void:
	if weapon == null:
		return

	if current_weapon != null:
		push_warning(
			"[WeaponController] Игрок уже держит оружие."
		)
		return

	if weapon.weapon_scene == null:
		push_error(
			"[WeaponController] Для оружия %s не назначена weapon_scene."
			% weapon.item_id
		)
		return

	var instance: Node = weapon.weapon_scene.instantiate()

	if not instance is Node3D:
		push_error(
			"[WeaponController] Корень сцены оружия должен быть Node3D."
		)
		instance.queue_free()
		return

	if not _activate_weapon_model(weapon, instance as Node3D):
		instance.queue_free()


func take_world_weapon(
	weapon: WeaponData,
	world_item: WorldItem
) -> bool:
	if weapon == null or world_item == null:
		return false

	if not is_instance_valid(world_item):
		return false

	if current_weapon != null:
		push_warning(
			"[WeaponController] Сначала нужно освободить руки от текущего оружия."
		)
		return false

	if weapon_instance == null:
		push_error("[WeaponController] WeaponInstance недоступен.")
		return false

	if player_state == null:
		push_error("[WeaponController] PlayerState недоступен.")
		return false

	if weapon.weapon_scene == null:
		push_error(
			"[WeaponController] Для оружия %s не назначена weapon_scene."
			% weapon.item_id
		)
		return false

	if world_item.visual_anchor == null:
		push_error("[WeaponController] У WorldItem отсутствует VisualAnchor.")
		return false

	if world_item.visual_anchor.get_child_count() == 0:
		push_error("[WeaponController] В VisualAnchor отсутствует модель оружия.")
		return false

	var model := world_item.visual_anchor.get_child(0) as Node3D

	if model == null:
		push_error("[WeaponController] Модель оружия должна быть Node3D.")
		return false

	return _activate_weapon_model(weapon, model)


func _activate_weapon_model(
	weapon: WeaponData,
	model: Node3D
) -> bool:
	if weapon == null or model == null:
		return false

	if current_weapon != null:
		return false

	if weapon_instance == null or player_state == null:
		return false

	var runtime: WeaponRuntimeState = (
		player_state.get_weapon_runtime_state(weapon)
	)

	if runtime == null:
		push_error("[WeaponController] Не удалось получить WeaponRuntimeState.")
		return false

	# Переносим существующий узел, не создавая копию.
	if model.get_parent() == null:
		weapon_instance.add_child(model)
	elif model.get_parent() != weapon_instance:
		model.reparent(weapon_instance, false)

	weapon_model = model
	current_weapon = weapon
	weapon_runtime_state = runtime

	weapon_runtime_state.weapon_data = weapon
	weapon_runtime_state.is_equipped = true
	weapon_runtime_state.is_aiming = false

	_find_weapon_parts()

	if muzzle == null:
		push_warning(
			"[WeaponController] В WeaponScene не найден Marker3D Muzzle."
		)

	if mesh_magazine == null:
		push_warning(
			"[WeaponController] В WeaponScene не найден узел Magazine."
		)

	_ensure_fire_mode_selected()
	_select_safe_fire_mode_on_pickup()

	is_firing = false
	is_burst_firing = false
	is_aiming = false

	if weapon_motion != null:
		weapon_motion.set_aiming(false)

	if mesh_magazine != null:
		mesh_magazine.visible = (
			weapon_runtime_state.current_magazine != null
		)

	return true


func _select_safe_fire_mode_on_pickup() -> bool:
	if current_weapon == null or weapon_runtime_state == null:
		return false

	for mode: WeaponFireModeData in current_weapon.fire_mode_data:
		if mode == null:
			continue

		if mode.mode_type == WeaponFireModeData.FireModeType.SAFE:
			weapon_runtime_state.selected_fire_mode_id = mode.mode_id
			return true

	return false

func unequip_weapon() -> void:
	is_firing = false
	is_burst_firing = false
	is_aiming = false

	if weapon_runtime_state != null:
		weapon_runtime_state.is_equipped = false
		weapon_runtime_state.is_aiming = false

	if weapon_model != null and is_instance_valid(weapon_model):
		weapon_model.queue_free()

	weapon_model = null
	current_weapon = null
	weapon_runtime_state = null

	muzzle = null
	mesh_magazine = null

	if weapon_motion != null:
		weapon_motion.set_aiming(false)


func _find_weapon_parts() -> void:
	if weapon_model == null:
		return

	muzzle = weapon_model.find_child(
		"Muzzle", true, false
	) as Marker3D

	mesh_magazine = weapon_model.find_child(
		"Magazine", true, false
	) as Node3D


# =============================================================================
# РЕЖИМЫ СТРЕЛЬБЫ
# =============================================================================

func _ensure_fire_mode_selected() -> void:
	if current_weapon == null or weapon_runtime_state == null:
		return

	var selected_id: String = (
		weapon_runtime_state.selected_fire_mode_id
	)

	if not selected_id.is_empty():
		for mode: WeaponFireModeData in current_weapon.fire_mode_data:
			if mode != null and mode.mode_id == selected_id:
				return

	# Если режим ещё не выбран, ищем SINGLE.
	for mode: WeaponFireModeData in current_weapon.fire_mode_data:
		if mode == null:
			continue

		if mode.mode_type == WeaponFireModeData.FireModeType.SINGLE:
			weapon_runtime_state.selected_fire_mode_id = mode.mode_id
			return

	# Если SINGLE отсутствует, используем первый доступный режим.
	for mode: WeaponFireModeData in current_weapon.fire_mode_data:
		if mode != null:
			weapon_runtime_state.selected_fire_mode_id = mode.mode_id
			return


func get_selected_fire_mode() -> WeaponFireModeData:
	if current_weapon == null or weapon_runtime_state == null:
		return null

	var selected_id: String = (
		weapon_runtime_state.selected_fire_mode_id
	)

	for mode: WeaponFireModeData in current_weapon.fire_mode_data:
		if mode == null:
			continue

		if mode.mode_id == selected_id:
			return mode

	return null


func select_fire_mode(mode_id: String) -> bool:
	if current_weapon == null or weapon_runtime_state == null:
		return false

	for mode: WeaponFireModeData in current_weapon.fire_mode_data:
		if mode == null:
			continue

		if mode.mode_id == mode_id:
			weapon_runtime_state.selected_fire_mode_id = mode_id
			weapon_runtime_state.burst_shots_remaining = 0
			is_burst_firing = false
			return true

	return false


func cycle_fire_mode() -> void:
	if current_weapon == null or weapon_runtime_state == null:
		return

	var modes: Array[WeaponFireModeData] = []

	for mode: WeaponFireModeData in current_weapon.fire_mode_data:
		if mode != null:
			modes.append(mode)

	if modes.is_empty():
		return

	var current_index: int = -1

	for i: int in range(modes.size()):
		if modes[i].mode_id == weapon_runtime_state.selected_fire_mode_id:
			current_index = i
			break

	var next_index: int = (current_index + 1) % modes.size()

	select_fire_mode(modes[next_index].mode_id)


# =============================================================================
# ВВОД — ТОЛЬКО СЕМАНТИЧЕСКИЕ КОМАНДЫ ОТ PlayerInputController
# =============================================================================

func add_look_input(relative_motion: Vector2) -> void:
	if weapon_motion == null:
		return

	weapon_motion.add_look_input(relative_motion)



# Внутренние обработчики состояния ввода. Вызываются только через
# семантические методы set_firing_input() и set_aiming_input().
func _start_firing() -> void:
	if current_weapon == null or weapon_runtime_state == null:
		return

	if weapon_runtime_state.is_reloading:
		return

	var mode: WeaponFireModeData = get_selected_fire_mode()
	if mode == null:
		return

	if mode.mode_type == WeaponFireModeData.FireModeType.SAFE:
		return

	match mode.mode_type:
		WeaponFireModeData.FireModeType.SINGLE:
			_try_fire()

		WeaponFireModeData.FireModeType.AUTOMATIC:
			is_firing = true
			_try_fire()

		_:
			# Другие режимы не запускаем без явно заданной механики.
			# Существующий burst-процесс продолжает уже начатую очередь.
			return


func _stop_firing() -> void:
	# Очередь burst не прерывается отпусканием кнопки.
	is_firing = false


func _set_aiming(value: bool) -> void:
	var should_aim: bool = value and current_weapon != null
	is_aiming = should_aim

	if weapon_runtime_state != null:
		weapon_runtime_state.is_aiming = should_aim

	if weapon_motion != null:
		weapon_motion.set_aiming(should_aim)

func set_firing_input(value: bool) -> void:
	if value:
		if not is_firing and not is_burst_firing:
			_start_firing()
	else:
		_stop_firing()


func set_aiming_input(value: bool) -> void:
	_set_aiming(value)


# Короткое нажатие универсального действия оружия.
# Реализуются только действия, для которых уже существует механика.
func request_weapon_action_tap() -> bool:
	if current_weapon == null or weapon_runtime_state == null:
		return false

	match current_weapon.reload_type:
		WeaponData.ReloadType.DETACHABLE_MAGAZINE:
			return _eject_magazine()

		WeaponData.ReloadType.INTERNAL_MAGAZINE:
			if current_weapon.action_type == WeaponData.ActionType.MANUAL:
				return cycle_bolt_action()

	return false


# Зажатие действия. Сейчас открытие затвора поддерживается для ручных
# винтовок с интегрированным магазином.
func request_weapon_action_hold() -> bool:
	if current_weapon == null or weapon_runtime_state == null:
		return false

	if (
		current_weapon.reload_type == WeaponData.ReloadType.INTERNAL_MAGAZINE
		and current_weapon.action_type == WeaponData.ActionType.MANUAL
	):
		return open_bolt_action()

	return false


# Второе нажатие. Для болтового механизма это отдельное короткое нажатие;
# для остальных типов отдельная механика двойного нажатия пока не подключена.
func request_weapon_action_double_tap() -> bool:
	if current_weapon == null or weapon_runtime_state == null:
		return false

	if (
		current_weapon.reload_type == WeaponData.ReloadType.INTERNAL_MAGAZINE
		and current_weapon.action_type == WeaponData.ActionType.MANUAL
	):
		return request_weapon_action_tap()

	return false


# =============================================================================
# ОБНОВЛЕНИЕ
# =============================================================================

func _process(delta: float) -> void:
	if current_weapon == null or weapon_runtime_state == null:
		return

	get_condition_manager().update_weapon(weapon_runtime_state, delta)

	if weapon_runtime_state.cycle_time_remaining > 0.0:
		weapon_runtime_state.cycle_time_remaining = maxf(
			0.0,
			weapon_runtime_state.cycle_time_remaining - delta
		)

	var mode: WeaponFireModeData = get_selected_fire_mode()

	if mode == null:
		return

	if (
		mode.mode_type == WeaponFireModeData.FireModeType.AUTOMATIC
		and is_firing
		and weapon_runtime_state.cycle_time_remaining <= 0.0
	):
		_try_fire()

	if (
		is_burst_firing
		and weapon_runtime_state.burst_shots_remaining > 0
		and weapon_runtime_state.cycle_time_remaining <= 0.0
	):
		_process_burst_fire()


func _process_burst_fire() -> void:
	if weapon_runtime_state == null:
		return

	if weapon_runtime_state.burst_shots_remaining <= 0:
		is_burst_firing = false
		return

	if weapon_runtime_state.cycle_time_remaining > 0.0:
		return

	if _try_fire():
		weapon_runtime_state.burst_shots_remaining -= 1

	if weapon_runtime_state.burst_shots_remaining <= 0:
		is_burst_firing = false


# =============================================================================
# ПЕРЕЗАРЯДКА И МАГАЗИН
# =============================================================================

func request_reload() -> void:
	if current_weapon == null or weapon_runtime_state == null:
		return

	if weapon_runtime_state.is_reloading:
		return

	reload_requested.emit(current_weapon)


func install_magazine(magazine: MagazineData) -> bool:
	if weapon_runtime_state == null or magazine == null:
		return false

	if weapon_runtime_state.current_magazine != null:
		return false

	weapon_runtime_state.current_magazine = magazine

	if mesh_magazine != null:
		mesh_magazine.visible = true

	return true


func _eject_magazine() -> bool:
	if weapon_runtime_state == null:
		return false

	var magazine: MagazineData = weapon_runtime_state.current_magazine
	if magazine == null:
		return false

	weapon_runtime_state.current_magazine = null

	if mesh_magazine != null:
		mesh_magazine.visible = false

	magazine_ejected.emit(magazine)
	return true


# =============================================================================
# СТРЕЛЬБА
# =============================================================================


func _try_fire() -> bool:
	if current_weapon == null:
		return false

	if weapon_runtime_state == null:
		return false

	if get_selected_fire_mode() == null:
		return false

	var fire_mode_data: WeaponFireModeData = get_selected_fire_mode()

	if fire_mode_data.mode_type == WeaponFireModeData.FireModeType.SAFE:
		return false

	if weapon_runtime_state.cycle_time_remaining > 0.0:
		return false

	if not current_weapon.has_gas_block:
		return false

	if muzzle == null or projectile_scene == null:
		return false

	# Для выстрела обязательно нужен патрон в патроннике.
	if not weapon_runtime_state.chamber_is_loaded:
		return false

	var ammo_id: String = weapon_runtime_state.chambered_ammo_id

	if ammo_id.is_empty():
		return false

	# Проверяем техническое состояние оружия и вероятность осечки.
	var manager: WeaponConditionManager = get_condition_manager()

	if not manager.can_fire(weapon_runtime_state):
		return false

	if not manager.try_fire(weapon_runtime_state):
		return false

	# Создаём физический снаряд.
	if not _spawn_projectile(ammo_id):
		return false

	# Выстрел состоялся: патрон покидает патронник.
	weapon_runtime_state.chambered_ammo_id = ""
	weapon_runtime_state.chamber_is_loaded = false
	weapon_runtime_state.chamber_contains_case = true

	# Регистрируем нагрев после успешного выстрела.
	manager.register_successful_shot(weapon_runtime_state)

	# Интервал между выстрелами с учётом режима огня.
	var shot_interval: float = fire_mode_data.shot_interval_override

	if shot_interval <= 0.0:
		var cyclic_rate: float = maxf(current_weapon.cyclic_rate, 1.0)
		shot_interval = 60.0 / cyclic_rate

	shot_interval /= maxf(fire_mode_data.fire_rate_multiplier, 0.01)
	weapon_runtime_state.cycle_time_remaining = shot_interval

	_apply_weapon_recoil()

	weapon_fired.emit(current_weapon)

	return true

func _get_shot_interval(mode: WeaponFireModeData) -> float:
	if mode == null or current_weapon == null:
		return 0.0

	var interval: float = 0.0

	if mode.shot_interval_override > 0.0:
		interval = mode.shot_interval_override
	else:
		interval = 60.0 / maxf(current_weapon.cyclic_rate, 1.0)

	return interval / maxf(mode.fire_rate_multiplier, 0.01)


func _spawn_projectile(ammo_id: String) -> bool:
	if projectile_scene == null or muzzle == null:
		return false

	var instance: Node = projectile_scene.instantiate()

	if not instance is WeaponProjectile:
		push_error(
			"[WeaponController] ProjectileScene должен иметь скрипт WeaponProjectile."
		)
		instance.queue_free()
		return false

	var projectile: WeaponProjectile = instance as WeaponProjectile

	var world: Node = get_tree().current_scene

	if world == null:
		projectile.queue_free()
		return false

	var direction: Vector3 = -muzzle.global_basis.z.normalized()

	world.add_child(projectile)

	projectile.global_position = muzzle.global_position
	projectile.global_basis = Basis.looking_at(
		direction,
		Vector3.UP
	)

	var velocity: float = projectile_velocity

	if current_weapon != null and current_weapon.base_muzzle_velocity > 0.0:
		velocity = current_weapon.base_muzzle_velocity

	projectile.velocity = velocity
	projectile.lifetime = projectile_lifetime
	projectile.ammo_id = ammo_id

	projectile.damage = randi_range(
		current_weapon.damage_min,
		current_weapon.damage_max
	)

	projectile.damage_type = current_weapon.damage_type

	projectile.launch(direction, player_fps)

	return true

# =============================================================================
# ОТДАЧА
# =============================================================================

func _apply_weapon_recoil() -> void:
	if weapon_motion == null:
		return

	var position_kick: Vector3 = recoil_position_kick

	var rotation_kick: Vector3 = Vector3(
		randf_range(
			recoil_rotation_min.x,
			recoil_rotation_max.x
		),
		randf_range(
			recoil_rotation_min.y,
			recoil_rotation_max.y
		),
		randf_range(
			recoil_rotation_min.z,
			recoil_rotation_max.z
		)
	)

	weapon_motion.add_recoil(
		position_kick,
		rotation_kick
	)


func get_condition_manager() -> WeaponConditionManager:
	if condition_manager != null and is_instance_valid(condition_manager):
		return condition_manager

	condition_manager = get_node_or_null(
		"WeaponConditionManager"
	) as WeaponConditionManager

	if condition_manager == null:
		condition_manager = WeaponConditionManager.new()
		condition_manager.name = "WeaponConditionManager"
		add_child(condition_manager)

	return condition_manager
func feed_chamber() -> bool:
	if weapon_runtime_state == null:
		return false

	if weapon_runtime_state.chamber_is_loaded:
		return false

	var magazine: MagazineData = weapon_runtime_state.current_magazine

	if magazine == null or magazine.ammo_stack.is_empty():
		return false

	var ammo_id: String = magazine.ammo_stack.back()

	if ammo_id.is_empty():
		return false

	if not magazine.compatible_ammo_ids.is_empty():
		if not magazine.compatible_ammo_ids.has(ammo_id):
			return false

	var manager: WeaponConditionManager = get_condition_manager()

	if not manager.try_feed(weapon_runtime_state):
		return false

	magazine.ammo_stack.pop_back()

	weapon_runtime_state.chambered_ammo_id = ammo_id
	weapon_runtime_state.chamber_is_loaded = true

	return true

func eject_chamber_case() -> bool:
	if weapon_runtime_state == null:
		return false

	if not weapon_runtime_state.chamber_contains_case:
		return true

	var manager: WeaponConditionManager = get_condition_manager()

	if not manager.try_ejection(weapon_runtime_state):
		return false

	weapon_runtime_state.chamber_contains_case = false
	return true

func cycle_weapon_action() -> bool:
	if weapon_runtime_state == null:
		return false

	# Сначала извлекаем гильзу, если она осталась в патроннике.
	if not eject_chamber_case():
		return false

	# Затем подаём следующий патрон.
	if not weapon_runtime_state.chamber_is_loaded:
		if not feed_chamber():
			return false

	return true

func can_cycle_weapon_action() -> bool:
	if weapon_runtime_state == null:
		return false

	if weapon_runtime_state.is_reloading:
		return false

	if weapon_runtime_state.chamber_contains_case:
		return true

	if weapon_runtime_state.chamber_is_loaded:
		return false

	var magazine: MagazineData = weapon_runtime_state.current_magazine

	return magazine != null and not magazine.ammo_stack.is_empty()

func perform_automatic_cycle() -> bool:
	if weapon_runtime_state == null:
		return false

	if current_weapon == null:
		return false

	var action_type: WeaponData.ActionType = current_weapon.action_type

	if action_type == WeaponData.ActionType.MANUAL:
		return false

	if not eject_chamber_case():
		return false

	if not feed_chamber():
		return false

	return true

func perform_manual_cycle() -> bool:
	if weapon_runtime_state == null:
		return false

	if current_weapon == null:
		return false

	if current_weapon.action_type != WeaponData.ActionType.MANUAL:
		return false

	return cycle_weapon_action()

func can_cycle_action() -> bool:
	if weapon_runtime_state == null:
		return false

	if current_weapon == null:
		return false

	if weapon_runtime_state.is_reloading:
		return false

	if weapon_runtime_state.chamber_contains_case:
		return true

	if weapon_runtime_state.chamber_is_loaded:
		return false

	var magazine: MagazineData = weapon_runtime_state.current_magazine

	return magazine != null and not magazine.ammo_stack.is_empty()

func is_ammo_compatible_with_weapon(ammo_id: String) -> bool:
	if current_weapon == null or ammo_id.is_empty():
		return false

	if not current_weapon.compatible_ammo_types.is_empty():
		if not current_weapon.compatible_ammo_types.has(ammo_id):
			return false

	return true

func validate_magazine(magazine: MagazineData) -> bool:
	if magazine == null or current_weapon == null:
		return false

	if magazine.capacity <= 0:
		return false

	if magazine.ammo_stack.size() > magazine.capacity:
		return false

	if not magazine.compatible_weapons.is_empty():
		if not magazine.compatible_weapons.has(current_weapon.item_id):
			return false

	if not current_weapon.compatible_magazines.is_empty():
		if not current_weapon.compatible_magazines.has(magazine.item_id):
			return false

	for ammo_id: String in magazine.ammo_stack:
		if not is_ammo_compatible_with_weapon(ammo_id):
			return false

		if not magazine.compatible_ammo_ids.is_empty():
			if not magazine.compatible_ammo_ids.has(ammo_id):
				return false

	return true

func can_feed_chamber() -> bool:
	if weapon_runtime_state == null:
		return false

	if weapon_runtime_state.chamber_is_loaded:
		return false

	var magazine: MagazineData = weapon_runtime_state.current_magazine

	if magazine == null or magazine.ammo_stack.is_empty():
		return false

	var ammo_id: String = magazine.ammo_stack.back()

	if not is_ammo_compatible_with_weapon(ammo_id):
		return false

	if not magazine.compatible_ammo_ids.is_empty():
		if not magazine.compatible_ammo_ids.has(ammo_id):
			return false

	return true

func can_insert_magazine(magazine: MagazineData) -> bool:
	if weapon_runtime_state == null:
		return false

	if weapon_runtime_state.is_reloading:
		return false

	if magazine == null:
		return false

	return validate_magazine(magazine)

func begin_magazine_reload() -> bool:
	if weapon_runtime_state == null:
		return false

	if weapon_runtime_state.is_reloading:
		return false

	if weapon_runtime_state.current_magazine == null:
		return false

	weapon_runtime_state.is_reloading = true
	return true

func remove_current_magazine() -> MagazineData:
	if weapon_runtime_state == null:
		return null

	if not weapon_runtime_state.is_reloading:
		return null

	var old_magazine: MagazineData = weapon_runtime_state.current_magazine

	weapon_runtime_state.current_magazine = null

	return old_magazine

func finish_magazine_reload(new_magazine: MagazineData) -> bool:
	if weapon_runtime_state == null:
		return false

	if not weapon_runtime_state.is_reloading:
		return false

	if new_magazine == null:
		return false

	if not validate_magazine(new_magazine):
		return false

	weapon_runtime_state.current_magazine = new_magazine
	weapon_runtime_state.is_reloading = false

	return true

func interrupt_magazine_reload() -> void:
	if weapon_runtime_state == null:
		return

	if not weapon_runtime_state.is_reloading:
		return

	weapon_runtime_state.is_reloading = false

func open_bolt_action() -> bool:
	if weapon_runtime_state == null or current_weapon == null:
		return false

	if current_weapon.action_type != WeaponData.ActionType.MANUAL:
		return false

	if weapon_runtime_state.bolt_is_open:
		return false

	if not eject_chamber_case():
		return false

	weapon_runtime_state.bolt_is_open = true
	return true
func close_bolt_action() -> bool:
	if weapon_runtime_state == null or current_weapon == null:
		return false

	if not weapon_runtime_state.bolt_is_open:
		return false

	if current_weapon.reload_type == WeaponData.ReloadType.INTERNAL_MAGAZINE:
		if not weapon_runtime_state.chamber_is_loaded:
			if not weapon_runtime_state.internal_ammo_stack.is_empty():
				var ammo_id: String = weapon_runtime_state.internal_ammo_stack.back()

				if not is_ammo_compatible_with_weapon(ammo_id):
					return false

				var manager: WeaponConditionManager = get_condition_manager()

				if not manager.try_feed(weapon_runtime_state):
					return false

				weapon_runtime_state.internal_ammo_stack.pop_back()
				weapon_runtime_state.chambered_ammo_id = ammo_id
				weapon_runtime_state.chamber_is_loaded = true

	weapon_runtime_state.bolt_is_open = false
	return true

func cycle_bolt_action() -> bool:
	if weapon_runtime_state == null:
		return false

	if weapon_runtime_state.bolt_is_open:
		return close_bolt_action()

	if not open_bolt_action():
		return false

	return close_bolt_action()

func can_load_internal_magazine() -> bool:
	if weapon_runtime_state == null or current_weapon == null:
		return false

	if current_weapon.reload_type != WeaponData.ReloadType.INTERNAL_MAGAZINE:
		return false

	if not weapon_runtime_state.bolt_is_open:
		return false

	if current_weapon.internal_magazine_capacity <= 0:
		return false

	if weapon_runtime_state.internal_ammo_stack.size() >= current_weapon.internal_magazine_capacity:
		return false

	return true

func can_load_internal_ammo(ammo_id: String) -> bool:
	if ammo_id.is_empty():
		return false

	if not can_load_internal_magazine():
		return false

	return is_ammo_compatible_with_weapon(ammo_id)

func load_internal_ammo_from_hand(
	hand_ammo_stack: Array[String],
	requested_count: int = -1
) -> int:
	if hand_ammo_stack.is_empty():
		return 0

	if not can_load_internal_magazine():
		return 0

	var loaded_count: int = 0

	while not hand_ammo_stack.is_empty():
		if not can_load_internal_magazine():
			break

		if requested_count >= 0 and loaded_count >= requested_count:
			break

		var ammo_id: String = hand_ammo_stack.back()

		if not can_load_internal_ammo(ammo_id):
			break

		hand_ammo_stack.pop_back()
		weapon_runtime_state.internal_ammo_stack.append(ammo_id)

		loaded_count += 1

	return loaded_count
