extends RefCounted
## La liste des armes, de la plus faible à la plus forte.
## Chaque nouvelle arme REMPLACE la précédente.
## Pour ajouter une arme : copie une ligne et change les chiffres.
##
## type     : "melee" (corps à corps) ou "ranged" (tir)
## damage   : dégâts par coup / par balle
## cooldown : secondes entre deux attaques
## range    : portée en pixels
## arc      : largeur du cône (en degrés) dans lequel un zombie déclenche l'attaque
## bullets  : nombre de balles par tir      spread : dispersion en degrés
## pierce   : nombre de zombies traversés   speed  : vitesse des balles
## sprite   : dessin dans assets/weapons/     grip   : où la main tient l'arme (en pixels du dessin)

const LIST := [
	{"name": "Poings", "sprite": "fists", "grip": Vector2(2, 5), "type": "melee", "damage": 10.0, "cooldown": 0.45, "range": 60.0, "arc": 90.0,
		"color": Color(1, 1, 1), "desc": "Tes mains nues. Courage."},
	{"name": "Batte", "sprite": "bat", "grip": Vector2(4, 4), "type": "melee", "damage": 18.0, "cooldown": 0.55, "range": 85.0, "arc": 110.0,
		"color": Color(0.65, 0.45, 0.25), "desc": "Plus de portée, frappe plus fort."},
	{"name": "Machette", "sprite": "machete", "grip": Vector2(4, 4), "type": "melee", "damage": 28.0, "cooldown": 0.45, "range": 95.0, "arc": 130.0,
		"color": Color(0.8, 0.85, 0.9), "desc": "Large coup tranchant."},
	{"name": "Pistolet", "sprite": "pistol", "grip": Vector2(5, 7), "type": "ranged", "damage": 22.0, "cooldown": 0.4, "range": 450.0, "arc": 30.0,
		"bullets": 1, "spread": 0.0, "pierce": 0, "speed": 900.0,
		"color": Color(1, 0.9, 0.4), "desc": "Enfin une arme à feu ! Tire de loin."},
	{"name": "Fusil à pompe", "sprite": "shotgun", "grip": Vector2(11, 6), "type": "ranged", "damage": 16.0, "cooldown": 0.8, "range": 320.0, "arc": 45.0,
		"bullets": 6, "spread": 30.0, "pierce": 1, "speed": 800.0,
		"color": Color(1, 0.7, 0.3), "desc": "6 plombs qui traversent un zombie."},
	{"name": "Mitraillette", "sprite": "smg", "grip": Vector2(8, 8), "type": "ranged", "damage": 14.0, "cooldown": 0.11, "range": 420.0, "arc": 35.0,
		"bullets": 1, "spread": 8.0, "pierce": 0, "speed": 1000.0,
		"color": Color(1, 0.95, 0.6), "desc": "Une pluie de balles."},
	{"name": "Fusil laser alien", "sprite": "laser", "grip": Vector2(9, 9), "type": "ranged", "damage": 40.0, "cooldown": 0.22, "range": 650.0, "arc": 40.0,
		"bullets": 1, "spread": 0.0, "pierce": 99, "speed": 1500.0,
		"color": Color(0.3, 1, 0.6), "desc": "Technologie extraterrestre : traverse tout."},
]
