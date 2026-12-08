extends Node2D
## Les taches de sang au sol, toutes dessinées par un seul nœud.

const LIFE := 7.0
const MAX := 140
var stains := []   # [pos, [[offset, r], ...], t]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = -5


func add(pos: Vector2, size := 1.0) -> void:
	if stains.size() >= MAX:
		stains.pop_front()
	var blobs := []
	for i in 6:
		blobs.append([Vector2(randf_range(-14, 14), randf_range(-8, 8)) * size, randf_range(4, 11) * size])
	stains.append([pos, blobs, 0.0])


func _physics_process(delta: float) -> void:
	var changed := false
	for i in range(stains.size() - 1, -1, -1):
		var s = stains[i]
		s[2] += delta
		if s[2] > LIFE:
			stains.remove_at(i)
			changed = true
		elif s[2] < 0.2 or s[2] > LIFE - 1.5:
			changed = true
	if changed:
		queue_redraw()


func _draw() -> void:
	for s in stains:
		var a := 0.55 * clampf((LIFE - s[2]) / 1.5, 0.0, 1.0) * clampf(s[2] / 0.15, 0.0, 1.0)
		var col := Color(0.36, 0.05, 0.05, a)
		for b in s[1]:
			draw_set_transform(s[0] + b[0], 0.0, Vector2(1.0, 0.6))
			draw_circle(Vector2.ZERO, b[1], col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
