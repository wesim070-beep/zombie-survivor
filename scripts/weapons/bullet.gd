extends Node2D
## Une balle : elle part dans la direction visée et touche à coup sûr le zombie
## visé (elle dévie un peu vers lui). Si la cible meurt avant, elle continue tout
## droit et peut toucher un autre zombie DEVANT elle. Les balles perforantes
## continuent vers le zombie suivant dans leur direction.

var target: Node = null
var velocity := Vector2.ZERO
var speed := 900.0
var damage := 10.0
var max_distance := 400.0
var pierce := 0
var color := Color(1, 0.9, 0.4)
var main

var traveled := 0.0
var already_hit := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 30
	main = get_tree().get_first_node_in_group("main")


func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target) or target.dead:
		target = _ahead(maxf(150.0, max_distance - traveled))
	if target != null:
		var to_t: Vector2 = target.center() - global_position
		var d := to_t.length()
		if d < speed * delta + target.radius:
			_impact(target)
			return
		velocity = to_t / d * speed
	elif velocity == Vector2.ZERO:
		queue_free()
		return
	var step := velocity * delta
	position += step
	rotation = velocity.angle()
	traveled += step.length()
	if traveled > max_distance * 1.6:
		queue_free()


func _impact(z: Node) -> void:
	global_position = z.center()
	z.hit(damage, velocity, 120.0)
	already_hit[z.get_instance_id()] = true
	pierce -= 1
	if pierce < 0:
		queue_free()
		return
	target = _ahead(260.0)
	if target == null:
		queue_free()


## Le zombie le plus proche DEVANT la balle (cône de 25°), ou null
func _ahead(r: float) -> Node:
	if velocity == Vector2.ZERO:
		return null
	var best: Node = null
	var best_d := r
	for z in main.grid.query(global_position, r):
		if z.dead or already_hit.has(z.get_instance_id()):
			continue
		var to_z: Vector2 = z.center() - global_position
		var d := to_z.length()
		if d < best_d and absf(velocity.angle_to(to_z)) < deg_to_rad(25.0):
			best_d = d
			best = z
	return best


func _draw() -> void:
	draw_line(Vector2(-16, 0), Vector2(4, 0), Color(color, 0.35), 6.0)
	draw_line(Vector2(-14, 0), Vector2(4, 0), color, 3.0)
