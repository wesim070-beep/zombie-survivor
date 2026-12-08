extends RefCounted
## Les "glow up" proposés au level-up : on tire 3 cartes au hasard dans cette liste.
## "weight" = plus c'est grand, plus la carte sort souvent.

const Weapons := preload("res://scripts/weapons/weapons_data.gd")


static func roll(player, count: int) -> Array:
	var pool := []
	var w = player.weapon
	var p = player.powers

	# Arme suivante (remplace l'actuelle)
	if w.index < Weapons.LIST.size() - 1:
		var nxt: Dictionary = Weapons.LIST[w.index + 1]
		pool.append({"id": "weapon", "cat": "NOUVELLE ARME", "title": nxt.name, "desc": nxt.desc, "weight": 3.0})

	# Améliorations de l'arme
	pool.append({"id": "dmg", "cat": "ARME", "title": "Dégâts +25%", "desc": "Ton arme frappe plus fort.", "weight": 2.0})
	pool.append({"id": "rate", "cat": "ARME", "title": "Cadence +20%", "desc": "Tu attaques plus souvent.", "weight": 2.0})
	pool.append({"id": "range", "cat": "ARME", "title": "Portée +20%", "desc": "Tu touches de plus loin.", "weight": 1.5})

	# Stats du perso
	pool.append({"id": "hp", "cat": "PERSO", "title": "Vie max +25", "desc": "Et soigne 25 PV.", "weight": 1.5})
	pool.append({"id": "speed", "cat": "PERSO", "title": "Vitesse +10%", "desc": "Cours plus vite.", "weight": 1.5})
	pool.append({"id": "regen", "cat": "PERSO", "title": "Régénération +1", "desc": "Regagne 1 PV par seconde.", "weight": 1.0})
	pool.append({"id": "magnet", "cat": "PERSO", "title": "Aimant +50%", "desc": "Attire l'XP de plus loin.", "weight": 1.0})
	if player.hp < player.max_hp * 0.5:
		pool.append({"id": "heal", "cat": "PERSO", "title": "Soin complet", "desc": "Remet toute ta vie.", "weight": 2.0})

	# Pouvoirs spéciaux
	for id in p.levels.keys():
		var lvl: int = p.levels[id]
		if lvl < p.MAX_LEVEL:
			var info: Dictionary = p.INFO[id]
			var title: String = info.name + (" (nouveau)" if lvl == 0 else " niv. %d" % (lvl + 1))
			pool.append({"id": id, "cat": "POUVOIR", "title": title, "desc": info.desc, "weight": 1.5})

	# Tirage au sort pondéré, sans doublon
	var picks := []
	while picks.size() < count and not pool.is_empty():
		var total := 0.0
		for o in pool:
			total += o.weight
		var r := randf() * total
		var chosen := pool.size() - 1
		for i in pool.size():
			r -= pool[i].weight
			if r <= 0.0:
				chosen = i
				break
		picks.append(pool[chosen])
		pool.remove_at(chosen)
	return picks


static func apply(player, option: Dictionary) -> void:
	match option.id:
		"weapon": player.weapon.equip(player.weapon.index + 1)
		"dmg": player.dmg_mult *= 1.25
		"rate": player.rate_mult *= 1.2
		"range": player.range_mult *= 1.2
		"hp":
			player.max_hp += 25.0
			player.heal(25.0)
		"speed": player.speed *= 1.1
		"regen": player.regen += 1.0
		"magnet": player.magnet_radius *= 1.5
		"heal": player.heal(99999.0)
		_: player.powers.level_up(option.id)  # un pouvoir
