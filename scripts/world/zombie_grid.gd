extends RefCounted
## Grille spatiale : range les zombies par cases de 64 px.
## Au lieu de tester TOUS les zombies, on ne regarde que ceux des cases voisines.
## C'est ce qui permet d'avoir des centaines de zombies sans ramer.

const CELL := 64.0
var cells := {}


func rebuild(zombies: Array) -> void:
	cells.clear()
	for z in zombies:
		if z.dead:
			continue
		var k := Vector2i(floori(z.position.x / CELL), floori(z.position.y / CELL))
		var arr = cells.get(k)
		if arr == null:
			cells[k] = [z]
		else:
			arr.append(z)


## Tous les zombies dont la case touche le cercle (pos, r). À filtrer ensuite.
func query(pos: Vector2, r: float) -> Array:
	var out := []
	var a := Vector2i(floori((pos.x - r) / CELL), floori((pos.y - r) / CELL))
	var b := Vector2i(floori((pos.x + r) / CELL), floori((pos.y + r + 40.0) / CELL))
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			var arr = cells.get(Vector2i(x, y))
			if arr != null:
				out.append_array(arr)
	return out


## Le zombie vivant le plus proche (mesuré au torse), ou null.
func nearest(pos: Vector2, max_r: float, exclude := {}) -> Node:
	var best: Node = null
	var best_d := max_r * max_r
	for z in query(pos, max_r):
		if z.dead or exclude.has(z.get_instance_id()) or not is_instance_valid(z):
			continue
		var d: float = pos.distance_squared_to(z.center())
		if d < best_d:
			best_d = d
			best = z
	return best


## Les n zombies les plus proches (pour le fusil à pompe : une cible par plomb)
func nearest_n(pos: Vector2, max_r: float, n: int) -> Array:
	var list := []
	for z in query(pos, max_r):
		if z.dead or not is_instance_valid(z):
			continue
		var d: float = pos.distance_squared_to(z.center())
		if d < max_r * max_r:
			list.append([d, z])
	list.sort_custom(func(a, b): return a[0] < b[0])
	var out := []
	for i in mini(n, list.size()):
		out.append(list[i][1])
	return out
