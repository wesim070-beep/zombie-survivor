extends Node2D
## Tous les effets (gouttes de sang, poussière, chiffres de dégâts) dessinés par
## UN SEUL nœud, au lieu d'un nœud par effet : beaucoup plus rapide.

const Fonts := preload("res://scripts/ui/theme_fonts.gd")
const DROP_LIFE := 0.45
const NUM_LIFE := 0.65
const MAX_NUMBERS := 60

var drops := []    # [pos, vel, size, t, color]
var numbers := []  # [pos, amount, t, drift, color]
var font: Font


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 40
	font = Fonts.font(700)


func blood(pos: Vector2, dir: Vector2, count: int, color := Color(0.55, 0.08, 0.08)) -> void:
	for i in count:
		var v := Vector2.RIGHT.rotated(randf() * TAU)
		if dir != Vector2.ZERO:
			v = (v * 0.6 + dir.normalized()).normalized()
		drops.append([pos, v * randf_range(80, 280), randf_range(1.5, 4.0), 0.0, color])


func number(pos: Vector2, amount: int, color := Color.WHITE) -> void:
	if numbers.size() >= MAX_NUMBERS:
		numbers.pop_front()
	numbers.append([pos, amount, 0.0, randf_range(-18, 18), color])


func _physics_process(delta: float) -> void:
	var damp := exp(-delta * 7.0)
	for i in range(drops.size() - 1, -1, -1):
		var d = drops[i]
		d[3] += delta
		if d[3] > DROP_LIFE:
			drops.remove_at(i)
			continue
		d[0] += d[1] * delta
		d[1] *= damp
	for i in range(numbers.size() - 1, -1, -1):
		numbers[i][2] += delta
		if numbers[i][2] > NUM_LIFE:
			numbers.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for d in drops:
		var k: float = 1.0 - d[3] / DROP_LIFE
		draw_circle(d[0], d[2] * k, Color(d[4], k))
	for n in numbers:
		var p: float = n[2] / NUM_LIFE
		var e := 1.0 - pow(1.0 - p, 3.0)
		var pop := 1.0 + 0.6 * exp(-n[2] * 18.0)
		var alpha := 1.0 - smoothstep(0.55, 1.0, p)
		var size := int(18 * pop)
		var text := str(n[1])
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var pos: Vector2 = n[0] + Vector2(n[3] * e - w / 2.0, -42.0 * e)
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, 0.6 * alpha))
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(n[4], alpha))
