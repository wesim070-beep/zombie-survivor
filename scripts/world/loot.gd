extends Node2D
## Tout ce qui tombe au sol : pièces, caisses d'armes, trousses de soin.
##
## Anti-ralentissement : quand une pièce tombe près d'une autre pièce, elles
## FUSIONNENT en une seule qui vaut leur total (bronze -> argent -> or -> tas d'or).
## Rien n'est perdu, et il n'y a jamais beaucoup d'objets à gérer.

const TEX := {
	"bronze": preload("res://assets/coin_bronze.png"),
	"silver": preload("res://assets/coin_silver.png"),
	"gold": preload("res://assets/coin_gold.png"),
	"crate": preload("res://assets/crate.png"),
	"medkit": preload("res://assets/medkit.png"),
}
const BASE_VALUE := {"bronze": 1, "silver": 3, "gold": 10, "crate": 0, "medkit": 0}
const MERGE_RADIUS := 56.0
const MAX_ITEMS := 90
const PICK_DIST := 26.0

# Chaque objet : [pos, valeur, t, attiré, vitesse, phase, vitesse_pop, type]
# type = "coin", "crate" ou "medkit"
var items := []
var player
var main
var shadow_tex: Texture2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = -1
	player = get_tree().get_first_node_in_group("player")
	main = get_tree().get_first_node_in_group("main")
	# petite ombre pré-dessinée (plus rapide qu'un cercle recalculé)
	var img := Image.create(16, 6, false, Image.FORMAT_RGBA8)
	for x in 16:
		for y in 6:
			var d := Vector2((x - 7.5) / 8.0, (y - 2.5) / 3.0).length()
			img.set_pixel(x, y, Color(0, 0, 0, 0.28 * clampf(1.0 - d, 0.0, 1.0) * 1.6))
	shadow_tex = ImageTexture.create_from_image(img)


## Pour le compteur de test
func value_of(it: Array) -> int:
	return it[1]


func spawn(pos: Vector2, kind: String) -> void:
	if kind == "crate" or kind == "medkit":
		items.append([pos, 0, 0.0, false, 300.0, randf() * TAU, Vector2(randf_range(-40, 40), -30), kind])
		return
	var value: int = BASE_VALUE[kind]
	# Fusion avec une pièce proche (au sol, pas déjà en train de voler vers toi)
	var best := -1
	var best_d := MERGE_RADIUS * MERGE_RADIUS
	for i in items.size():
		var it = items[i]
		if it[7] != "coin" or it[3]:
			continue
		var d: float = pos.distance_squared_to(it[0])
		if d < best_d:
			best_d = d
			best = i
	if best >= 0:
		items[best][1] += value
		items[best][2] = minf(items[best][2], 0.3)  # petit rebond pour montrer la fusion
		return
	items.append([pos, value, 0.0, false, 300.0, randf() * TAU, Vector2(randf_range(-60, 60), randf_range(-40, 20)), "coin"])
	if items.size() > MAX_ITEMS:
		_merge_oldest()


## Trop d'objets : la plus vieille pièce rejoint la pièce la plus proche d'elle
func _merge_oldest() -> void:
	for i in items.size():
		if items[i][7] != "coin" or items[i][3]:
			continue
		var src = items[i]
		var best := -1
		var best_d := INF
		for j in items.size():
			if j == i or items[j][7] != "coin" or items[j][3]:
				continue
			var d: float = src[0].distance_squared_to(items[j][0])
			if d < best_d:
				best_d = d
				best = j
		if best >= 0:
			items[best][1] += src[1]
			items.remove_at(i)
		return


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var p: Vector2 = player.global_position
	var mr2: float = player.magnet_radius * player.magnet_radius
	for i in range(items.size() - 1, -1, -1):
		var it = items[i]
		it[2] += delta
		if it[2] < 0.3:
			it[0] += it[6] * delta
			it[6] *= exp(-delta * 8.0)
			continue
		var to_p: Vector2 = p - it[0]
		var d2 := to_p.length_squared()
		if d2 < PICK_DIST * PICK_DIST:
			_collect(it)
			items.remove_at(i)
			continue
		if it[7] == "coin" and (it[3] or d2 < mr2):
			it[3] = true
			it[4] += 900.0 * delta
			var d := sqrt(d2)
			it[0] += to_p / d * minf(d, it[4] * delta)
	queue_redraw()


func _collect(it: Array) -> void:
	match it[7]:
		"crate": main.pickup_crate()
		"medkit": main.pickup_medkit()
		_: main.add_coins(it[1])


## Apparence selon la valeur : bronze, argent, or, puis tas d'or plus gros
func _look(it: Array) -> Array:
	if it[7] != "coin":
		return [TEX[it[7]], 2.0]
	var v: int = it[1]
	if v < 3:
		return [TEX.bronze, 2.0]
	if v < 10:
		return [TEX.silver, 2.0]
	if v < 40:
		return [TEX.gold, 2.0]
	return [TEX.gold, 2.0 + minf(log(v / 40.0) + 0.6, 2.0)]  # gros tas


func _draw() -> void:
	var cam := get_viewport().get_camera_2d()
	var view := Rect2(-1e9, -1e9, 2e9, 2e9)
	if cam:
		view = Rect2(cam.get_screen_center_position() - Screen.size / 2.0 - Vector2(60, 60), Screen.size + Vector2(120, 120))
	for it in items:
		if not view.has_point(it[0]):
			continue  # hors écran : rien à dessiner
		var look := _look(it)
		var tex: Texture2D = look[0]
		var t: float = it[2]
		var s: float = look[1] * clampf(t / 0.25, 0.0, 1.0)
		var size := tex.get_size() * s
		var bob: float = sin(t * 4.0 + it[5]) * 2.0
		var pos: Vector2 = it[0]
		draw_texture_rect(shadow_tex, Rect2(pos - Vector2(size.x * 0.45, size.x * 0.12), Vector2(size.x * 0.9, size.x * 0.25)), false)
		draw_texture_rect(tex, Rect2(pos - Vector2(size.x / 2.0, size.y + 4.0 - bob), size), false)
