class_name Pathfinder
extends RefCounted
## 基于碰撞网格的四方向 A* 寻路。返回从起点相邻格到终点的格子路径（不含起点）。

const MAX_NODES: int = 400
const BIG: float = 1.0e30

static var _dirs: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0),
]


static func find_path(map: MapManager, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if from == to:
		return []
	if not map.in_bounds(to.x, to.y) or map.is_colliding(to.x, to.y):
		return []

	var open: Array[Vector2i] = [from]
	var came_from: Dictionary = {}
	var g_score: Dictionary = {from: 0.0}
	var f_score: Dictionary = {from: float(_heuristic(from, to))}
	var visited: int = 0

	while not open.is_empty() and visited < MAX_NODES:
		var current := _pick_lowest(open, f_score)
		open.erase(current)
		visited += 1

		if current == to:
			return _reconstruct(came_from, current)

		for dir in _dirs:
			var nb: Vector2i = current + dir
			if not map.in_bounds(nb.x, nb.y) or map.is_colliding(nb.x, nb.y):
				continue
			var tentative: float = float(g_score[current]) + 1.0
			if tentative < float(g_score.get(nb, BIG)):
				came_from[nb] = current
				g_score[nb] = tentative
				f_score[nb] = tentative + _heuristic(nb, to)
				if not open.has(nb):
					open.append(nb)

	return []


static func _heuristic(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


static func _pick_lowest(open: Array[Vector2i], f_score: Dictionary) -> Vector2i:
	var best := open[0]
	var best_f: float = float(f_score.get(best, BIG))
	for node in open:
		var f: float = float(f_score.get(node, BIG))
		if f < best_f:
			best_f = f
			best = node
	return best


static func _reconstruct(came_from: Dictionary, current: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = [current]
	while came_from.has(current):
		current = came_from[current]
		path.push_front(current)
	path.pop_front() # 去掉起点
	return path
