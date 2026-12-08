extends Node2D
## La bulle du bouclier autour du joueur : elle apparaît en douceur,
## s'illumine et éclate en morceaux quand elle bloque un coup.

const SHADER := preload("res://shaders/shield.gdshader")
const SIZE := Vector2(74, 92)

var active := false
var strength := 0.0
var flash := 0.0
var shards := []   # [pos, vel, rot, t]


var bubble := Node2D.new()   # la bulle (avec le shader), séparée des éclats


func _ready() -> void:
	position = Vector2(0, -30)
	z_index = 5
	var m := ShaderMaterial.new()
	m.shader = SHADER
	bubble.material = m
	bubble.draw.connect(_draw_bubble)
	add_child(bubble)


func set_active(on: bool) -> void:
	active = on


func burst() -> void:
	flash = 1.0
	shards.clear()
	for i in 14:
		var a := randf() * TAU
		shards.append([Vector2(cos(a) * SIZE.x / 2.0, sin(a) * SIZE.y / 2.0), Vector2(cos(a), sin(a)) * randf_range(120, 260), randf() * TAU, 0.0])


func _process(delta: float) -> void:
	global_rotation = 0.0
	strength = lerpf(strength, 1.0 if active else 0.0, 1.0 - exp(-delta * (10.0 if active else 18.0)))
	flash = maxf(0.0, flash - delta * 3.0)
	for s in shards:
		s[0] += s[1] * delta
		s[1] *= exp(-delta * 4.0)
		s[3] += delta
	shards = shards.filter(func(s): return s[3] < 0.5)
	var m := bubble.material as ShaderMaterial
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("flash", flash)
	bubble.queue_redraw()
	queue_redraw()


func _draw_bubble() -> void:
	if strength > 0.01 or flash > 0.0:
		var sc := 0.9 + 0.1 * strength + flash * 0.15
		bubble.draw_rect(Rect2(-SIZE * sc / 2.0, SIZE * sc), Color.WHITE)


func _draw() -> void:
	for s in shards:
		var k: float = 1.0 - s[3] / 0.5
		var pts := PackedVector2Array([Vector2(0, -5), Vector2(4, 3), Vector2(-4, 3)])
		for i in 3:
			pts[i] = s[0] + pts[i].rotated(s[2] + s[3] * 8.0) * k
		draw_colored_polygon(pts, Color(0.7, 0.9, 1.0, k))
