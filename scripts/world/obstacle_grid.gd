extends RefCounted
## Les obstacles (arbres, rochers, bûches) rangés par cases, pour que les zombies
## puissent les contourner sans calcul lourd.

const CELL := 64.0
const PAD := 26.0   # marge : le plus gros zombie
var cells := {}
var by_chunk := {}  # chunk -> liste de [case, entrée] pour pouvoir les retirer


func add(chunk: Vector2i, pos: Vector2, r: float) -> void:
	var e := [pos, r]
	var a := Vector2i(floori((pos.x - r - PAD) / CELL), floori((pos.y - r - PAD) / CELL))
	var b := Vector2i(floori((pos.x + r + PAD) / CELL), floori((pos.y + r + PAD) / CELL))
	if not by_chunk.has(chunk):
		by_chunk[chunk] = []
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			var k := Vector2i(x, y)
			if not cells.has(k):
				cells[k] = []
			cells[k].append(e)
			by_chunk[chunk].append([k, e])


func remove_chunk(chunk: Vector2i) -> void:
	for item in by_chunk.get(chunk, []):
		var arr = cells.get(item[0])
		if arr != null:
			arr.erase(item[1])
			if arr.is_empty():
				cells.erase(item[0])
	by_chunk.erase(chunk)


## Repousse un cercle hors des obstacles (il glisse autour)
func push_out(pos: Vector2, radius: float) -> Vector2:
	var arr = cells.get(Vector2i(floori(pos.x / CELL), floori(pos.y / CELL)))
	if arr == null:
		return pos
	for e in arr:
		var d: Vector2 = pos - e[0]
		var m: float = radius + e[1]
		var l2 := d.length_squared()
		if l2 < m * m:
			var l := sqrt(l2)
			pos = e[0] + (d / l if l > 0.01 else Vector2.RIGHT) * m
	return pos
