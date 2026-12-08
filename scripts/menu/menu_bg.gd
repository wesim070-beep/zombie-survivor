extends Node2D
## Fond animé du menu : la caméra glisse lentement sur le monde
## et quelques zombies passent au loin.

var t := 0.0
var walkers := []   # [sprite, vitesse]


func _ready() -> void:
	for i in 7:
		var s := Sprite2D.new()
		s.texture = load(["res://assets/zombie_sheet.png", "res://assets/runner_sheet.png", "res://assets/tank_sheet.png"][i % 3])
		s.hframes = 4
		s.vframes = 4
		s.scale = Vector2(2, 2)
		s.modulate = Color(0.75, 0.8, 0.75)
		s.position = Vector2(randf_range(-700, 700), randf_range(-300, 340))
		add_child(s)
		walkers.append([s, randf_range(25, 45) * (1 if i % 2 == 0 else -1)])


func _process(delta: float) -> void:
	t += delta
	$Camera2D.position = Vector2(t * 18.0, sin(t * 0.2) * 40.0)
	for w in walkers:
		var s: Sprite2D = w[0]
		s.position.x += w[1] * delta
		var cam: Vector2 = $Camera2D.position
		if s.position.x - cam.x > 760:
			s.position.x = cam.x - 760
		elif s.position.x - cam.x < -760:
			s.position.x = cam.x + 760
		s.frame = (2 if w[1] > 0 else 1) * 4 + int(t * 6.0 + s.position.y) % 4
