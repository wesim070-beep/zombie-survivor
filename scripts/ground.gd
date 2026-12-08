extends Node2D
## Sol infini : un grand rectangle qui suit la caméra. Le shader calcule
## l'herbe et la terre selon la position dans le monde, donc rien ne se répète.

const SHADER := preload("res://shaders/ground.gdshader")
var half := Vector2(700, 420)   # moitié de l'écran + marge (s'adapte au vertical)


func _ready() -> void:
	z_index = -10
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("grass_tex", preload("res://assets/ground_grass.png"))
	m.set_shader_parameter("dirt_tex", preload("res://assets/ground_dirt.png"))
	m.set_shader_parameter("noise_tex", preload("res://assets/ground_noise.png"))
	material = m


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		position = cam.get_screen_center_position().floor()
	var h: Vector2 = Screen.size / 2.0 + Vector2(60, 60)
	if h != half:
		half = h
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-half, half * 2.0), Color.WHITE)
