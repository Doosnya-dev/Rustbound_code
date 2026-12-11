extends RefCounted
class_name HexGridHelper

# Константы для плосковерхих гексов
const HEX_WIDTH: float = 64.0
const HEX_HEIGHT: float = 55.425625   # sqrt(3) * width/2

# Преобразование осевых координат (q, r) в мировые (пиксели)
static func axial_to_world(q: int, r: int) -> Vector2:
	var x = HEX_WIDTH * (q + 0.5 * (r & 1))
	var y = HEX_HEIGHT * 0.75 * r
	return Vector2(x, y)

# Преобразование мировых координат в осевые
static func world_to_axial(pos: Vector2) -> Vector2i:
	# Упрощённый метод для плосковерхих гексов
	var q = (pos.x * sqrt(3) - pos.y) / (HEX_WIDTH * sqrt(3))
	var r = pos.y * 2.0 / (HEX_HEIGHT * 0.75)
	return axial_round(q, r)

# Округление дробных осевых координат до ближайшего гекса
static func axial_round(q: float, r: float) -> Vector2i:
	var s = -q - r
	var rq = round(q)
	var rr = round(r)
	var rs = round(s)
	var dq = abs(rq - q)
	var dr = abs(rr - r)
	var ds = abs(rs - s)
	if dq > dr and dq > ds:
		rq = -rr - rs
	elif dr > ds:
		rr = -rq - rs
	return Vector2i(int(rq), int(rr))

# Соседи (6 направлений)
static func get_neighbors(axial: Vector2i) -> Array[Vector2i]:
	var directions = [
		Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
		Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)
	]
	var neighbors: Array[Vector2i] = []
	for dir in directions:
		neighbors.append(axial + dir)
	return neighbors

# Расстояние между гексами (в количестве шагов)
static func hex_distance(a: Vector2i, b: Vector2i) -> int:
	var dq = abs(a.x - b.x)
	var dr = abs(a.y - b.y)
	var ds = abs((-a.x - a.y) - (-b.x - b.y))
	return (dq + dr + ds) / 2
