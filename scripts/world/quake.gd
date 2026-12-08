extends Node2D
## Un tremblement de terre : une zone d'alerte rouge apparaît au sol, le sol se
## fissure, puis tout ce qui est dans l'épicentre prend des dégâts
## (toi comme les zombies !). Sors vite de la zone.

const WARN_TIME := 2.2
const AFTER_TIME := 6.0

var radius := 180.0
var damage := 25.0
var t := 0.0
var exploded := false
var cracks := []   # lignes de fissures [points]
var dust := []     # [pos, vel, t]
var main
var player


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = -6
	main = get_tree().get_first_node_in_group("main")
	player = get_tree().get_first_node_in_group("player")
	for i in 9:
		var a := TAU * i / 9.0 + randf_range(-0.2, 0.2)
		var pts := PackedVector2Array([Vector2.ZERO])
		var p := Vector2.ZERO
		var steps := randi_range(5, 8)
		for k in steps:
			p += Vector2(cos(a), sin(a) * 0.6) * radius / steps * randf_range(0.8, 1.15)
			p += Vector2(randf_range(-8, 8), randf_range(-5, 5))
			pts.append(p)
		cracks.append(pts)


func _physics_process(delta: float) -> void:
	t += delta
	if not exploded:
		# le sol vibre de plus en plus
		player.shake = maxf(player.shake, 2.0 + 4.0 * t / WARN_TIME)
		if t >= WARN_TIME:
			_explode()
	for d in dust:
		d[0] += d[1] * delta
		d[1] *= exp(-delta * 3.0)
		d[2] += delta
	if t > WARN_TIME + AFTER_TIME:
		queue_free()
	queue_redraw()


func _inside(p: Vector2) -> bool:
	var d := (p - global_position) * Vector2(1.0, 1.0 / 0.6)
	return d.length() < radius


func _explode() -> void:
	exploded = true
	player.shake = 22.0
	if _inside(player.global_position):
		player.invincible = 0.0
		player.take_damage(damage)
	for z in main.grid.query(global_position, radius + 40.0):
		if not z.dead and _inside(z.global_position):
			z.hit(damage * 3.0, z.global_position - global_position, 500.0)
	for i in 40:
		var a := randf() * TAU
		var r := randf() * radius
		dust.append([global_position + Vector2(cos(a) * r, sin(a) * r * 0.6), Vector2(cos(a), sin(a) * 0.6 - 0.5) * randf_range(40, 140), 0.0])


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	if not exploded:
		var p := t / WARN_TIME
		var pulse := 0.5 + 0.5 * sin(t * (6.0 + 14.0 * p))
		draw_circle(Vector2.ZERO, radius, Color(1, 0.15, 0.1, 0.10 + 0.12 * pulse))
		draw_arc(Vector2.ZERO, radius, 0, TAU, 64, Color(1, 0.3, 0.2, 0.7), 4.0)
		draw_arc(Vector2.ZERO, radius * p, 0, TAU, 64, Color(1, 0.5, 0.3, 0.8), 3.0)
	else:
		var k := 1.0 - clampf((t - WARN_TIME - AFTER_TIME + 2.0) / 2.0, 0.0, 1.0)
		var flash := maxf(0.0, 1.0 - (t - WARN_TIME) * 4.0)
		draw_circle(Vector2.ZERO, radius, Color(1, 0.8, 0.5, 0.35 * flash))
		draw_circle(Vector2.ZERO, radius * 0.95, Color(0.2, 0.14, 0.08, 0.25 * k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# fissures : elles grandissent pendant l'alerte, restent un moment après
	var grow := clampf(t / WARN_TIME, 0.0, 1.0)
	var fade := 1.0 - clampf((t - WARN_TIME - AFTER_TIME + 2.0) / 2.0, 0.0, 1.0)
	for pts in cracks:
		var n := maxi(2, int(pts.size() * grow))
		var sub: PackedVector2Array = pts.slice(0, n)
		draw_polyline(sub, Color(0.12, 0.08, 0.05, 0.9 * fade), 4.0 if exploded else 2.5)
	for d in dust:
		var a: float = maxf(0.0, 1.0 - d[2] / 1.4)
		draw_circle(d[0] - global_position, 6.0 + d[2] * 10.0, Color(0.55, 0.47, 0.36, 0.35 * a))
