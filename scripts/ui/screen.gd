extends Node
## Gestion de l'écran (chargé automatiquement au démarrage, nom global : Screen).
## Téléphone tenu droit  -> le jeu passe en 720 x 1280 (vertical)
## Téléphone couché / PC -> 1280 x 720 (horizontal)
## Tous les menus écoutent le signal "changed" pour se réorganiser.

signal changed

var size := Vector2(1280, 720)   # taille visible, en unités du jeu
var portrait := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.size_changed.connect(_update)
	_update()


func _update() -> void:
	var win := get_window()
	var w := Vector2(win.size)
	var p := w.y > w.x
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_size = Vector2i(720, 1280) if p else Vector2i(1280, 720)
	var new_size := win.get_visible_rect().size
	if new_size.x <= 0.0 or new_size.y <= 0.0:
		new_size = Vector2(720, 1280) if p else Vector2(1280, 720)
	if p != portrait or new_size != size:
		portrait = p
		size = new_size
		changed.emit()


## Met un bloc conçu pour une taille "design" au centre de l'écran, en le
## réduisant si l'écran est trop petit (ex : un écran de 1280 de large sur un iPhone vertical).
func fit(c: Control, design: Vector2, margin := 24.0) -> float:
	var k := minf(1.0, minf((size.x - margin * 2.0) / design.x, (size.y - margin * 2.0) / design.y))
	c.size = design
	c.pivot_offset = Vector2.ZERO
	c.scale = Vector2(k, k)
	c.position = (size - design * k) / 2.0
	return k
