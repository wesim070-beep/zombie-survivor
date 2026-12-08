extends RefCounted
## Les types de zombies. Les chiffres multiplient les stats de base,
## qui elles montent avec le temps (voir main.gd -> difficulty()).

const TYPES := {
	"normal": {"sheet": "res://assets/zombie_sheet.png", "hp": 1.0, "speed": 1.0, "damage": 1.0,
		"scale": 2.0, "radius": 15.0, "xp": 1, "knock": 1.0},
	"runner": {"sheet": "res://assets/runner_sheet.png", "hp": 0.55, "speed": 1.75, "damage": 0.7,
		"scale": 1.85, "radius": 13.0, "xp": 1, "knock": 1.2},
	"tank": {"sheet": "res://assets/tank_sheet.png", "hp": 4.5, "speed": 0.6, "damage": 2.0,
		"scale": 2.7, "radius": 21.0, "xp": 6, "knock": 0.25},
}
