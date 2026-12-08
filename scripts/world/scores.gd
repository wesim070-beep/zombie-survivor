extends RefCounted
## Classement des meilleures parties, sauvegardé sur ton PC.

const PATH := "user://scores.json"
const MAX := 10


static func load_all() -> Array:
	if not FileAccess.file_exists(PATH):
		return []
	var f := FileAccess.open(PATH, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	return data if data is Array else []


## Ajoute une partie, renvoie [classement trié, rang de cette partie (0 = 1er, -1 = hors top)]
static func add(entry: Dictionary) -> Array:
	var list := load_all()
	entry["id"] = Time.get_unix_time_from_system()
	list.append(entry)
	list.sort_custom(func(a, b): return a.score > b.score)
	list = list.slice(0, MAX)
	var rank := -1
	for i in list.size():
		if list[i].id == entry.id:
			rank = i
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(list))
	return [list, rank]
