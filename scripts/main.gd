extends Node2D
## Le chef d'orchestre : choix du perso, apparition des zombies (difficulté qui
## monte petit à petit), pièces et XP, level-up, événements, mort, classement.

const ZOMBIE := preload("res://scenes/zombie.tscn")
const Upgrades := preload("res://scripts/upgrades.gd")
const Characters := preload("res://scripts/characters_data.gd")
const ZombieGrid := preload("res://scripts/world/zombie_grid.gd")
const ObstacleGrid := preload("res://scripts/world/obstacle_grid.gd")
const Quake := preload("res://scripts/world/quake.gd")
const Scores := preload("res://scripts/world/scores.gd")
const Save := preload("res://scripts/meta/save.gd")
const Items := preload("res://scripts/meta/items_data.gd")
const Pet := preload("res://scripts/pet.gd")

const TouchControls := preload("res://scripts/ui/touch_controls.gd")
var MAX_ZOMBIES := 320
const HORDE_EVERY := 150.0
const FIRST_HORDE := 120.0
const FIRST_QUAKE := 70.0

@onready var player = $Player
@onready var hud = $HUD
@onready var fx = $FX
@onready var stains = $Stains
@onready var loot = $Loot

var grid = ZombieGrid.new()          # zombies rangés par cases (rapide)
var obstacles = ObstacleGrid.new()   # arbres, rochers, bûches
var zombies := []
var corpses := 0

var character: Dictionary = {}
var started := false
var spawn_timer := 1.5
var time_alive := 0.0
var kills := 0
var coins := 0
var game_over := false
var next_horde := FIRST_HORDE
var next_quake := FIRST_QUAKE

var level := 1
var xp := 0
var xp_to_next := 5
var pending_levels := 0
var choosing := false


func _enter_tree() -> void:
	add_to_group("main")


func _ready() -> void:
	player.hp_changed.connect(hud.set_hp)
	player.died.connect(_on_player_died)
	hud.upgrade_chosen.connect(_on_upgrade_chosen)
	hud.character_chosen.connect(_on_character_chosen)
	hud.restart_requested.connect(_restart)
	hud.menu_requested.connect(_to_menu)
	hud.resume_requested.connect(_resume)
	hud.quit_requested.connect(_quit_run)
	# Téléphone / tablette : joysticks à l'écran, et un peu moins de zombies
	if DisplayServer.is_touchscreen_available():
		var tc := TouchControls.new()
		hud.root.add_child(tc)
		player.touch = tc
		tc.pause_pressed.connect(_pause)
	if OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android"):
		MAX_ZOMBIES = 200
	hud.set_hp(player.hp, player.max_hp)
	hud.set_xp(xp, xp_to_next, level)
	# Le perso principal et l'équipement viennent du menu (sauvegarde)
	var cid := Save.character()
	for c in Characters.LIST:
		if c.id == cid:
			character = c
	if character.is_empty():
		character = Characters.LIST[0]
	_start_with(character)


func _start_with(c: Dictionary) -> void:
	player.setup(c)
	var items := []
	var pet_item := {}
	for slot in ["shoes", "top", "hat", "pet"]:
		var id := Save.equipped(slot)
		if id != "" and Save.owns(id):
			var it := Items.get_item(id)
			if it.is_empty():
				continue
			if slot == "pet":
				pet_item = it
			else:
				items.append(it)
	player.apply_items(items)
	if not pet_item.is_empty():
		var pet := Pet.new()
		pet.setup(pet_item)
		add_child(pet)
	_refresh_loadout()
	started = true
	if is_admin():
		player.god = Save.get_flag("god")
		hud.show_admin(player.god)


func _on_character_chosen(c: Dictionary) -> void:
	character = c
	_start_with(c)
	get_tree().paused = false


## La difficulté selon le temps de survie : tout monte doucement, puis de plus en plus.
func difficulty() -> Dictionary:
	var m := time_alive / 60.0
	return {
		"hp": 24.0 * (1.0 + 0.45 * m + 0.06 * m * m),
		"speed": minf(52.0 + 7.0 * m, 118.0),
		"damage": 8.0 + 1.6 * m,
		"interval": maxf(0.2, 2.0 / (1.0 + 0.6 * m)),
		"group": 1 + int(m / 2.0),
		"runner": clampf((m - 1.5) * 0.08, 0.0, 0.3),
		"tank": clampf((m - 3.0) * 0.05, 0.0, 0.18),
	}


func _physics_process(_delta: float) -> void:
	if get_tree().paused:
		return
	# On range les zombies dans la grille AVANT qu'ils bougent (le parent passe en premier)
	grid.rebuild(zombies)


func _process(delta: float) -> void:
	hud.set_fps(Engine.get_frames_per_second())
	if game_over:
		if Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER):
			_restart()
		return
	if not started or choosing:
		return

	time_alive += delta
	var d := difficulty()
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		var count: int = d.group + (2 if randf() < 0.08 else 0)
		for i in count:
			_spawn_zombie(d, randf() * TAU)
		spawn_timer = d.interval

	if time_alive >= next_horde:
		next_horde += HORDE_EVERY
		_spawn_horde(d)
	if time_alive >= next_quake:
		next_quake += randf_range(40.0, 70.0)
		_spawn_quake()

	hud.set_stats(time_alive, kills, coins)
	hud.set_regen(player.is_regenerating())


func _pick_type(d: Dictionary) -> String:
	var r := randf()
	if r < d.tank:
		return "tank"
	if r < d.tank + d.runner:
		return "runner"
	return "normal"


func _spawn_zombie(d: Dictionary, angle: float, type := "") -> void:
	if zombies.size() >= MAX_ZOMBIES:
		return
	var z = ZOMBIE.instantiate()
	z.setup(type if type != "" else _pick_type(d), d)
	# juste en dehors de l'écran, quelle que soit son orientation
	var dist: float = Screen.size.length() / 2.0 + 80.0
	z.position = obstacles.push_out(player.global_position + Vector2.RIGHT.rotated(angle) * dist, 25.0)
	z.died.connect(_on_zombie_died)
	zombies.append(z)
	add_child(z)


func _spawn_horde(d: Dictionary) -> void:
	var n := 14 + int(time_alive / 60.0) * 4
	hud.toast("Une horde arrive !")
	for i in n:
		_spawn_zombie(d, TAU * i / n + randf_range(-0.05, 0.05))


func _spawn_quake() -> void:
	var q := Quake.new()
	var m := time_alive / 60.0
	q.radius = 160.0 + 10.0 * minf(m, 8.0)
	q.damage = 18.0 + 3.0 * m
	# L'épicentre tombe près de toi : il faut bouger !
	q.position = player.global_position + Vector2(randf_range(-120, 120), randf_range(-80, 80))
	add_child(q)
	hud.toast("Tremblement de terre ! Sors de la zone rouge")


func _on_zombie_died(zombie: Node) -> void:
	kills += 1
	if player.lifesteal > 0.0:
		player.heal(player.lifesteal)
	zombies.erase(zombie)
	var m := time_alive / 60.0
	var pos: Vector2 = zombie.global_position
	# Pièces : bronze, argent (de plus en plus souvent), or pour les tanks
	match zombie.type:
		"tank":
			loot.spawn(pos, "gold")
			for i in 3:
				loot.spawn(pos, "silver")
		_:
			loot.spawn(pos, "silver" if randf() < 0.05 + 0.03 * m else "bronze")
	# Objets rares
	var r := randf()
	if r < (0.12 if zombie.type == "tank" else 0.008) and not player.weapon.is_last():
		loot.spawn(pos, "crate")
	elif r > 0.975:
		loot.spawn(pos, "medkit")


# ---------- Pièces, objets, XP ----------
func add_coins(amount: int) -> void:
	coins += int(round(amount * player.coin_mult))
	add_xp(amount)


func pickup_crate() -> void:
	if player.weapon.is_last():
		player.dmg_mult *= 1.1
		hud.toast("Caisse : dégâts +10 %", false)
	else:
		player.weapon.equip(player.weapon.index + 1)
		hud.toast("Nouvelle arme : " + player.weapon.data.name, false)
	_refresh_loadout()


func pickup_medkit() -> void:
	player.heal(player.max_hp * 0.35)
	hud.toast("Trousse de soin : +35 % de vie", false)


func add_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = 5 + (level - 1) * 4
		pending_levels += 1
	hud.set_xp(xp, xp_to_next, level)
	if pending_levels > 0 and not choosing and not game_over:
		_open_level_up()


func _open_level_up() -> void:
	choosing = true
	get_tree().paused = true
	hud.show_level_up(Upgrades.roll(player, 3), level - pending_levels + 1)


func _on_upgrade_chosen(option: Dictionary) -> void:
	Upgrades.apply(player, option)
	_refresh_loadout()
	pending_levels -= 1
	if pending_levels > 0:
		hud.show_level_up(Upgrades.roll(player, 3), level - pending_levels + 1)
	else:
		choosing = false
		get_tree().paused = false


func score() -> int:
	return int(time_alive) * 2 + kills * 3 + coins * 2


func _on_player_died() -> void:
	game_over = true
	get_tree().paused = true
	Save.add_coins(coins)   # les pièces de la partie vont dans la banque
	var res: Array = Scores.add({
		"name": character.get("name", "?"), "score": score(), "time": int(time_alive),
		"kills": kills, "coins": coins, "level": level,
	})
	hud.show_game_over(time_alive, kills, level, coins, score(), res[0], res[1], Save.coins())


func _refresh_loadout() -> void:
	hud.set_loadout(player.weapon.data.name, player.powers.levels, player.powers.INFO)


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


## Mode admin : raccourcis F1 à F10 (activés depuis le menu)
func _admin_key(key: int) -> void:
	var d := difficulty()
	match key:
		KEY_F1:
			player.god = not player.god
			Save.set_flag("god", player.god)
			hud.toast("Invincible : " + ("OUI" if player.god else "NON"), false)
		KEY_F2:
			add_xp(xp_to_next - xp)
		KEY_F3:
			pickup_crate()
		KEY_F4:
			_spawn_horde(d)
		KEY_F7:
			_spawn_quake()
		KEY_F9:
			for z in zombies.duplicate():
				z.die()
			hud.toast("Tous les zombies éliminés", false)
		KEY_F10:
			coins += 1000
			hud.toast("+1 000 pièces", false)
		KEY_F11:
			time_alive += 60.0
			hud.toast("+1 minute (difficulté)", false)
	hud.show_admin(player.god)


## Le mode admin ne marche QUE quand le jeu est lancé depuis Godot (pas pour les joueurs du lien)
func is_admin() -> bool:
	return OS.has_feature("editor") and Save.get_flag("admin")


func _pause() -> void:
	if started and not game_over and not choosing and not get_tree().paused:
		get_tree().paused = true
		hud.show_pause()


func _resume() -> void:
	get_tree().paused = false


func _quit_run() -> void:
	# Abandonner : la partie compte (score + pièces gardées)
	player.hp = 0.0
	player.dead = true
	_on_player_died()


func _unhandled_input(event: InputEvent) -> void:
	if is_admin() and started and not game_over and not choosing and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F7, KEY_F9, KEY_F10, KEY_F11]:
			_admin_key(event.keycode)
			get_viewport().set_input_as_handled()
			return
	# Échap : pause
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_pause()
