
extends RefCounted
class_name BallisticTrajectory

enum DragMode {
	PHYSICAL_CD,
	STANDARD_BC
}

enum LOD {
	ANALYTIC = 0,
	RK2 = 1,
	RK4 = 2
}


## Один шаг симуляции полёта.
##
## state:
## {
##     "position": Vector3,
##     "velocity": Vector3,
##     "time": float
## }
##
## projectile:
## {
##     "mass_kg": float,
##     "diameter_m": float,
##     "bc_metric": float,
##     "drag_table": Array,
##     "fallback_cd": float
## }
##
## atmosphere — результат EnvironmentAtmosphere.calculate()
## wind_velocity — глобальный ветер, м/с
## gravity — вектор гравитации, м/с²
## delta — длительность шага, секунды
##
## LOD 0 — аналитическое приближение
## LOD 1 — RK2
## LOD 2 — RK4

static func simulate_step(
	state: Dictionary,
	projectile: Dictionary,
	atmosphere: Dictionary,
	wind_velocity: Vector3,
	gravity: Vector3,
	delta: float,
	drag_mode: int,
	lod: int,
	k_eff: float = 0.0
) -> Dictionary:

	if not state.has("position") or not state.has("velocity"):
		return _error("Missing position or velocity")

	if not atmosphere.get("valid", false):
		return _error("Invalid atmosphere data")

	if delta <= 0.0 or not is_finite(delta):
		return _error("Invalid simulation delta")

	if lod < LOD.ANALYTIC or lod > LOD.RK4:
		return _error("Invalid LOD")

	var mass: float = float(projectile.get("mass_kg", 0.0))
	var diameter: float = float(projectile.get("diameter_m", 0.0))

	if mass <= 0.0 or diameter <= 0.0:
		return _error("Invalid projectile mass or diameter")

	if drag_mode == DragMode.STANDARD_BC:
		if float(projectile.get("bc_metric", 0.0)) <= 0.0:
			return _error("Invalid ballistic coefficient")

	var position: Vector3 = state["position"]
	var velocity: Vector3 = state["velocity"]
	var elapsed: float = float(state.get("time", 0.0))

	var density: float = float(atmosphere["air_density"])
	var speed_of_sound: float = float(atmosphere["speed_of_sound"])

	if density <= 0.0 or speed_of_sound <= 0.0:
		return _error("Invalid atmospheric properties")

	var new_position: Vector3
	var new_velocity: Vector3

	match lod:
		LOD.ANALYTIC:
			if k_eff < 0.0 or not is_finite(k_eff):
				return _error("Invalid effective drag coefficient")

			var result := _step_analytic(
				position,
				velocity,
				wind_velocity,
				gravity,
				delta,
				k_eff
			)

			new_position = result["position"]
			new_velocity = result["velocity"]

		LOD.RK2:
			var result := _step_rk2(
				position,
				velocity,
				projectile,
				density,
				speed_of_sound,
				wind_velocity,
				gravity,
				delta,
				drag_mode
			)

			new_position = result["position"]
			new_velocity = result["velocity"]

		LOD.RK4:
			var result := _step_rk4(
				position,
				velocity,
				projectile,
				density,
				speed_of_sound,
				wind_velocity,
				gravity,
				delta,
				drag_mode
			)

			new_position = result["position"]
			new_velocity = result["velocity"]

	return {
		"valid": true,
		"position": new_position,
		"velocity": new_velocity,
		"speed": new_velocity.length(),
		"relative_speed": (new_velocity - wind_velocity).length(),
		"mach": (new_velocity - wind_velocity).length() / speed_of_sound,
		"time": elapsed + delta,
		"lod": lod
	}


# =============================================================================
# LOD 0 — АНАЛИТИЧЕСКОЕ ПРИБЛИЖЕНИЕ
# =============================================================================

static func _step_analytic(
	position: Vector3,
	velocity: Vector3,
	wind: Vector3,
	gravity: Vector3,
	delta: float,
	k_eff: float
) -> Dictionary:

	var relative_velocity: Vector3 = velocity - wind
	var initial_relative_speed: float = relative_velocity.length()

	var new_relative_velocity := Vector3.ZERO

	if initial_relative_speed > 0.0:
		var distance_estimate: float = initial_relative_speed * delta

		var new_speed: float = (
			initial_relative_speed *
			exp(-k_eff * distance_estimate)
		)

		new_relative_velocity = (
			relative_velocity.normalized() * new_speed
		)

	var new_velocity: Vector3 = new_relative_velocity + wind
	var average_velocity: Vector3 = (velocity + new_velocity) * 0.5

	var new_position: Vector3 = (
		position
		+ average_velocity * delta
		+ gravity * (0.5 * delta * delta)
	)

	new_velocity += gravity * delta

	return {
		"position": new_position,
		"velocity": new_velocity
	}


# =============================================================================
# LOD 1 — RK2 / MIDPOINT
# =============================================================================

static func _step_rk2(
	position: Vector3,
	velocity: Vector3,
	projectile: Dictionary,
	density: float,
	speed_of_sound: float,
	wind: Vector3,
	gravity: Vector3,
	delta: float,
	drag_mode: int
) -> Dictionary:

	var a1 := _acceleration(
		velocity, projectile, density,
		speed_of_sound, wind, gravity, drag_mode
	)

	var midpoint_velocity: Vector3 = velocity + a1 * (delta * 0.5)

	var a2 := _acceleration(
		midpoint_velocity, projectile, density,
		speed_of_sound, wind, gravity, drag_mode
	)

	return {
		"position": position + midpoint_velocity * delta,
		"velocity": velocity + a2 * delta
	}


# =============================================================================
# LOD 2 — RK4
# =============================================================================

static func _step_rk4(
	position: Vector3,
	velocity: Vector3,
	projectile: Dictionary,
	density: float,
	speed_of_sound: float,
	wind: Vector3,
	gravity: Vector3,
	delta: float,
	drag_mode: int
) -> Dictionary:

	var k1_p: Vector3 = velocity
	var k1_v: Vector3 = _acceleration(
		velocity, projectile, density,
		speed_of_sound, wind, gravity, drag_mode
	)

	var v2: Vector3 = velocity + k1_v * (delta * 0.5)
	var k2_p: Vector3 = v2
	var k2_v: Vector3 = _acceleration(
		v2, projectile, density,
		speed_of_sound, wind, gravity, drag_mode
	)

	var v3: Vector3 = velocity + k2_v * (delta * 0.5)
	var k3_p: Vector3 = v3
	var k3_v: Vector3 = _acceleration(
		v3, projectile, density,
		speed_of_sound, wind, gravity, drag_mode
	)

	var v4: Vector3 = velocity + k3_v * delta
	var k4_p: Vector3 = v4
	var k4_v: Vector3 = _acceleration(
		v4, projectile, density,
		speed_of_sound, wind, gravity, drag_mode
	)

	var new_position: Vector3 = position + (
		k1_p + 2.0 * k2_p + 2.0 * k3_p + k4_p
	) * (delta / 6.0)

	var new_velocity: Vector3 = velocity + (
		k1_v + 2.0 * k2_v + 2.0 * k3_v + k4_v
	) * (delta / 6.0)

	return {
		"position": new_position,
		"velocity": new_velocity
	}


# =============================================================================
# АЭРОДИНАМИЧЕСКОЕ УСКОРЕНИЕ
# =============================================================================

static func _acceleration(
	velocity: Vector3,
	projectile: Dictionary,
	density: float,
	speed_of_sound: float,
	wind: Vector3,
	gravity: Vector3,
	drag_mode: int
) -> Vector3:

	var relative_velocity: Vector3 = velocity - wind
	var relative_speed: float = relative_velocity.length()

	if relative_speed <= 0.000001:
		return gravity

	var mach: float = relative_speed / speed_of_sound

	var drag_coefficient: float = _get_drag_coefficient(
		projectile.get("drag_table", []),
		mach,
		float(projectile.get("fallback_cd", 0.3))
	)

	var drag_acceleration: Vector3

	if drag_mode == DragMode.PHYSICAL_CD:

		var mass: float = float(projectile["mass_kg"])
		var diameter: float = float(projectile["diameter_m"])

		var area: float = PI * diameter * diameter * 0.25

		drag_acceleration = (
			-relative_velocity
			* (
				density * area * drag_coefficient
				* relative_speed
				/ (2.0 * mass)
			)
		)

	elif drag_mode == DragMode.STANDARD_BC:

		var bc_metric: float = float(projectile["bc_metric"])

		drag_acceleration = (
			-relative_velocity
			* (
				density * drag_coefficient
				* relative_speed
				/ (2.0 * bc_metric)
			)
		)

	else:
		return gravity

	return drag_acceleration + gravity


# =============================================================================
# ИНТЕРПОЛЯЦИЯ ТАБЛИЦЫ СОПРОТИВЛЕНИЯ
# =============================================================================

## Формат drag_table:
## [
##     {"mach": 0.0, "cd": 0.15},
##     {"mach": 0.8, "cd": 0.22},
##     {"mach": 1.0, "cd": 0.45},
##     {"mach": 2.0, "cd": 0.30}
## ]
##
## Таблица должна быть отсортирована по Mach.

static func _get_drag_coefficient(
	drag_table: Array,
	mach: float,
	fallback_cd: float
) -> float:

	if drag_table.is_empty():
		return max(0.0, fallback_cd)

	if mach <= float(drag_table[0]["mach"]):
		return float(drag_table[0]["cd"])

	for i in range(drag_table.size() - 1):

		var point_a: Dictionary = drag_table[i]
		var point_b: Dictionary = drag_table[i + 1]

		var mach_a: float = float(point_a["mach"])
		var mach_b: float = float(point_b["mach"])

		if mach <= mach_b:

			var cd_a: float = float(point_a["cd"])
			var cd_b: float = float(point_b["cd"])

			var range_mach: float = mach_b - mach_a

			if range_mach <= 0.0:
				return cd_a

			var weight: float = (mach - mach_a) / range_mach

			return lerp(cd_a, cd_b, weight)

	return float(drag_table[-1]["cd"])


static func _error(message: String) -> Dictionary:
	return {
		"valid": false,
		"error": message
	}
