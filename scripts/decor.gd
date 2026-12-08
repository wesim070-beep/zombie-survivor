extends Node2D
## Le décor, créé par zones de 600 px autour de toi (toujours pareil au même endroit).
## - Les petites choses au sol (herbes, fleurs, os, flaques) sont dessinées d'un coup
##   par zone : très rapide.
## - Les gros objets sont des sprites triés en profondeur.
## - Arbres, rochers et bûches sont solides : tu ne peux pas passer à travers
##   et les zombies les contournent.

const CHUNK := 600.0
const RADIUS := 2

# nom : [min, max, type, rayon de collision (0 = traversable)]
# type : "flat" = dessiné au sol, "sprite" = objet trié en profondeur
const TABLE := {
	"tuft": [18, 30, "flat", 0.0],
	"flowers": [3, 8, "flat", 0.0],
	"bones": [0, 1, "flat", 0.0],
	"skull": [0, 1, "flat", 0.0],
	"puddle": [0, 1, "flat", 0.0],
	"rock": [1, 4, "sprite", 12.0],
	"rock_big": [0, 1, "sprite", 24.0],
	"bush": [1, 3, "sprite", 0.0],
	"tree": [0, 2, "sprite", 14.0],
	"dead_tree": [0, 1, "sprite", 10.0],
	"log": [0, 1, "sprite", 15.0],
}

var textures := {}
var chunks := {}
var tall := []
var player
var main


class FlatLayer extends Node2D:
	var items := []  # [texture, position, flip]
	func _draw() -> void:
		for it in items:
			var tex: Texture2D = it[0]
			var size := tex.get_size() * 2.0
			var rect := Rect2(it[1] - Vector2(size.x / 2.0, size.y), size)
			if it[2]:
				rect = Rect2(rect.position + Vector2(size.x, 0), Vector2(-size.x, size.y))
			draw_texture_rect(tex, rect, false)


func _ready() -> void:
	y_sort_enabled = true
	for n in TABLE.keys():
		textures[n] = load("res://assets/decor_%s.png" % n)
	player = get_tree().get_first_node_in_group("player")
	main = get_tree().get_first_node_in_group("main")


func _process(_delta: float) -> void:
	if player == null:
		return
	var c := Vector2i(floori(player.global_position.x / CHUNK), floori(player.global_position.y / CHUNK))
	for x in range(c.x - RADIUS, c.x + RADIUS + 1):
		for y in range(c.y - RADIUS, c.y + RADIUS + 1):
			var key := Vector2i(x, y)
			if not chunks.has(key):
				_make_chunk(key)
	for key in chunks.keys():
		if absi(key.x - c.x) > RADIUS + 1 or absi(key.y - c.y) > RADIUS + 1:
			for n in chunks[key]:
				n.queue_free()
			chunks.erase(key)
			main.obstacles.remove_chunk(key)

	# Arbres transparents quand le joueur est derrière
	var p: Vector2 = player.global_position
	for i in range(tall.size() - 1, -1, -1):
		var s = tall[i]
		if not is_instance_valid(s):
			tall.remove_at(i)
			continue
		var behind: bool = absf(p.x - s.global_position.x) < s.get_meta("w") and p.y < s.global_position.y - 8.0 and p.y > s.global_position.y - s.get_meta("h")
		var target_a := 0.45 if behind else 1.0
		if absf(s.modulate.a - target_a) > 0.01:
			s.modulate.a = lerpf(s.modulate.a, target_a, 0.2)


func _make_chunk(key: Vector2i) -> void:
	var nodes := []
	var flat := FlatLayer.new()
	flat.z_index = -8
	add_child(flat)
	nodes.append(flat)
	var holder := Node2D.new()
	holder.y_sort_enabled = true
	add_child(holder)
	nodes.append(holder)
	var body := StaticBody2D.new()   # les collisions du joueur pour toute la zone
	body.collision_layer = 4
	body.collision_mask = 0
	add_child(body)
	nodes.append(body)
	chunks[key] = nodes

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var origin := Vector2(key) * CHUNK
	for n in TABLE.keys():
		var t: Array = TABLE[n]
		for i in rng.randi_range(t[0], t[1]):
			var pos := origin + Vector2(rng.randf() * CHUNK, rng.randf() * CHUNK)
			var flip := rng.randf() < 0.5
			var r: float = t[3]
			if r > 0.0 and pos.length() < 220.0:
				continue  # départ dégagé
			var tex: Texture2D = textures[n]
			if t[2] == "flat":
				flat.items.append([tex, pos, flip])
				continue
			var s := Sprite2D.new()
			s.texture = tex
			s.scale = Vector2(2, 2)
			s.position = pos
			s.flip_h = flip
			s.offset = Vector2(0, -tex.get_height() / 2.0 + 1.0)
			holder.add_child(s)
			if tex.get_height() > 40:
				s.set_meta("w", tex.get_width())
				s.set_meta("h", tex.get_height() * 2.0)
				tall.append(s)
			if r > 0.0:
				var centers := [pos + Vector2(0, -4)]
				if n == "log":  # une bûche est longue : 3 cercles
					centers = [pos + Vector2(-18, -6), pos + Vector2(0, -6), pos + Vector2(18, -6)]
					r = 11.0
				for cpos in centers:
					var shape := CollisionShape2D.new()
					var circle := CircleShape2D.new()
					circle.radius = r
					shape.shape = circle
					shape.position = cpos
					body.add_child(shape)
					main.obstacles.add(key, cpos, r)
	flat.queue_redraw()
