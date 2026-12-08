extends RefCounted
## Sauvegarde de la progression : pièces en banque, perso principal,
## objets possédés et équipés. Stockée sur ton PC (user://save.json).

const PATH := "user://save.json"
const DEFAULT := {
	"coins": 0,
	"character": "max",
	"owned": [],
	"equipped": {"shoes": "", "top": "", "hat": "", "pet": ""},
	"games": 0,
	"admin": false,   # mode admin (raccourcis de triche en jeu)
	"god": false,     # invincible (mode admin)
	# Joysticks (téléphone) : taille, mode flottant, position (en % de l'écran) par orientation
	"joy_size": 1.0,
	"joy_float": false,
	"joy_pos": {
		"portrait": {"L": [0.2, 0.86], "R": [0.8, 0.86]},
		"landscape": {"L": [0.12, 0.76], "R": [0.88, 0.76]},
	},
	"show_fps": true,
}

static var data := {}


static func load_data() -> Dictionary:
	if not data.is_empty():
		return data
	data = DEFAULT.duplicate(true)
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			for k in d.keys():
				data[k] = d[k]
	return data


static func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))


static func coins() -> int:
	return int(load_data().coins)


static func add_coins(n: int) -> void:
	load_data().coins = coins() + n
	save()


static func spend(n: int) -> bool:
	if coins() < n:
		return false
	data.coins = coins() - n
	save()
	return true


static func owns(id: String) -> bool:
	return id in load_data().owned


static func give(id: String) -> void:
	if not owns(id):
		data.owned.append(id)
		save()


static func equipped(slot: String) -> String:
	return str(load_data().equipped.get(slot, ""))


static func equip(slot: String, id: String) -> void:
	load_data().equipped[slot] = id
	save()


static func character() -> String:
	return str(load_data().character)


static func set_character(id: String) -> void:
	load_data().character = id
	save()


static func get_flag(key: String) -> bool:
	return bool(load_data().get(key, false))


static func set_flag(key: String, on: bool) -> void:
	load_data()[key] = on
	save()


## Mode admin : débloque tous les objets
static func unlock_all(ids: Array) -> void:
	for id in ids:
		if not owns(id):
			data.owned.append(id)
	save()


## Remet tout à zéro (pièces, objets, équipement). Le classement n'est pas touché.
static func reset() -> void:
	data = DEFAULT.duplicate(true)
	save()


static func joy_positions(portrait: bool) -> Dictionary:
	var all: Dictionary = load_data().get("joy_pos", DEFAULT.joy_pos)
	var key := "portrait" if portrait else "landscape"
	return all.get(key, DEFAULT.joy_pos[key])


static func set_joy_positions(portrait: bool, pos: Dictionary) -> void:
	var all: Dictionary = load_data().get("joy_pos", DEFAULT.joy_pos.duplicate(true))
	all["portrait" if portrait else "landscape"] = pos
	data["joy_pos"] = all
	save()


static func get_value(key: String):
	return load_data().get(key, DEFAULT.get(key))


static func set_value(key: String, v) -> void:
	load_data()[key] = v
	save()
