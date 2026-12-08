extends Node2D
## L'animal de compagnie : il te suit et t'aide.
##  - "collect" : va chercher les pièces au sol et te les ramène (rat, corbeau)
##  - "bite"    : attaque les zombies proches (chat, chien)
##  - "fire"    : crache des boules de feu (bébé dragon)

const Items := preload("res://scripts/meta/items_data.gd")

var item: Dictionary
var player
var main
var tex: Texture2D
var vel := Vector2.ZERO
var anim := 0.0
var cooldown := 0.0
var target = null
var facing := 1.0
var fly := false
var fireballs := []   # [pos, vel, t]


func setup(it: Dictionary) -> void:
	item = it
	fly = it.get("fly", false)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	player = get_tree().get_first_node_in_group("player")
	main = get_tree().get_first_node_in_group("main")
	tex = load("res://assets/items/%s_sheet.png" % item.id)
	position = player.global_position + Vector2(-40, 10)


func _physics_process(delta: float) -> void:
	cooldown -= delta
	var speed: float = item.get("pet_speed", 250.0)
	var home: Vector2 = player.global_position + Vector2(-38 * facing, 12)
	var goal := home
	match item.pet:
		"collect":
			# va vers la pièce la plus proche (dans un rayon autour du joueur)
			var best := -1
			var best_d := 260.0 * 260.0 if item.id == "pet_rat" else 520.0 * 520.0
			for i in main.loot.items.size():
				var it = main.loot.items[i]
				if it[7] != "coin":
					continue
				var d: float = player.global_position.distance_squared_to(it[0])
				if d < best_d:
					best_d = d
					best = i
			if best >= 0:
				goal = main.loot.items[best][0]
				if position.distance_to(goal) < 16.0:
					var it = main.loot.items[best]
					main.add_coins(it[1])
					main.loot.items.remove_at(best)
		"bite":
			if target == null or not is_instance_valid(target) or target.dead or player.global_position.distance_to(target.global_position) > 300.0:
				target = main.grid.nearest(player.global_position, 240.0)
			if target:
				goal = target.global_position + Vector2(-14 * signf(target.global_position.x - position.x), 0)
				if position.distance_to(target.global_position) < 34.0 and cooldown <= 0.0:
					target.hit(item.pet_dmg, target.global_position - position, 260.0 if item.id == "pet_dog" else 80.0)
					cooldown = 0.55
		"fire":
			if cooldown <= 0.0:
				var z = main.grid.nearest(position + Vector2(0, -30), 380.0)
				if z:
					var dir: Vector2 = (z.center() - (position + Vector2(0, -30))).normalized()
					fireballs.append([position + Vector2(10 * facing, -32), dir * 420.0, 0.0])
					cooldown = 0.9
	var to_goal := goal - position
	if to_goal.length() > 6.0:
		vel = vel.lerp(to_goal.normalized() * minf(speed, to_goal.length() * 6.0), 1.0 - exp(-delta * 10.0))
	else:
		vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-delta * 10.0))
	position += vel * delta
	if absf(vel.x) > 5.0:
		facing = signf(vel.x)
	anim += delta * (10.0 if vel.length() > 20.0 or fly else 2.0)

	# Boules de feu du dragon
	for i in range(fireballs.size() - 1, -1, -1):
		var f = fireballs[i]
		f[0] += f[1] * delta
		f[2] += delta
		var hit := false
		for z in main.grid.query(f[0], 30.0):
			if not z.dead and f[0].distance_to(z.center()) < z.radius + 8.0:
				z.hit(item.pet_dmg, f[1], 200.0)
				main.fx.blood(f[0], f[1], 6, Color(1.0, 0.55, 0.1))
				hit = true
				break
		if hit or f[2] > 1.0:
			fireballs.remove_at(i)
	queue_redraw()


func _draw() -> void:
	# ombre
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.25))
	var h := 24.0 + sin(anim) * 4.0 if fly else 0.0
	var w := tex.get_width() / 2
	var frame := int(anim) % 2
	draw_set_transform(Vector2(0, -h), 0.0, Vector2(2.0 * facing, 2.0))
	draw_texture_rect_region(tex, Rect2(-w / 2.0, -tex.get_height(), w, tex.get_height()), Rect2(frame * w, 0, w, tex.get_height()))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for f in fireballs:
		var p: Vector2 = f[0] - position
		draw_circle(p, 9.0, Color(1.0, 0.45, 0.1, 0.5))
		draw_circle(p, 6.0, Color(1.0, 0.75, 0.2))
		draw_circle(p, 3.0, Color(1, 1, 0.8))
