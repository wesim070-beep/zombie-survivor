extends Control
## L'ouverture d'un coffre : il tremble de plus en plus, s'ouvre dans un éclair,
## des rayons de la couleur de la rareté tournent derrière, et l'objet surgit.

signal finished(equip: bool)

const Fonts := preload("res://scripts/ui/theme_fonts.gd")
const Kit := preload("res://scripts/ui/kit.gd")
const Spring := preload("res://scripts/ui/spring.gd")
const Items := preload("res://scripts/meta/items_data.gd")

const SHAKE_TIME := 1.4

var chest: Dictionary
var item: Dictionary
var duplicate := false
var refund := 0
var t := 0.0
var opened := false
var color := Color.WHITE

var chest_tex: TextureRect
var item_tex: TextureRect
var info: Control
var item_spring = Spring.new(0.0, 0.6, 0.5)   # gros rebond pour la révélation
var info_spring = Spring.new(0.0, 1.0, 0.4)
var fade_spring = Spring.new(0.0, 1.0, 0.25)
var closing := false
var close_equip := false


func setup(c: Dictionary, it: Dictionary, dup: bool, ref: int) -> void:
	chest = c
	item = it
	duplicate = dup
	refund = ref
	color = Items.RARITIES[it.rarity].color


var frame: Control   # contenu conçu en 1280x720, réduit si l'écran est plus petit (vertical)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.82)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	frame = Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var rays := Control.new()   # rayons et éclair, au-dessus du fond sombre
	rays.size = Vector2(1280, 720)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.draw.connect(func(): _draw_rays(rays))
	rays.name = "Rays"
	frame.add_child(rays)
	chest_tex = Kit.icon(load("res://assets/items/chest_%s_closed.png" % chest.id), Vector2(640 - 104, 300 - 96), Vector2(208, 192))
	chest_tex.pivot_offset = Vector2(104, 192)
	frame.add_child(chest_tex)
	item_tex = Kit.icon(Items.icon(item.id), Vector2(640 - 80, 170 - 80), Vector2(160, 160))
	item_tex.pivot_offset = Vector2(80, 80)
	item_tex.scale = Vector2.ZERO
	frame.add_child(item_tex)

	info = Control.new()
	info.position = Vector2(0, 0)
	info.size = Vector2(1280, 720)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.modulate.a = 0.0
	frame.add_child(info)
	var r: Dictionary = Items.RARITIES[item.rarity]
	var rl := Fonts.label(r.name.to_upper(), 16, 800, color, 2)
	rl.position = Vector2(0, 430)
	rl.size = Vector2(1280, 24)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_child(rl)
	var nl := Fonts.label(item.name, 44, 800, Fonts.LABEL, -2)
	nl.position = Vector2(0, 454)
	nl.size = Vector2(1280, 56)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_child(nl)
	var sl := Fonts.label("%s  ·  %s" % [Items.SLOTS[item.slot], Items.describe(item).replace("\n", "  ·  ")], 16, 500, Fonts.SECONDARY)
	sl.position = Vector2(0, 512)
	sl.size = Vector2(1280, 24)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_child(sl)
	var tag := Fonts.label("Doublon : +%d pièces" % refund if duplicate else "NOUVEAU !", 15, 800, Fonts.YELLOW if duplicate else Fonts.GREEN, 1)
	tag.position = Vector2(0, 545)
	tag.size = Vector2(1280, 20)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_child(tag)
	var ok := Kit.button("Super !", Color(1, 1, 1, 0.14), Vector2(180, 50), 17)
	ok.pressed.connect(func(): _finish(false))
	info.add_child(ok)
	if not duplicate:
		var eq := Kit.button("Équiper", Fonts.BLUE, Vector2(180, 50), 17)
		eq.position = Vector2(650, 590)
		eq.pressed.connect(func(): _finish(true))
		info.add_child(eq)
		ok.position = Vector2(450, 590)
	else:
		ok.position = Vector2(550, 590)
	modulate.a = 0.0
	fade_spring.target = 1.0
	refit()


func refit() -> void:
	# en vertical, on agrandit un peu le cadre (moins de vide) puis on l'ajuste à l'écran
	Screen.fit(frame, Vector2(1280, 720), 0.0 if Screen.portrait else 24.0)
	if Screen.portrait:
		var k := minf((Screen.size.x + 300.0) / 1280.0, 1.0)
		frame.scale = Vector2(k, k)
		frame.position = (Screen.size - Vector2(1280, 720) * k) / 2.0


func _finish(equip: bool) -> void:
	if closing or not opened:
		return
	closing = true
	close_equip = equip
	fade_spring.target = 0.0


func _process(delta: float) -> void:
	t += delta
	modulate.a = clampf(fade_spring.step(delta), 0.0, 1.0)
	if closing and modulate.a < 0.02:
		finished.emit(close_equip)
		queue_free()
		return
	if not opened:
		# Le coffre tremble de plus en plus fort
		var k := t / SHAKE_TIME
		chest_tex.rotation = sin(t * (20.0 + 30.0 * k)) * 0.12 * k
		chest_tex.scale = Vector2.ONE * (1.0 + 0.12 * k)
		if t >= SHAKE_TIME:
			opened = true
			chest_tex.texture = load("res://assets/items/chest_%s_open.png" % chest.id)
			chest_tex.rotation = 0.0
			chest_tex.scale = Vector2(1.15, 0.9)
			item_spring.target = 1.0
			info_spring.target = 1.0
	else:
		chest_tex.scale = chest_tex.scale.lerp(Vector2.ONE, 1.0 - exp(-delta * 10.0))
		item_tex.scale = Vector2.ONE * maxf(0.0, item_spring.step(delta))
		item_tex.rotation = sin(t * 2.0) * 0.06
		var a: float = info_spring.step(delta)
		info.modulate.a = clampf(a, 0.0, 1.0)
		info.position.y = (1.0 - a) * 20.0
	frame.get_node("Rays").queue_redraw()


func _draw_rays(c: Control) -> void:
	if not opened:
		# lueur qui monte pendant le tremblement
		var k := t / SHAKE_TIME
		c.draw_circle(Vector2(640, 260), 120.0 * k, Color(color, 0.12 * k))
		return
	var since := t - SHAKE_TIME
	var center := Vector2(640, 170)
	# Rayons qui tournent
	var n := 16
	var len := 420.0 * minf(since * 3.0, 1.0)
	for i in n:
		var a := t * 0.4 + TAU * i / n
		var w := 0.09
		var pts := PackedVector2Array([center, center + Vector2.RIGHT.rotated(a - w) * len, center + Vector2.RIGHT.rotated(a + w) * len])
		c.draw_colored_polygon(pts, Color(color, 0.16 if i % 2 == 0 else 0.08))
	# Halo
	for i in 6:
		c.draw_circle(center, 120.0 - i * 16.0, Color(color, 0.05 + i * 0.03))
	# Éclair à l'ouverture
	var flash := maxf(0.0, 1.0 - since * 3.0)
	if flash > 0.0:
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(1, 1, 1, flash * 0.7))
