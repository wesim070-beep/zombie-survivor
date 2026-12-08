extends Control
## Contrôles tactiles (téléphone / tablette) :
##  - joystick gauche : se déplacer
##  - joystick droit  : viser (l'arme tire toute seule quand un zombie est dans la ligne)
##  - bouton pause en haut au centre
## Taille et position réglables dans Menu > Paramètres (sauvegardées par orientation).
## Mode "flottant" : le joystick apparaît là où tu poses le pouce (moitié gauche / droite).

signal pause_pressed

const Save := preload("res://scripts/meta/save.gd")
const BASE_RADIUS := 70.0

var move_vec := Vector2.ZERO
var aim_vec := Vector2.ZERO
var touches := {}       # index du doigt -> {side, origin, pos}
var radius := BASE_RADIUS
var floating := false
var centers := {"L": Vector2.ZERO, "R": Vector2.ZERO}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Screen.changed.connect(reload_settings)
	reload_settings()


func reload_settings() -> void:
	radius = BASE_RADIUS * float(Save.get_value("joy_size"))
	floating = bool(Save.get_value("joy_float"))
	var pos := Save.joy_positions(Screen.portrait)
	for side in ["L", "R"]:
		centers[side] = Vector2(pos[side][0], pos[side][1]) * Screen.size
	touches.clear()
	_update()


func pause_rect() -> Rect2:
	if Screen.portrait:
		# en vertical : entre le panneau de vie (à gauche) et le chrono (à droite)
		var x := (350.0 + Screen.size.x - 220.0) / 2.0
		return Rect2(x - 30.0, 30, 60, 44)
	return Rect2(Screen.size.x / 2.0 - 30.0, 14, 60, 44)


func _input(event: InputEvent) -> void:
	if get_tree().paused:
		if not touches.is_empty():
			touches.clear()
			_update()
		return
	if event is InputEventScreenTouch:
		var p: Vector2 = event.position
		if event.pressed:
			if pause_rect().grow(12).has_point(p):
				pause_pressed.emit()
				return
			var side := _side_for(p)
			if side == "":
				return
			for t in touches.values():
				if t.side == side:
					return
			var origin: Vector2 = p if floating else centers[side]
			touches[event.index] = {"side": side, "origin": origin, "pos": p}
		else:
			touches.erase(event.index)
		_update()
	elif event is InputEventScreenDrag:
		if touches.has(event.index):
			touches[event.index].pos = event.position
			_update()


## Quel joystick ce doigt contrôle-t-il ?
func _side_for(p: Vector2) -> String:
	if floating:
		return "L" if p.x < Screen.size.x / 2.0 else "R"
	# Fixe : il faut toucher près du joystick (zone généreuse)
	var best := ""
	var best_d := radius * 2.0
	for side in ["L", "R"]:
		var d: float = p.distance_to(centers[side])
		if d < best_d:
			best_d = d
			best = side
	return best


func _update() -> void:
	move_vec = Vector2.ZERO
	aim_vec = Vector2.ZERO
	for t in touches.values():
		var v: Vector2 = t.pos - t.origin
		if t.side == "L":
			move_vec = v.limit_length(radius) / radius
			if move_vec.length() < 0.12:
				move_vec = Vector2.ZERO
		elif v.length() > 10.0:
			aim_vec = v.normalized()
	queue_redraw()


func _draw() -> void:
	draw_joystick_hud(self, centers, radius, touches, floating)
	var pr := pause_rect()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.35)
	sb.set_corner_radius_all(22)
	sb.anti_aliasing = true
	draw_style_box(sb, pr)
	draw_rect(Rect2(pr.position + Vector2(22, 13), Vector2(5, 18)), Color(1, 1, 1, 0.9))
	draw_rect(Rect2(pr.position + Vector2(33, 13), Vector2(5, 18)), Color(1, 1, 1, 0.9))


## Dessin des deux joysticks (utilisé aussi par l'éditeur des paramètres)
static func draw_joystick_hud(c: CanvasItem, ctr: Dictionary, r: float, active: Dictionary, is_floating: bool) -> void:
	var shown := {"L": false, "R": false}
	for t in active.values():
		shown[t.side] = true
		var knob: Vector2 = t.origin + (t.pos - t.origin).limit_length(r)
		c.draw_circle(t.origin, r, Color(1, 1, 1, 0.10))
		c.draw_arc(t.origin, r, 0, TAU, 48, Color(1, 1, 1, 0.35), 2.0)
		c.draw_circle(knob, r * 0.42, Color(1, 1, 1, 0.45) if t.side == "L" else Color(1, 0.4, 0.35, 0.55))
	for side in ["L", "R"]:
		if shown[side]:
			continue
		var col := Color(1, 1, 1) if side == "L" else Color(1, 0.4, 0.35)
		var a := 0.12 if is_floating else 0.22
		c.draw_circle(ctr[side], r, Color(col, a * 0.4))
		c.draw_arc(ctr[side], r, 0, TAU, 48, Color(col, a + 0.08), 2.0)
		c.draw_circle(ctr[side], r * 0.38, Color(col, a))
