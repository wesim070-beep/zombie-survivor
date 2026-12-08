extends Node2D
## Un zombie vu en 3/4. Pas de moteur physique (trop lent à plusieurs centaines) :
## il avance vers le joueur, s'écarte de ses voisins grâce à la grille spatiale,
## et contourne les obstacles.

signal died(zombie: Node)

const Types := preload("res://scripts/zombie_types.gd")
const PLAYER_RADIUS := 14.0

var type := "normal"
var max_hp := 30.0
var speed := 60.0
var damage := 8.0
var radius := 15.0
var xp_value := 1
var knock_mult := 1.0
var body_scale := 2.0

var hp := 30.0
var player = null
var main = null
var knockback := Vector2.ZERO
var flash := 0.0
var dead := false
var anim_t := 0.0
var spawn_t := 0.0
var squash := Vector2.ONE
var sep := Vector2.ZERO     # poussée des voisins (recalculée 1 image sur 2)
var tick := 0

@onready var sprite: Sprite2D = $Sprite


func setup(t: String, base: Dictionary) -> void:
	type = t
	var d: Dictionary = Types.TYPES[t]
	max_hp = base.hp * d.hp
	speed = base.speed * d.speed * randf_range(0.9, 1.1)
	damage = base.damage * d.damage
	radius = d.radius
	xp_value = d.xp
	knock_mult = d.knock
	body_scale = d.scale


func _ready() -> void:
	hp = max_hp
	player = get_tree().get_first_node_in_group("player")
	main = get_tree().get_first_node_in_group("main")
	anim_t = randf() * 4.0
	tick = randi() % 2
	sprite.texture = load(Types.TYPES[type].sheet)
	sprite.scale = Vector2.ZERO
	queue_redraw()


## Le point visé par les armes (le torse, pas les pieds)
func center() -> Vector2:
	return global_position + Vector2(0, -10.0 * body_scale)


func _physics_process(delta: float) -> void:
	if spawn_t < 1.0:
		spawn_t = minf(spawn_t + delta / 0.35, 1.0)
		sprite.scale = Vector2(body_scale, body_scale) * _ease_out_back(spawn_t) * squash
	elif squash != Vector2.ONE:
		squash = squash.lerp(Vector2.ONE, 1.0 - exp(-delta * 14.0))
		if squash.distance_squared_to(Vector2.ONE) < 0.0001:
			squash = Vector2.ONE
		sprite.scale = Vector2(body_scale, body_scale) * squash

	if flash > 0.0:
		flash -= delta
		if flash <= 0.0:
			sprite.modulate = Color.WHITE

	var to_player: Vector2 = player.global_position - position
	var dist := to_player.length()

	# Écartement des voisins, une image sur deux (et pas si on est très loin)
	tick += 1
	if tick % 2 == 0 and dist < 1100.0:
		sep = Vector2.ZERO
		for o in main.grid.query(position, radius + 22.0):
			if o == self or o.dead:
				continue
			var d: Vector2 = position - o.position
			var m: float = radius + o.radius
			var l2 := d.length_squared()
			if l2 < m * m and l2 > 0.0001:
				var l := sqrt(l2)
				sep += d / l * (m - l)

	var vel := (to_player / maxf(dist, 0.001)) * speed + knockback
	knockback = knockback.move_toward(Vector2.ZERO, 1500.0 * delta)
	position += vel * delta + sep * minf(1.0, 8.0 * delta)
	position = main.obstacles.push_out(position, radius)

	# Animation : direction et pas
	var row := 0
	if absf(to_player.x) > absf(to_player.y):
		row = 2 if to_player.x > 0 else 1
	else:
		row = 0 if to_player.y > 0 else 3
	anim_t += delta * 6.0 * clampf(speed / 60.0, 0.6, 2.0)
	var f := row * 4 + int(anim_t) % 4
	if f != sprite.frame:
		sprite.frame = f

	if dist < radius + PLAYER_RADIUS + 6.0:
		player.take_damage(damage)


func hit(amount: float, push_dir: Vector2, knock := 350.0) -> void:
	if dead:
		return
	hp -= amount
	knockback = push_dir.normalized() * knock * knock_mult
	flash = 0.08
	sprite.modulate = Color(3, 3, 3)
	squash = Vector2(1.25, 0.8)
	main.fx.blood(center(), push_dir, 4)
	main.fx.number(center() + Vector2(0, -10), int(round(amount)))
	if hp <= 0.0:
		die(push_dir)


func die(push_dir := Vector2.ZERO) -> void:
	if dead:
		return
	dead = true
	main.fx.blood(global_position, push_dir, 12)
	main.stains.add(global_position, body_scale / 2.0)
	if main.corpses < 40:
		_spawn_corpse(push_dir)
	died.emit(self)
	queue_free()


func _spawn_corpse(push_dir: Vector2) -> void:
	main.corpses += 1
	var corpse := Sprite2D.new()
	corpse.process_mode = Node.PROCESS_MODE_PAUSABLE
	corpse.texture = sprite.texture
	corpse.hframes = 4
	corpse.vframes = 4
	corpse.frame = sprite.frame
	corpse.offset = sprite.offset
	corpse.global_position = global_position
	corpse.scale = sprite.scale
	corpse.z_index = -4
	corpse.modulate = Color(2, 2, 2)
	main.add_child(corpse)
	var m = main
	var tw := corpse.create_tween().set_parallel()
	var side := 1.0 if push_dir.x >= 0.0 else -1.0
	tw.tween_property(corpse, "rotation", side * PI / 2.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(corpse, "modulate", Color(0.55, 0.6, 0.5, 1.0), 0.35)
	tw.chain().tween_property(corpse, "modulate:a", 0.0, 0.6).set_delay(0.6)
	tw.chain().tween_callback(func():
		m.corpses -= 1
		corpse.queue_free())


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, radius + 4.0, Color(0, 0, 0, 0.3))


func _ease_out_back(x: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)
