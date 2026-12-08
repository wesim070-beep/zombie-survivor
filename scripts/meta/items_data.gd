extends RefCounted
## Tous les objets qu'on peut trouver dans les coffres.
## slot   : "shoes" (chaussures), "top" (vêtement), "hat" (chapeau), "pet" (animal)
## rarity : 0 Commun, 1 Rare, 2 Épique, 3 Légendaire
## stats  : bonus appliqués en partie (voir player.gd -> apply_items)
##   speed (multiplie la vitesse), hp (vie en plus), dmg, rate, range, magnet (multiplient),
##   ooc (regen hors combat x), regen (PV/s), armor (part des dégâts bloqués), coins (x pièces),
##   lifesteal (PV par zombie tué)

const RARITIES := [
	{"name": "Commun", "color": Color("#B0B4BC")},
	{"name": "Rare", "color": Color("#0A84FF")},
	{"name": "Épique", "color": Color("#BF5AF2")},
	{"name": "Légendaire", "color": Color("#FF9F0A")},
]

const SLOTS := {
	"shoes": "Chaussures",
	"top": "Vêtement",
	"hat": "Chapeau",
	"pet": "Animal",
}

const LIST := [
	# ---- Chaussures
	{"id": "shoes_worn", "name": "Baskets usées", "slot": "shoes", "rarity": 0, "stats": {"speed": 1.05}},
	{"id": "shoes_rain", "name": "Bottes de pluie", "slot": "shoes", "rarity": 0, "stats": {"hp": 10}},
	{"id": "shoes_rangers", "name": "Rangers", "slot": "shoes", "rarity": 1, "stats": {"speed": 1.08, "hp": 10}},
	{"id": "shoes_running", "name": "Chaussures de course", "slot": "shoes", "rarity": 1, "stats": {"speed": 1.12}},
	{"id": "shoes_cowboy", "name": "Bottes de cowboy", "slot": "shoes", "rarity": 2, "stats": {"speed": 1.1, "dmg": 1.1}},
	{"id": "shoes_skates", "name": "Patins à roulettes", "slot": "shoes", "rarity": 2, "stats": {"speed": 1.25, "hp": -10}},
	{"id": "shoes_clown", "name": "Chaussures de clown", "slot": "shoes", "rarity": 3, "stats": {"speed": 2.0}},
	{"id": "shoes_winged", "name": "Bottes ailées", "slot": "shoes", "rarity": 3, "stats": {"speed": 1.4, "magnet": 1.5}},
	# ---- Vêtements
	{"id": "top_tshirt", "name": "T-shirt troué", "slot": "top", "rarity": 0, "stats": {"hp": 10}},
	{"id": "top_hoodie", "name": "Sweat à capuche", "slot": "top", "rarity": 0, "stats": {"ooc": 1.25}},
	{"id": "top_tactical", "name": "Gilet tactique", "slot": "top", "rarity": 1, "stats": {"hp": 25}},
	{"id": "top_leather", "name": "Blouson en cuir", "slot": "top", "rarity": 1, "stats": {"hp": 15, "dmg": 1.05}},
	{"id": "top_hockey", "name": "Armure de hockey", "slot": "top", "rarity": 2, "stats": {"hp": 50, "speed": 0.95}},
	{"id": "top_hazmat", "name": "Combinaison de chimiste", "slot": "top", "rarity": 2, "stats": {"hp": 20, "regen": 1.0}},
	{"id": "top_knight", "name": "Armure de chevalier", "slot": "top", "rarity": 3, "stats": {"hp": 100, "armor": 0.25}},
	{"id": "top_cape", "name": "Cape de vampire", "slot": "top", "rarity": 3, "stats": {"lifesteal": 2.0, "hp": 20}},
	# ---- Chapeaux (visibles sur la tête)
	{"id": "hat_cap", "name": "Casquette", "slot": "hat", "rarity": 0, "stats": {"rate": 1.05}},
	{"id": "hat_beanie", "name": "Bonnet", "slot": "hat", "rarity": 0, "stats": {"hp": 10}},
	{"id": "hat_bandana", "name": "Bandana", "slot": "hat", "rarity": 1, "stats": {"dmg": 1.08}},
	{"id": "hat_hardhat", "name": "Casque de chantier", "slot": "hat", "rarity": 1, "stats": {"hp": 20, "armor": 0.05}},
	{"id": "hat_cowboy", "name": "Chapeau de cowboy", "slot": "hat", "rarity": 2, "stats": {"dmg": 1.15, "range": 1.1}},
	{"id": "hat_pilot", "name": "Casque d'aviateur", "slot": "hat", "rarity": 2, "stats": {"rate": 1.15}},
	{"id": "hat_crown", "name": "Couronne", "slot": "hat", "rarity": 3, "stats": {"coins": 2.0}},
	{"id": "hat_wizard", "name": "Chapeau de magicien", "slot": "hat", "rarity": 3, "stats": {"dmg": 1.2, "rate": 1.2}},
	# ---- Animaux (te suivent)
	{"id": "pet_rat", "name": "Rat", "slot": "pet", "rarity": 0, "stats": {}, "pet": "collect", "pet_speed": 180.0,
		"desc": "Ramasse les pièces près de toi."},
	{"id": "pet_cat", "name": "Chat", "slot": "pet", "rarity": 1, "stats": {}, "pet": "bite", "pet_dmg": 12.0, "pet_speed": 260.0,
		"desc": "Griffe les zombies proches."},
	{"id": "pet_dog", "name": "Chien", "slot": "pet", "rarity": 2, "stats": {}, "pet": "bite", "pet_dmg": 28.0, "pet_speed": 300.0,
		"desc": "Mord fort et repousse les zombies."},
	{"id": "pet_crow", "name": "Corbeau", "slot": "pet", "rarity": 2, "stats": {}, "pet": "collect", "pet_speed": 420.0, "fly": true,
		"desc": "Vole chercher les pièces partout autour."},
	{"id": "pet_dragon", "name": "Bébé dragon", "slot": "pet", "rarity": 3, "stats": {}, "pet": "fire", "pet_dmg": 30.0, "pet_speed": 300.0, "fly": true,
		"desc": "Crache des boules de feu sur les zombies."},
]

const STAT_NAMES := {
	"speed": "Vitesse", "hp": "Vie", "dmg": "Dégâts", "rate": "Cadence", "range": "Portée",
	"magnet": "Aimant", "ooc": "Regen hors combat", "regen": "Regen", "armor": "Armure",
	"coins": "Pièces", "lifesteal": "Vol de vie",
}


static func get_item(id: String) -> Dictionary:
	for it in LIST:
		if it.id == id:
			return it
	return {}


static func icon(id: String) -> Texture2D:
	return load("res://assets/items/%s.png" % id)


## Texte lisible des bonus : "Vitesse ×2", "Vie +25"...
static func describe(it: Dictionary) -> String:
	var parts := []
	for k in it.stats.keys():
		var v = it.stats[k]
		match k:
			"hp": parts.append("%s %+d" % [STAT_NAMES[k], v])
			"regen": parts.append("%s +%s PV/s" % [STAT_NAMES[k], str(v)])
			"lifesteal": parts.append("%s +%d PV par zombie" % [STAT_NAMES[k], v])
			"armor": parts.append("%s %d %%" % [STAT_NAMES[k], int(v * 100)])
			_:
				if v >= 2.0:
					parts.append("%s ×%s" % [STAT_NAMES[k], str(v)])
				else:
					parts.append("%s %+d %%" % [STAT_NAMES[k], int(round((v - 1.0) * 100))])
	if it.has("desc"):
		parts.append(it.desc)
	return "\n".join(parts)
