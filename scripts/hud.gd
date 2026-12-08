extends CanvasLayer
## L'interface, façon Apple : verre dépoli, barres en pilule, police et couleurs
## système, ressorts pour les animations. Contient aussi l'écran de choix du perso.

signal upgrade_chosen(option: Dictionary)
signal character_chosen(character: Dictionary)
signal restart_requested
signal menu_requested
signal resume_requested
signal quit_requested

const Fonts := preload("res://scripts/ui/theme_fonts.gd")
const Glass := preload("res://scripts/ui/glass_panel.gd")
const PillBar := preload("res://scripts/ui/pill_bar.gd")
const Spring := preload("res://scripts/ui/spring.gd")
const Save := preload("res://scripts/meta/save.gd")

const CAT_COLORS := {
	"NOUVELLE ARME": Fonts.ORANGE,
	"ARME": Fonts.RED,
	"PERSO": Fonts.GREEN,
	"POUVOIR": Fonts.PURPLE,
}


## Un écran de cartes à choisir (level-up ou choix du perso)
class Deck:
	var screen: Control
	var box: HBoxContainer
	var title: Label
	var cards := []        # [{card, inner, appear, hover, delay, sprite?}]
	var options := []
	var spring
	var closing := false
	var chosen := -1
	var input_delay := 0.0
	var on_chosen: Callable


var root: Control
var hp_bar
var xp_bar
var level_label: Label
var hp_label: Label
var time_label: Label
var kills_label: Label
var coins_label: Label
var fps_label: Label
var fps_dot: Panel
var weapon_label: Label
var weapon_pill: Control
var hud_nodes := []      # éléments cachés pendant le choix du perso

var level_deck: Deck
var select_deck: Deck
var anim_t := 0.0

var pause_screen: Control
var admin_box: Control
var admin_label: Label
var toast_box: Control
var toast_label: Label
var toast_spring = Spring.new(0.0, 0.8, 0.4)
var toast_time := 0.0

var over_screen: Control
var over_card: Control
var over_stats: Label
var over_board: VBoxContainer
var over_title: Label
var over_spring = Spring.new(0.0, 1.0, 0.45)


func _ready() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_top_left()
	_build_top_right()
	_build_weapon_pill()
	_build_toast()
	level_deck = _build_deck("Niveau 2", "Choisis une amélioration", "Clique sur une carte  ·  ou appuie sur 1, 2, 3")
	level_deck.on_chosen = func(o): upgrade_chosen.emit(o)
	select_deck = _build_deck("Choisis ton survivant", "Chaque personnage a sa spécialité", "Clique sur un personnage  ·  ou appuie sur 1, 2, 3, 4")
	select_deck.on_chosen = func(o):
		for n in hud_nodes:
			n.visible = true
		character_chosen.emit(o)
	_build_over_screen()


# ================= Barre d'état =================
func _build_top_left() -> void:
	var g := _glass(Vector2(20, 20), Vector2(330, 86), 20.0, true)
	root.add_child(g)
	hud_nodes.append(g)
	level_label = Fonts.label("NIVEAU 1", 12, 600, Fonts.SECONDARY, 1)
	level_label.position = Vector2(18, 12)
	g.add_child(level_label)
	hp_label = Fonts.label("100", 13, 600, Fonts.LABEL)
	hp_label.position = Vector2(18, 12)
	hp_label.size = Vector2(294, 18)
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	g.add_child(hp_label)
	hp_bar = PillBar.new()
	hp_bar.color = Fonts.RED
	hp_bar.position = Vector2(18, 38)
	hp_bar.size = Vector2(294, 12)
	g.add_child(hp_bar)
	xp_bar = PillBar.new()
	xp_bar.color = Fonts.BLUE
	xp_bar.position = Vector2(18, 62)
	xp_bar.size = Vector2(294, 7)
	xp_bar.set_ratio(0.0, true)
	g.add_child(xp_bar)


func _build_top_right() -> void:
	var g := _glass(Vector2.ZERO, Vector2(200, 112), 20.0, true)
	g.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	g.offset_left = -220
	g.offset_right = -20
	g.offset_top = 20
	g.offset_bottom = 132
	root.add_child(g)
	hud_nodes.append(g)
	time_label = Fonts.label("0:00", 34, 700, Fonts.LABEL, -1)
	time_label.position = Vector2(18, 8)
	g.add_child(time_label)
	kills_label = Fonts.label("0 éliminé", 13, 500, Fonts.SECONDARY)
	kills_label.position = Vector2(20, 54)
	g.add_child(kills_label)
	var coin := TextureRect.new()
	coin.texture = preload("res://assets/coin_gold.png")
	coin.position = Vector2(20, 80)
	coin.size = Vector2(18, 18)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_child(coin)
	coins_label = Fonts.label("0", 16, 700, Fonts.YELLOW)
	coins_label.position = Vector2(44, 78)
	g.add_child(coins_label)

	# Compteur de FPS
	var f := _glass(Vector2.ZERO, Vector2(96, 30), 15.0, true)
	f.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	f.offset_left = -116
	f.offset_right = -20
	f.offset_top = 140
	f.offset_bottom = 170
	root.add_child(f)
	fps_dot = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.set_corner_radius_all(4)
	fps_dot.add_theme_stylebox_override("panel", sb)
	fps_dot.position = Vector2(14, 11)
	fps_dot.size = Vector2(8, 8)
	fps_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(fps_dot)
	fps_label = Fonts.label("60 FPS", 13, 600, Fonts.LABEL)
	fps_label.position = Vector2(30, 5)
	f.add_child(fps_label)
	f.visible = bool(Save.get_value("show_fps"))


func set_fps(fps: float) -> void:
	fps_label.text = "%d FPS" % int(fps)
	fps_dot.modulate = Fonts.GREEN if fps >= 50 else (Fonts.YELLOW if fps >= 30 else Fonts.RED)


func _build_weapon_pill() -> void:
	weapon_pill = _glass(Vector2.ZERO, Vector2(10, 44), 22.0, true)
	weapon_pill.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	root.add_child(weapon_pill)
	hud_nodes.append(weapon_pill)
	weapon_label = Fonts.label("", 15, 600, Fonts.LABEL)
	weapon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	weapon_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	weapon_pill.add_child(weapon_label)


func show_pause() -> void:
	if pause_screen == null:
		pause_screen = Control.new()
		pause_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(pause_screen)
		var scrim := _glass(Vector2.ZERO, Vector2.ZERO, 0.0)
		scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		scrim.tint = Color(0.02, 0.02, 0.04, 0.5)
		scrim.blur = 10.0
		scrim.mouse_filter = Control.MOUSE_FILTER_STOP
		pause_screen.add_child(scrim)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pause_screen.add_child(center)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 16)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		center.add_child(vb)
		var t := Fonts.label("Pause", 52, 800, Fonts.LABEL, -2)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(t)
		var resume := _pill_button("Reprendre", Fonts.BLUE)
		resume.custom_minimum_size = Vector2(240, 54)
		resume.pressed.connect(func():
			pause_screen.visible = false
			resume_requested.emit())
		vb.add_child(resume)
		var quit := _pill_button("Abandonner", Color(1, 1, 1, 0.14))
		quit.custom_minimum_size = Vector2(240, 54)
		quit.pressed.connect(func():
			pause_screen.visible = false
			quit_requested.emit())
		vb.add_child(quit)
		var hint := Fonts.label("En abandonnant, tu gardes tes pièces.", 14, 500, Fonts.SECONDARY)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(hint)
	pause_screen.visible = true


func show_admin(god: bool) -> void:
	if admin_box == null:
		admin_box = _glass(Vector2(20, 118), Vector2(250, 206), 16.0, true)
		admin_box.tint = Color(0.25, 0.05, 0.08, 0.55)
		root.add_child(admin_box)
		var t := Fonts.label("MODE ADMIN", 12, 800, Fonts.RED, 1)
		t.position = Vector2(14, 10)
		admin_box.add_child(t)
		admin_label = Fonts.label("", 13, 500, Fonts.LABEL)
		admin_label.position = Vector2(14, 32)
		admin_box.add_child(admin_label)
	admin_label.text = "F1   Invincible : %s\nF2   +1 niveau\nF3   Arme suivante\nF4   Horde\nF7   Tremblement de terre\nF9   Tuer tous les zombies\nF10  +1 000 pièces\nF11  +1 min de difficulté" % ("OUI" if god else "non")


func set_hp(hp: float, max_hp: float) -> void:
	hp_bar.set_ratio(hp / max_hp)
	hp_label.text = "%d / %d" % [ceili(hp), int(max_hp)]


## La barre de vie passe au vert quand la vie remonte
func set_regen(on: bool) -> void:
	hp_bar.color = hp_bar.color.lerp(Fonts.GREEN if on else Fonts.RED, 0.1)


func set_xp(xp: int, xp_to_next: int, level: int) -> void:
	xp_bar.set_ratio(float(xp) / xp_to_next)
	level_label.text = "NIVEAU %d" % level


func set_stats(time_alive: float, kills: int, coins := 0) -> void:
	time_label.text = _fmt(time_alive)
	kills_label.text = "%d éliminé%s" % [kills, "s" if kills > 1 else ""]
	coins_label.text = str(coins)


func set_loadout(weapon_name: String, powers: Dictionary, power_info: Dictionary) -> void:
	var parts := [weapon_name]
	for id in powers.keys():
		if powers[id] > 0:
			parts.append("%s %d" % [power_info[id].name, powers[id]])
	weapon_label.text = "   ·   ".join(parts)
	var w := Fonts.font(600).get_string_size(weapon_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 48
	weapon_pill.offset_left = -w / 2.0
	weapon_pill.offset_right = w / 2.0
	weapon_pill.offset_top = -64
	weapon_pill.offset_bottom = -20


# ================= Notification (ex : horde) =================
func _build_toast() -> void:
	toast_box = _glass(Vector2.ZERO, Vector2(10, 50), 25.0, true)
	toast_box.tint = Color(0.3, 0.05, 0.05, 0.6)
	toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_box.visible = false
	root.add_child(toast_box)
	toast_label = Fonts.label("", 18, 700, Fonts.LABEL)
	toast_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_box.add_child(toast_label)


func toast(text: String, danger := true) -> void:
	toast_box.tint = Color(0.3, 0.05, 0.05, 0.6) if danger else Color(0.08, 0.09, 0.12, 0.65)
	toast_box.queue_redraw()
	toast_label.text = text
	var w := Fonts.font(700).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 60
	toast_box.offset_left = -w / 2.0
	toast_box.offset_right = w / 2.0
	toast_box.offset_top = 24
	toast_box.offset_bottom = 74
	toast_box.pivot_offset = Vector2(w / 2.0, 25)
	toast_box.visible = true
	toast_spring.target = 1.0
	toast_time = 2.8


func _update_toast(delta: float) -> void:
	if not toast_box.visible:
		return
	toast_time -= delta
	if toast_time <= 0.0:
		toast_spring.target = 0.0
	var a: float = toast_spring.step(delta)
	toast_box.modulate.a = clampf(a, 0.0, 1.0)
	toast_box.scale = Vector2.ONE * (0.85 + 0.15 * a)
	toast_box.position.y = 24 - 30 * (1.0 - a)
	if toast_time <= 0.0 and a < 0.02:
		toast_box.visible = false


# ================= Écrans de cartes =================
func _build_deck(title_text: String, sub_text: String, hint_text: String) -> Deck:
	var deck := Deck.new()
	deck.spring = Spring.new(0.0, 1.0, 0.3)
	deck.screen = Control.new()
	deck.screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	deck.screen.visible = false
	root.add_child(deck.screen)

	var scrim := _glass(Vector2.ZERO, Vector2.ZERO, 0.0)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.tint = Color(0.02, 0.02, 0.04, 0.5)
	scrim.blur = 10.0
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	deck.screen.add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deck.screen.add_child(center)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(vbox)

	deck.title = Fonts.label(title_text, 48, 700, Fonts.LABEL, -2)
	deck.title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(deck.title)
	var sub := Fonts.label(sub_text, 18, 500, Fonts.SECONDARY)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)
	vbox.add_child(_spacer(24))
	deck.box = HBoxContainer.new()
	deck.box.add_theme_constant_override("separation", 12 if Screen.portrait else 20)
	deck.box.alignment = BoxContainer.ALIGNMENT_CENTER
	deck.box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(deck.box)
	vbox.add_child(_spacer(18))
	var hint := Fonts.label(hint_text, 14, 500, Fonts.SECONDARY)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(hint)
	return deck


func _open_deck(deck: Deck, options: Array, cards: Array) -> void:
	deck.options = options
	for c in deck.box.get_children():
		c.queue_free()
	deck.cards = cards
	for i in cards.size():
		var c: Dictionary = cards[i]
		deck.box.add_child(c.card)
		c.card.mouse_entered.connect(func(): if not deck.closing: c.hover.target = 1.04)
		c.card.mouse_exited.connect(func(): if not deck.closing: c.hover.target = 1.0)
		c.card.gui_input.connect(func(ev): _on_card_input(deck, ev, i))
	deck.screen.visible = true
	deck.screen.modulate.a = 0.0
	deck.spring = Spring.new(0.0, 1.0, 0.3)
	deck.spring.target = 1.0
	deck.closing = false
	deck.chosen = -1
	deck.input_delay = 0.35


func _new_card(size: Vector2, i: int) -> Dictionary:
	var card := Control.new()
	card.custom_minimum_size = size
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var inner := Control.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.pivot_offset = size / 2.0
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(inner)
	var g := _glass(Vector2.ZERO, size, 24.0)
	g.tint = Color(0.13, 0.14, 0.18, 0.84)
	g.blur = 14.0
	inner.add_child(g)
	return {"card": card, "inner": inner, "appear": Spring.new(0.0, 1.0, 0.45),
		"hover": Spring.new(1.0, 0.75, 0.3), "delay": 0.06 * i}


func _badge(parent: Control, n: int, col: Color, pos: Vector2) -> void:
	var badge := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col, 0.22)
	sb.set_corner_radius_all(18)
	sb.anti_aliasing = true
	badge.add_theme_stylebox_override("panel", sb)
	badge.position = pos
	badge.size = Vector2(36, 36)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(badge)
	var num := Fonts.label(str(n), 17, 700, col)
	num.set_anchors_preset(Control.PRESET_FULL_RECT)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(num)


func _on_card_input(deck: Deck, ev: InputEvent, i: int) -> void:
	if not (ev is InputEventMouseButton) or ev.button_index != MOUSE_BUTTON_LEFT:
		return
	var c = deck.cards[i]
	if ev.pressed:
		c.hover.target = 0.97  # réaction immédiate à l'appui
	else:
		c.hover.target = 1.04
		if Rect2(Vector2.ZERO, c.card.size).has_point(ev.position):
			_choose(deck, i)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed:
		return
	var deck: Deck = null
	if select_deck.screen.visible:
		deck = select_deck
	elif level_deck.screen.visible:
		deck = level_deck
	if deck == null:
		return
	match event.physical_keycode:
		KEY_1, KEY_KP_1: _choose(deck, 0)
		KEY_2, KEY_KP_2: _choose(deck, 1)
		KEY_3, KEY_KP_3: _choose(deck, 2)
		KEY_4, KEY_KP_4: _choose(deck, 3)


func _choose(deck: Deck, i: int) -> void:
	if deck.input_delay > 0.0 or deck.closing or not deck.screen.visible or i >= deck.options.size():
		return
	deck.closing = true
	deck.chosen = i
	for j in deck.cards.size():
		deck.cards[j].hover.target = 1.07 if j == i else 0.94
	deck.spring.target = 0.0


func _update_deck(deck: Deck, delta: float) -> void:
	if not deck.screen.visible:
		return
	if deck.input_delay > 0.0:
		deck.input_delay -= delta
	deck.screen.modulate.a = clampf(deck.spring.step(delta), 0.0, 1.0)
	for c in deck.cards:
		if c.delay > 0.0:
			c.delay -= delta
		else:
			c.appear.target = 1.0
		var a: float = c.appear.step(delta)
		var h: float = c.hover.step(delta)
		var inner: Control = c.inner
		inner.position.y = (1.0 - a) * 30.0
		inner.scale = Vector2.ONE * (0.94 + 0.06 * a) * h
		inner.modulate.a = clampf(a, 0.0, 1.0)
		if c.has("sprite"):  # le perso marche sur place
			c.sprite.frame = int(anim_t * 7.0) % 4
	if deck.closing and deck.screen.modulate.a < 0.02:
		deck.screen.visible = false
		deck.closing = false
		deck.on_chosen.call(deck.options[deck.chosen])


# ---------- Level-up ----------
func show_level_up(options: Array, new_level: int) -> void:
	level_deck.box.add_theme_constant_override("separation", 12 if Screen.portrait else 20)
	level_deck.title.text = "Niveau %d" % new_level
	var cards := []
	for i in options.size():
		cards.append(_make_upgrade_card(options[i], i))
	_open_deck(level_deck, options, cards)


func _make_upgrade_card(option: Dictionary, i: int) -> Dictionary:
	var col: Color = CAT_COLORS.get(option.cat, Color.WHITE)
	var w := 212.0 if Screen.portrait else 250.0   # plus étroit en vertical
	var c := _new_card(Vector2(w, 290), i)
	var inner: Control = c.inner
	_badge(inner, i + 1, col, Vector2(20, 24))
	var tw := w - 40.0
	var text_box := _text_box(Vector2(20, 78), tw)
	inner.add_child(text_box)
	text_box.add_child(Fonts.label(option.cat, 12, 700, col, 1))
	text_box.add_child(_wrap(Fonts.label(option.title, 23 if Screen.portrait else 25, 700, Fonts.LABEL, -1), tw))
	text_box.add_child(_spacer(6))
	text_box.add_child(_wrap(Fonts.label(option.desc, 15, 500, Fonts.SECONDARY), tw))
	return c


# ---------- Choix du perso ----------
func show_character_select(list: Array) -> void:
	for n in hud_nodes:
		n.visible = false
	var cards := []
	for i in list.size():
		cards.append(_make_character_card(list[i], i))
	_open_deck(select_deck, list, cards)


func _make_character_card(ch: Dictionary, i: int) -> Dictionary:
	var col: Color = ch.color
	var c := _new_card(Vector2(236, 400), i)
	var inner: Control = c.inner
	_badge(inner, i + 1, col, Vector2(20, 20))

	# Halo coloré + perso animé
	var halo := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col, 0.16)
	sb.set_corner_radius_all(60)
	sb.anti_aliasing = true
	halo.add_theme_stylebox_override("panel", sb)
	halo.position = Vector2(58, 26)
	halo.size = Vector2(120, 120)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(halo)
	var spr := Sprite2D.new()
	spr.texture = load(ch.sheet)
	spr.hframes = 4
	spr.vframes = 4
	spr.scale = Vector2(3, 3)
	spr.position = Vector2(118, 84)
	inner.add_child(spr)
	c["sprite"] = spr

	var text_box := _text_box(Vector2(20, 160), 196)
	inner.add_child(text_box)
	text_box.add_child(Fonts.label(ch.title.to_upper(), 12, 700, col, 1))
	text_box.add_child(Fonts.label(ch.name, 30, 700, Fonts.LABEL, -1))
	text_box.add_child(_spacer(4))
	for stat in ch.stats.keys():
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := Fonts.label(stat, 13, 500, Fonts.SECONDARY)
		l.custom_minimum_size = Vector2(64, 0)
		row.add_child(l)
		var bar = PillBar.new()
		bar.color = col
		bar.custom_minimum_size = Vector2(130, 6)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.set_ratio(ch.stats[stat], true)
		row.add_child(bar)
		text_box.add_child(row)
	text_box.add_child(_spacer(6))
	text_box.add_child(_wrap(Fonts.label(ch.special, 14, 500, Fonts.LABEL), 196))
	return c


# ================= Fin de partie =================
func _build_over_screen() -> void:
	over_screen = Control.new()
	over_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	over_screen.visible = false
	root.add_child(over_screen)
	var scrim := _glass(Vector2.ZERO, Vector2.ZERO, 0.0)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.tint = Color(0.05, 0.0, 0.0, 0.5)
	scrim.blur = 12.0
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	over_screen.add_child(scrim)

	var W := 520.0
	var H := 600.0
	over_card = _glass(Vector2.ZERO, Vector2(W, H), 28.0)
	over_card.tint = Color(0.12, 0.12, 0.15, 0.75)
	over_card.set_anchors_preset(Control.PRESET_CENTER)
	over_card.offset_left = -W / 2
	over_card.offset_right = W / 2
	over_card.offset_top = -H / 2
	over_card.offset_bottom = H / 2
	over_card.pivot_offset = Vector2(W / 2, H / 2)
	over_screen.add_child(over_card)

	over_title = Fonts.label("Partie terminée", 36, 700, Fonts.LABEL, -1)
	over_title.position = Vector2(0, 26)
	over_title.size = Vector2(W, 46)
	over_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_card.add_child(over_title)
	over_stats = Fonts.label("", 15, 500, Fonts.SECONDARY)
	over_stats.position = Vector2(0, 78)
	over_stats.size = Vector2(W, 44)
	over_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_card.add_child(over_stats)

	var board_title := Fonts.label("CLASSEMENT", 12, 700, Fonts.SECONDARY, 1)
	board_title.position = Vector2(36, 134)
	over_card.add_child(board_title)
	over_board = VBoxContainer.new()
	over_board.position = Vector2(28, 156)
	over_board.size = Vector2(W - 56, 300)
	over_board.add_theme_constant_override("separation", 2)
	over_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over_card.add_child(over_board)

	var menu_btn := _pill_button("Menu", Color(1, 1, 1, 0.14))
	menu_btn.position = Vector2(W / 2 - 210, H - 92)
	menu_btn.pressed.connect(func(): menu_requested.emit())
	over_card.add_child(menu_btn)
	var btn := Button.new()
	btn.text = "Rejouer"
	btn.position = Vector2(W / 2 + 10, H - 92)
	btn.size = Vector2(200, 50)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", Fonts.font(600))
	btn.add_theme_font_size_override("font_size", 18)
	for state in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": Fonts.BLUE, "hover": Fonts.BLUE.lightened(0.12), "pressed": Fonts.BLUE.darkened(0.15)}[state]
		sb.set_corner_radius_all(25)
		sb.anti_aliasing = true
		btn.add_theme_stylebox_override(state, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		btn.add_theme_color_override(c, Color.WHITE)
	btn.pressed.connect(func(): restart_requested.emit())
	over_card.add_child(btn)
	var hint := Fonts.label("Entrée pour rejouer", 13, 500, Fonts.SECONDARY)
	hint.position = Vector2(0, H - 34)
	hint.size = Vector2(W, 20)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_card.add_child(hint)


func show_game_over(time_alive: float, kills: int, level: int, coins: int, score: int, board: Array, rank: int, bank := 0) -> void:
	level_deck.screen.visible = false
	over_title.text = "Nouveau record !" if rank == 0 else "Partie terminée"
	over_stats.text = "%s   ·   %d zombies   ·   niveau %d   ·   %d points\n+%d pièces  →  banque : %d" % [_fmt(time_alive), kills, level, score, coins, bank]
	for c in over_board.get_children():
		c.queue_free()
	for i in board.size():
		var e: Dictionary = board[i]
		var row := Panel.new()
		row.custom_minimum_size = Vector2(0, 30)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(Fonts.BLUE, 0.28) if i == rank else Color(1, 1, 1, 0.04 if i % 2 == 0 else 0.0)
		sb.set_corner_radius_all(8)
		row.add_theme_stylebox_override("panel", sb)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var medal := [Fonts.YELLOW, Color(0.8, 0.82, 0.88), Color(0.85, 0.55, 0.3)]
		var cols := [
			[str(i + 1), 12.0, 30.0, medal[i] if i < 3 else Fonts.SECONDARY, 700],
			[str(e.get("name", "?")), 48.0, 110.0, Fonts.LABEL, 600],
			[_fmt(float(e.get("time", 0))), 160.0, 70.0, Fonts.SECONDARY, 500],
			["%d zombies" % int(e.get("kills", 0)), 230.0, 100.0, Fonts.SECONDARY, 500],
			["%d pts" % int(e.get("score", 0)), 340.0, 110.0, Fonts.LABEL, 700],
		]
		for c in cols:
			var l := Fonts.label(c[0], 14, c[4], c[3])
			l.position = Vector2(c[1], 5)
			l.size = Vector2(c[2], 20)
			if c[1] == 340.0:
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(l)
		over_board.add_child(row)
	over_screen.visible = true
	over_spring = Spring.new(0.0, 0.85, 0.5)
	over_spring.target = 1.0


func _update_over_screen(delta: float) -> void:
	if not over_screen.visible:
		return
	var a: float = over_spring.step(delta)
	over_screen.modulate.a = clampf(a, 0.0, 1.0)
	over_card.scale = Vector2.ONE * (0.9 + 0.1 * a)


# ================= Boucle =================
func _process(delta: float) -> void:
	anim_t += delta
	_update_deck(level_deck, delta)
	_update_deck(select_deck, delta)
	_update_toast(delta)
	_update_over_screen(delta)


# ================= Outils =================
func _glass(pos: Vector2, sz: Vector2, radius: float, light := false) -> ColorRect:
	var g := Glass.new()
	g.position = pos
	g.size = sz
	g.radius = radius
	g.light = light
	return g


func _pill_button(text: String, col: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.size = Vector2(200, 50)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", Fonts.font(600))
	b.add_theme_font_size_override("font_size", 18)
	for state in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": col, "hover": col.lightened(0.12), "pressed": col.darkened(0.15)}[state]
		sb.set_corner_radius_all(25)
		sb.anti_aliasing = true
		b.add_theme_stylebox_override(state, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	return b


func _text_box(pos: Vector2, width: float) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.position = pos
	b.size = Vector2(width, 10)
	b.add_theme_constant_override("separation", 6)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _wrap(l: Label, width: float) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


func _spacer(h: float) -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(0, h)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func _fmt(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [s / 60, s % 60]
