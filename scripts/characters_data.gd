extends RefCounted
## Les personnages jouables et leur spécialité.
## stats (0 à 1) : juste pour l'affichage des barres sur l'écran de choix.

const LIST := [
	{"id": "max", "name": "Max", "title": "Le Survivant", "sheet": "res://assets/max_sheet.png",
		"color": Color("#0A84FF"),
		"special": "Sa vie remonte 2× plus vite quand il ne prend pas de coups.",
		"hp": 120.0, "speed": 230.0, "weapon": 0, "melee_mult": 1.0, "gun_mult": 1.0, "gun_range": 1.0,
		"magnet": 90.0, "ooc_regen": 2.0,
		"stats": {"Vie": 0.75, "Vitesse": 0.6, "Dégâts": 0.5}},
	{"id": "lea", "name": "Léa", "title": "La Sprinteuse", "sheet": "res://assets/lea_sheet.png",
		"color": Color("#30D158"),
		"special": "+25 % de vitesse et attire l'XP de très loin. Moins de vie.",
		"hp": 80.0, "speed": 288.0, "weapon": 0, "melee_mult": 1.0, "gun_mult": 1.0, "gun_range": 1.0,
		"magnet": 145.0, "ooc_regen": 1.0,
		"stats": {"Vie": 0.4, "Vitesse": 1.0, "Dégâts": 0.45}},
	{"id": "bruno", "name": "Bruno", "title": "Le Costaud", "sheet": "res://assets/bruno_sheet.png",
		"color": Color("#FF9F0A"),
		"special": "+40 % de dégâts au corps à corps et démarre avec la batte. Plus lent.",
		"hp": 150.0, "speed": 205.0, "weapon": 1, "melee_mult": 1.4, "gun_mult": 1.0, "gun_range": 1.0,
		"magnet": 90.0, "ooc_regen": 1.0,
		"stats": {"Vie": 1.0, "Vitesse": 0.35, "Dégâts": 0.85}},
	{"id": "kai", "name": "Kai", "title": "Le Tireur", "sheet": "res://assets/kai_sheet.png",
		"color": Color("#FF453A"),
		"special": "Démarre avec le pistolet. +25 % de dégâts et de portée aux armes à feu. Fragile.",
		"hp": 85.0, "speed": 235.0, "weapon": 3, "melee_mult": 0.9, "gun_mult": 1.25, "gun_range": 1.25,
		"magnet": 90.0, "ooc_regen": 1.0,
		"stats": {"Vie": 0.45, "Vitesse": 0.62, "Dégâts": 0.75}},
]
