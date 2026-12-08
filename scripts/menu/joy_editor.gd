extends Control
## Éditeur des joysticks : glisse-les avec le doigt (ou la souris) où tu veux,
## règle leur taille. Réglage enregistré séparément pour l'écran vertical et horizontal.

signal closed

const Fonts := preload("res://scripts/ui/theme_fonts.gd")
const Kit := preload("res://scripts/ui/kit.gd")
const Save := preload("res://scripts/meta/save.gd")
const Touch := preload("res://scripts/ui/touch_controls.gd")

var centers := {"L": Vector2.ZERO, "R": Vector2.ZERO}
var size_k := 1.0
var dragging := ""
var panel: Control
var size_label: Label
var slider: HSlider
var orient_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_k = float(Save.get_value("joy_size"))
	_load_positions()

	panel = Kit.glass(Vector2.ZERO, Vector2(560, 200), 24.0, Color(0.1, 0.11, 0.14, 0.85), 10.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	var t := Fonts.label("Joysticks", 26, 800, Fonts.LABEL, -1)
	t.position = Vector2(22, 16)
	panel.add_child(t)
	orient_label = Fonts.label("", 13, 500, Fonts.SECONDARY)
	orient_label.position = Vector2(22, 54)
	orient_label.size = Vector2(520, 36)
	orient_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(orient_label)
	size_label = Fonts.label("", 14, 600, Fonts.LABEL)
	size_label.position = Vector2(22, 100)
	panel.add_child(size_label)
	slider = HSlider.new()
	slider.min_value = 0.6
	slider.max_value = 1.6
	slider.step = 0.05
	slider.value = size_k
	slider.position = Vector2(150, 98)
	slider.size = Vector2(380, 24)
	slider.focus_mode = Control.FOCUS_NONE
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.18)
	track.set_corner_radius_all(4)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	var fill := StyleBoxFlat.new()
	fill.bg_color = Fonts.BLUE
	fill.set_corner_radius_all(4)
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	slider.value_changed.connect(func(v):
		size_k = v
		_refresh())
	panel.add_child(slider)
	var reset := Kit.button("Par défaut", Color(1, 1, 1, 0.14), Vector2(160, 46), 15)
	reset.position = Vector2(22, 140)
	reset.pressed.connect(_reset)
	panel.add_child(reset)
	var done := Kit.button("Terminé", Fonts.BLUE, Vector2(160, 46), 15)
	done.position = Vector2(378, 140)
	done.pressed.connect(_done)
	panel.add_child(done)
	Screen.changed.connect(refit)
	refit()


func _load_positions() -> void:
	var pos := Save.joy_positions(Screen.portrait)
	for side in ["L", "R"]:
		centers[side] = Vector2(pos[side][0], pos[side][1]) * Screen.size


func refit() -> void:
	_load_positions()
	var k := minf(1.0, (Screen.size.x - 24.0) / 560.0)
	panel.scale = Vector2(k, k)
	panel.position = Vector2((Screen.size.x - 560.0 * k) / 2.0, 70)
	_refresh()


func _refresh() -> void:
	size_label.text = "Taille : %d %%" % int(round(size_k * 100))
	orient_label.text = "Glisse les deux ronds où tu veux. Réglage pour l'écran %s (tourne le téléphone pour régler l'autre)." % ("VERTICAL" if Screen.portrait else "HORIZONTAL")
	queue_redraw()


func _pause_rect() -> Rect2:
	if Screen.portrait:
		var x := (350.0 + Screen.size.x - 220.0) / 2.0
		return Rect2(x - 30.0, 30, 60, 44)
	return Rect2(Screen.size.x / 2.0 - 30.0, 14, 60, 44)


func _radius() -> float:
	return Touch.BASE_RADIUS * size_k


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = ""
			var best := _radius() * 1.6
			for side in ["L", "R"]:
				var d: float = event.position.distance_to(centers[side])
				if d < best:
					best = d
					dragging = side
		else:
			dragging = ""
	elif event is InputEventMouseMotion and dragging != "":
		var r := _radius()
		centers[dragging] = event.position.clamp(Vector2(r, r), Screen.size - Vector2(r, r))
		queue_redraw()


func _reset() -> void:
	var d: Dictionary = Save.DEFAULT.joy_pos["portrait" if Screen.portrait else "landscape"]
	for side in ["L", "R"]:
		centers[side] = Vector2(d[side][0], d[side][1]) * Screen.size
	size_k = 1.0
	slider.value = 1.0
	_refresh()


func _done() -> void:
	var pos := {}
	for side in ["L", "R"]:
		var n: Vector2 = centers[side] / Screen.size
		pos[side] = [snappedf(n.x, 0.001), snappedf(n.y, 0.001)]
	Save.set_joy_positions(Screen.portrait, pos)
	Save.set_value("joy_size", size_k)
	closed.emit()
	queue_free()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Screen.size), Color(0, 0, 0, 0.55))
	# repère du bouton pause et des bords
	var pr: Rect2 = _pause_rect()
	draw_rect(pr, Color(1, 1, 1, 0.12))
	Touch.draw_joystick_hud(self, centers, _radius(), {}, false)
	for side in ["L", "R"]:
		var l := "Bouger" if side == "L" else "Viser"
		var f := Fonts.font(700)
		var w := f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string(f, centers[side] + Vector2(-w / 2.0, _radius() + 26.0), l, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.85))
