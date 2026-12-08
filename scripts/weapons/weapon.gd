extends Node2D
## L'arme du joueur. Tu vises avec la souris ; l'arme attaque toute seule
## dès qu'un zombie est devant toi (dans le cône vers la souris).
## Chaque balle part dans ta direction et touche le zombie visé.

const Weapons := preload("res://scripts/weapons/weapons_data.gd")
const Bullet := preload("res://scripts/weapons/bullet.gd")
const SWING_TIME := 0.16

var index := 0
var data: Dictionary
var player
var main
var timer := 0.0
var swing := 0.0
var target: Node = null   # zombie visé (visée auto)
var tex: Texture2D
const HAND := 8.0         # distance main-corps


func _ready() -> void:
	player = get_parent()
	main = get_tree().get_first_node_in_group("main")
	equip(0)


func equip(i: int) -> void:
	index = clampi(i, 0, Weapons.LIST.size() - 1)
	data = Weapons.LIST[index]
	tex = load("res://assets/weapons/%s.png" % data.sprite)
	queue_redraw()


## Bout du canon (pour l'éclair et le départ des balles)
func muzzle() -> float:
	return HAND + (tex.get_width() - data.grip.x) * 2.0


func is_last() -> bool:
	return index >= Weapons.LIST.size() - 1


func get_range() -> float:
	var r: float = data.range * player.range_mult
	if data.type != "melee":
		r *= player.gun_range_mult
	return r


## Appelé par le joueur : renvoie la direction à viser (ou Vector2.ZERO si rien)
func find_target() -> Vector2:
	target = _nearest_in_cone(player.mouse_dir, get_range())
	if target:
		return (target.center() - global_position).normalized()
	return Vector2.ZERO


func _physics_process(delta: float) -> void:
	timer -= delta
	if swing > 0.0:
		swing -= delta
	if timer > 0.0 or target == null or not is_instance_valid(target) or target.dead:
		return

	var dmg: float = data.damage * player.dmg_mult
	dmg *= player.melee_mult if data.type == "melee" else player.gun_mult
	var forward: Vector2 = player.mouse_dir
	if data.type == "melee":
		var half := deg_to_rad(data.arc) / 2.0
		var r := get_range()
		for z in main.grid.query(global_position, r + 30.0):
			if z.dead:
				continue
			var to_z: Vector2 = z.center() - global_position
			if to_z.length() <= r + z.radius and absf(forward.angle_to(to_z)) <= half:
				z.hit(dmg, to_z)
		swing = SWING_TIME
	else:
		_shoot(dmg, forward)
		swing = 0.05
	timer = data.cooldown / player.rate_mult
	queue_redraw()


func _shoot(dmg: float, forward: Vector2) -> void:
	var n: int = data.bullets
	# Une cible différente par balle si possible (fusil à pompe)
	var targets: Array = [target]
	if n > 1:
		targets = _all_in_cone(forward, get_range(), n)
		if targets.is_empty():
			targets = [target]
	for i in n:
		var b := Bullet.new()
		var spread := 0.0
		if n > 1:
			spread = lerpf(-data.spread / 2.0, data.spread / 2.0, float(i) / (n - 1))
		b.target = targets[i % targets.size()]
		b.velocity = forward.rotated(deg_to_rad(spread)) * data.speed
		b.speed = data.speed
		b.damage = dmg
		b.max_distance = get_range()
		b.pierce = data.pierce
		b.color = data.color
		b.position = global_position + forward * muzzle()
		main.add_child(b)


func _all_in_cone(dir: Vector2, r: float, n: int) -> Array:
	var list := []
	var half := deg_to_rad(data.arc) / 2.0
	for z in main.grid.query(global_position, r + 30.0):
		if z.dead:
			continue
		var to_z: Vector2 = z.center() - global_position
		if to_z.length() <= r + z.radius and absf(dir.angle_to(to_z)) <= half:
			list.append([to_z.length(), z])
	list.sort_custom(func(a, b): return a[0] < b[0])
	var out := []
	for i in mini(n, list.size()):
		out.append(list[i][1])
	return out


func _nearest_in_cone(dir: Vector2, r: float) -> Node:
	var best: Node = null
	var best_d := INF
	var half := deg_to_rad(data.arc) / 2.0
	for z in main.grid.query(global_position, r + 30.0):
		if z.dead:
			continue
		var to_z: Vector2 = z.center() - global_position
		var d := to_z.length()
		if d <= r + z.radius and d < best_d and absf(dir.angle_to(to_z)) <= half:
			best_d = d
			best = z
	return best


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var col: Color = data.color
	var half := deg_to_rad(data.arc) / 2.0
	var r := get_range()
	# Si on vise vers la gauche, on retourne l'arme pour qu'elle ne soit pas à l'envers
	var flip := -1.0 if absf(wrapf(global_rotation, -PI, PI)) > PI / 2.0 else 1.0
	var angle := 0.0
	var push := 0.0
	if data.type == "melee":
		if swing > 0.0:
			var p := 1.0 - swing / SWING_TIME
			var e := 1.0 - pow(1.0 - p, 3.0)
			if index == 0:
				push = sin(p * PI) * 16.0          # coup de poing : en avant
			else:
				angle = (-half + 2.0 * half * e) * flip   # coup balayé
				# traînée du coup
				for i in 6:
					var a1 := angle - 0.16 * i * flip
					var a0 := a1 - 0.16 * flip
					if (flip > 0 and a0 > -half) or (flip < 0 and a0 < half):
						draw_arc(Vector2.ZERO, r * 0.72, minf(a0, a1), maxf(a0, a1), 6, Color(col, (1.0 - i / 6.0) * 0.7 * (1.0 - p * 0.4)), 9.0 - i)
		else:
			angle = -0.5 * flip if index > 0 else 0.0   # arme tenue levée au repos
	else:
		push = -6.0 * (swing / 0.05) if swing > 0.0 else 0.0  # recul
	draw_set_transform(Vector2.RIGHT.rotated(angle) * push, angle, Vector2(2.0, 2.0 * flip))
	draw_texture(tex, Vector2(HAND / 2.0 - data.grip.x, -data.grip.y))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if data.type != "melee" and swing > 0.0:
		var f := swing / 0.05
		var m := Vector2(muzzle() + 4.0, 0)
		draw_circle(m, 10.0 * f, Color(col, 0.85))
		draw_circle(m, 5.0 * f, Color(1, 1, 1, 0.95))
