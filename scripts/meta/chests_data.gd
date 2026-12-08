extends RefCounted
## Les coffres de la boutique. odds = chances de chaque rareté
## [Commun, Rare, Épique, Légendaire]. Un objet en double rapporte des pièces.

const Items := preload("res://scripts/meta/items_data.gd")

const LIST := [
	{"id": "wood", "name": "Coffre en bois", "price": 150, "odds": [0.70, 0.25, 0.045, 0.005]},
	{"id": "iron", "name": "Coffre en fer", "price": 500, "odds": [0.35, 0.45, 0.17, 0.03]},
	{"id": "royal", "name": "Coffre royal", "price": 1500, "odds": [0.0, 0.45, 0.43, 0.12]},
]
const DUPLICATE_REFUND := [20, 60, 180, 600]


## Tire un objet au hasard selon les chances du coffre
static func roll(chest: Dictionary) -> Dictionary:
	var r := randf()
	var rarity := 0
	var acc := 0.0
	for i in 4:
		acc += chest.odds[i]
		if r < acc:
			rarity = i
			break
	var pool := []
	for it in Items.LIST:
		if it.rarity == rarity:
			pool.append(it)
	return pool[randi() % pool.size()]
