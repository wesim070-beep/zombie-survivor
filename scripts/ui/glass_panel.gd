extends ColorRect
## Un panneau en verre dépoli (voir shaders/glass.gdshader).

const SHADER := preload("res://shaders/glass.gdshader")

var radius := 18.0
var tint := Color(0.07, 0.08, 0.10, 0.55)
var blur := 6.0
## light = true : panneau translucide SANS flou (beaucoup plus rapide).
## Utilisé pour l'interface pendant le jeu ; le vrai flou reste dans les menus.
var light := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if light:
		color = Color(0, 0, 0, 0)
		queue_redraw()
		resized.connect(queue_redraw)
		return
	color = Color.WHITE
	var m := ShaderMaterial.new()
	m.shader = SHADER
	material = m
	_update()
	resized.connect(_update)


func _draw() -> void:
	if not light:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(tint.r, tint.g, tint.b, clampf(tint.a + 0.22, 0.0, 0.92))
	sb.set_corner_radius_all(int(radius))
	sb.border_color = Color(1, 1, 1, 0.14)
	sb.set_border_width_all(1)
	sb.anti_aliasing = true
	draw_style_box(sb, Rect2(Vector2.ZERO, size))


func _update() -> void:
	if light:
		queue_redraw()
		return
	var m := material as ShaderMaterial
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("blur", blur)
