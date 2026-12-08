extends Control
## Barre en forme de pilule qui glisse en douceur vers sa valeur.
## Quand elle baisse, une "trace" claire reste un instant puis rattrape (comme sur iOS).

var color := Color("#FF453A")
var target := 1.0
var shown := 1.0
var ghost := 1.0
var ghost_delay := 0.0
var _track := StyleBoxFlat.new()
var _fill := StyleBoxFlat.new()
var _ghost := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for sb in [_track, _fill, _ghost]:
		sb.anti_aliasing = true
	_track.bg_color = Color(1, 1, 1, 0.14)
	_ghost.bg_color = Color(1, 1, 1, 0.55)


func set_ratio(r: float, instant := false) -> void:
	r = clampf(r, 0.0, 1.0)
	if r < target:
		ghost_delay = 0.35
	target = r
	if instant:
		shown = r
		ghost = r


func _process(delta: float) -> void:
	# Lissage exponentiel = ressort critique : pas de rebond, arrivée en douceur
	shown = lerpf(shown, target, 1.0 - exp(-delta * 14.0))
	if ghost_delay > 0.0:
		ghost_delay -= delta
	elif ghost > shown:
		ghost = lerpf(ghost, shown, 1.0 - exp(-delta * 7.0))
	if ghost < shown:
		ghost = shown
	queue_redraw()


func _draw() -> void:
	var r := int(size.y / 2.0)
	for sb in [_track, _fill, _ghost]:
		sb.set_corner_radius_all(r)
	_fill.bg_color = color
	draw_style_box(_track, Rect2(Vector2.ZERO, size))
	if ghost > shown + 0.002:
		draw_style_box(_ghost, Rect2(0, 0, maxf(size.x * ghost, size.y), size.y))
	if shown > 0.002:
		draw_style_box(_fill, Rect2(0, 0, maxf(size.x * shown, size.y), size.y))
