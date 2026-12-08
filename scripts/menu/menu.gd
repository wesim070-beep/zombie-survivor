extends CanvasLayer
## Menu principal, style Apple : Jouer, Personnages, Coffres, Équipement, Classement.
## Tout ce qu'on choisit ici est sauvegardé (voir scripts/meta/save.gd).

const Fonts := preload("res://scripts/ui/theme_fonts.gd")
const Kit := preload("res://scripts/ui/kit.gd")
const PillBar := preload("res://scripts/ui/pill_bar.gd")
const Spring := preload("res://scripts/ui/spring.gd")
const Save := preload("res://scripts/meta/save.gd")
const Items := preload("res://scripts/meta/items_data.gd")
const Chests := preload("res://scripts/meta/chests_data.gd")
const Characters := preload("res://scripts/characters_data.gd")
const Scores := preload("res://scripts/world/scores.gd")
const ChestOpening := preload("res://scripts/menu/chest_opening.gd")
const JoyEditor := preload("res://scripts/menu/joy_editor.gd")

var root: Control
var coins_label: Label
var shown_coins := 0.0
var stage_sprite: Sprite2D
var stage_hat: Sprite2D
var stage_pet: Sprite2D
var stage_name: Label
var stage_title: Label
var stage_slots: HBoxContainer
var anim_t := 0.0

var sheet: Control = null      # panneau ouvert (Personnages, Coffres...)
var sheet_spring = Spring.new(0.0, 1.0, 0.32)
var sheet_closing := false
var hover_springs := []        # [control, spring]
var equip_slot := "shoes"
var equip_detail: Label
var opening = null
var joy_editor = null
var sheet_k := 1.0             # réduction du panneau si l'écran est petit
# éléments repositionnés selon l'orientation
var title_box: Control
var nav_box: VBoxContainer
var hint_label: Label
var admin_btn: Button
var stage_card: Control


func _ready() -> void:
	Save.load_data()
	shown_coins = Save.coins()
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# léger voile pour la lisibilité
	var veil := ColorRect.new()
	veil.color = Color(0, 0, 0, 0.25)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(veil)
	_build_title()
	_build_coins()
	_build_nav()
	_build_stage()
	_refresh_stage()
	Screen.changed.connect(_on_screen_changed)
	_layout()


func _on_screen_changed() -> void:
	_layout()
	if sheet:
		_close_sheet_now()
	if opening:
		opening.refit()
	if joy_editor:
		joy_editor.refit()


## Place les blocs selon l'écran : horizontal (PC, téléphone couché) ou vertical (téléphone droit)
func _layout() -> void:
	var sz: Vector2 = Screen.size
	if Screen.portrait:
		title_box.position = Vector2(36, 36)
		title_box.scale = Vector2(0.8, 0.8)
		stage_card.position = Vector2((sz.x - 420.0) / 2.0, 250)
		nav_box.position = Vector2((sz.x - 320.0) / 2.0, maxf(780.0, sz.y - 470.0))
		hint_label.position = Vector2(0, sz.y - 44)
		hint_label.size = Vector2(sz.x, 20)
		hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		title_box.position = Vector2(64, 50)
		title_box.scale = Vector2.ONE
		stage_card.position = Vector2(sz.x - 520.0, (sz.y - 500.0) / 2.0 + 10.0)
		nav_box.position = Vector2(64, 248)
		hint_label.position = Vector2(66, sz.y - 60)
		hint_label.size = Vector2(600, 20)
		hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if admin_btn:
		admin_btn.position = Vector2(sz.x - 134, sz.y - (100 if Screen.portrait else 64))


# ======================= Écran principal =======================
func _build_title() -> void:
	title_box = Control.new()
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title_box)
	var t1 := Fonts.label("ZOMBIE", 76, 800, Fonts.LABEL, -3)
	t1.position = Vector2(0, 0)
	title_box.add_child(t1)
	var t2 := Fonts.label("SURVIVOR", 76, 800, Fonts.RED, -3)
	t2.position = Vector2(0, 72)
	title_box.add_child(t2)
	var sub := Fonts.label("Survis le plus longtemps possible.", 18, 500, Fonts.SECONDARY)
	sub.position = Vector2(4, 162)
	title_box.add_child(sub)


func _build_coins() -> void:
	var g := Kit.glass(Vector2.ZERO, Vector2(190, 52), 26.0)
	g.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	g.offset_left = -214
	g.offset_right = -24
	g.offset_top = 24
	g.offset_bottom = 76
	root.add_child(g)
	g.add_child(Kit.icon(preload("res://assets/coin_gold.png"), Vector2(18, 14), Vector2(24, 24)))
	coins_label = Fonts.label("0", 22, 700, Fonts.YELLOW)
	coins_label.position = Vector2(52, 11)
	g.add_child(coins_label)


func _build_nav() -> void:
	var box := VBoxContainer.new()
	nav_box = box
	box.add_theme_constant_override("separation", 12)
	root.add_child(box)
	var play := Kit.button("Jouer", Fonts.BLUE, Vector2(320, 64), 24)
	play.pressed.connect(_play)
	box.add_child(play)
	_add_hover(play)
	box.add_child(_spacer(6))
	for entry in [["Personnages", _open_characters], ["Coffres", _open_chests], ["Équipement", _open_equipment], ["Classement", _open_scores], ["Paramètres", _open_settings]]:
		var b := Kit.button(entry[0], Color(1, 1, 1, 0.12), Vector2(320, 48), 18)
		b.pressed.connect(entry[1])
		box.add_child(b)
		_add_hover(b)
	var touch := DisplayServer.is_touchscreen_available()
	hint_label = Fonts.label("Pendant une partie : bouton pause en haut de l'écran" if touch else "Pendant une partie : Échap pour mettre en pause", 13, 500, Fonts.SECONDARY)
	root.add_child(hint_label)
	# Bouton admin : visible UNIQUEMENT quand le jeu est lancé depuis Godot
	if OS.has_feature("editor"):
		var admin := Kit.button("Admin", Color(Fonts.RED, 0.35), Vector2(110, 40), 15)
		admin_btn = admin
		admin.pressed.connect(_open_admin)
		root.add_child(admin)
		_add_hover(admin)


func _build_stage() -> void:
	var card := Kit.glass(Vector2(760, 120), Vector2(420, 500), 32.0)
	stage_card = card
	root.add_child(card)
	var halo := Kit.rounded_panel(Color(1, 1, 1, 0.06), 110)
	halo.position = Vector2(100, 40)
	halo.size = Vector2(220, 220)
	card.add_child(halo)
	stage_sprite = Sprite2D.new()
	stage_sprite.hframes = 4
	stage_sprite.vframes = 4
	stage_sprite.scale = Vector2(5, 5)
	stage_sprite.position = Vector2(210, 150)
	card.add_child(stage_sprite)
	stage_hat = Sprite2D.new()
	stage_hat.hframes = 4
	stage_hat.vframes = 4
	stage_sprite.add_child(stage_hat)
	stage_pet = Sprite2D.new()
	stage_pet.hframes = 2
	stage_pet.scale = Vector2(4, 4)
	stage_pet.position = Vector2(330, 230)
	card.add_child(stage_pet)
	stage_title = Fonts.label("", 13, 700, Fonts.BLUE, 1)
	stage_title.position = Vector2(0, 290)
	stage_title.size = Vector2(420, 20)
	stage_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(stage_title)
	stage_name = Fonts.label("", 40, 800, Fonts.LABEL, -2)
	stage_name.position = Vector2(0, 308)
	stage_name.size = Vector2(420, 50)
	stage_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(stage_name)
	stage_slots = HBoxContainer.new()
	stage_slots.position = Vector2(42, 390)
	stage_slots.add_theme_constant_override("separation", 16)
	card.add_child(stage_slots)


func _character() -> Dictionary:
	for c in Characters.LIST:
		if c.id == Save.character():
			return c
	return Characters.LIST[0]


func _refresh_stage() -> void:
	var c := _character()
	stage_sprite.texture = load(c.sheet)
	stage_name.text = c.name
	stage_title.text = c.title.to_upper()
	stage_title.add_theme_color_override("font_color", c.color)
	var hat_id := Save.equipped("hat")
	stage_hat.visible = hat_id != ""
	if hat_id != "":
		stage_hat.texture = load("res://assets/items/%s_sheet.png" % hat_id)
	var pet_id := Save.equipped("pet")
	stage_pet.visible = pet_id != ""
	if pet_id != "":
		stage_pet.texture = load("res://assets/items/%s_sheet.png" % pet_id)
	for ch in stage_slots.get_children():
		ch.queue_free()
	for slot in Items.SLOTS.keys():
		stage_slots.add_child(_slot_tile(slot, Save.equipped(slot), 72))


## Petite case d'objet avec bordure de la couleur de la rareté
func _slot_tile(slot: String, id: String, size: float) -> Control:
	var col := Color(1, 1, 1, 0.15)
	var it := Items.get_item(id) if id != "" else {}
	if not it.is_empty():
		col = Items.RARITIES[it.rarity].color
	var p := Kit.rounded_panel(Color(0, 0, 0, 0.25), 16, col, 2)
	p.custom_minimum_size = Vector2(size, size)
	if not it.is_empty():
		p.add_child(Kit.icon(Items.icon(id), Vector2(10, 10), Vector2(size - 20, size - 20)))
	else:
		var l := Fonts.label(Items.SLOTS[slot], 10, 600, Fonts.SECONDARY)
		l.size = Vector2(size, size)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p.add_child(l)
	return p


func _play() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")


# ======================= Panneaux =======================
func _open_sheet(title: String, w := 960.0, h := 580.0) -> Control:
	_close_sheet_now()
	sheet = Control.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(sheet)
	var scrim := Kit.glass(Vector2.ZERO, Vector2.ZERO, 0.0, Color(0.02, 0.02, 0.04, 0.5), 10.0)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: _close_sheet())
	sheet.add_child(scrim)
	var sz: Vector2 = Screen.size
	sheet_k = minf(1.0, minf((sz.x - 24.0) / w, (sz.y - 24.0) / h))
	var card := Kit.glass((sz - Vector2(w, h)) / 2.0, Vector2(w, h), 30.0, Color(0.1, 0.11, 0.14, 0.82), 14.0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.pivot_offset = Vector2(w, h) / 2.0
	card.name = "Card"
	sheet.add_child(card)
	var t := Fonts.label(title, 32, 800, Fonts.LABEL, -1)
	t.position = Vector2(32, 24)
	card.add_child(t)
	var close := Kit.button("Fermer", Color(1, 1, 1, 0.12), Vector2(110, 40), 15)
	close.position = Vector2(w - 142, 26)
	close.pressed.connect(_close_sheet)
	card.add_child(close)
	sheet.modulate.a = 0.0
	sheet_spring = Spring.new(0.0, 1.0, 0.32)
	sheet_spring.target = 1.0
	sheet_closing = false
	return card


func _close_sheet() -> void:
	if sheet and not sheet_closing and opening == null and joy_editor == null:
		sheet_closing = true
		sheet_spring.target = 0.0


func _close_sheet_now() -> void:
	if sheet:
		sheet.queue_free()
		sheet = null
	hover_springs = hover_springs.filter(func(h): return is_instance_valid(h[0]))


# ---------- Personnages ----------
func _open_characters() -> void:
	var card := _open_sheet("Personnages")
	var box := HBoxContainer.new()
	box.position = Vector2(32, 96)
	box.add_theme_constant_override("separation", 16)
	card.add_child(box)
	for c in Characters.LIST:
		box.add_child(_character_card(c))


func _character_card(c: Dictionary) -> Control:
	var selected: bool = c.id == Save.character()
	var col: Color = c.color
	var p := Kit.rounded_panel(Color(1, 1, 1, 0.06), 22, col if selected else Color(1, 1, 1, 0.1), 3 if selected else 1)
	p.custom_minimum_size = Vector2(212, 450)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p.pivot_offset = Vector2(106, 225)
	var spr := Sprite2D.new()
	spr.texture = load(c.sheet)
	spr.hframes = 4
	spr.vframes = 4
	spr.scale = Vector2(3.4, 3.4)
	spr.position = Vector2(106, 96)
	spr.set_meta("walk", true)
	p.add_child(spr)
	var vb := VBoxContainer.new()
	vb.position = Vector2(18, 180)
	vb.size = Vector2(176, 10)
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(vb)
	vb.add_child(Fonts.label(c.title.to_upper(), 11, 700, col, 1))
	vb.add_child(Fonts.label(c.name, 28, 800, Fonts.LABEL, -1))
	for stat in c.stats.keys():
		var row := HBoxContainer.new()
		var l := Fonts.label(stat, 12, 500, Fonts.SECONDARY)
		l.custom_minimum_size = Vector2(58, 0)
		row.add_child(l)
		var bar = PillBar.new()
		bar.color = col
		bar.custom_minimum_size = Vector2(112, 6)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.set_ratio(c.stats[stat], true)
		row.add_child(bar)
		vb.add_child(row)
	var sp := Fonts.label(c.special, 13, 500, Fonts.LABEL)
	sp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sp.custom_minimum_size = Vector2(176, 0)
	vb.add_child(sp)
	if selected:
		var badge := Fonts.label("✓  Personnage principal", 12, 700, col)
		badge.position = Vector2(18, 416)
		p.add_child(badge)
	p.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			Save.set_character(c.id)
			_refresh_stage()
			_open_characters()
			sheet.modulate.a = 1.0
			sheet_spring = Spring.new(1.0, 1.0, 0.32)
			sheet_spring.target = 1.0)
	_add_hover(p)
	return p


# ---------- Coffres ----------
func _open_chests() -> void:
	var card := _open_sheet("Coffres")
	var sub := Fonts.label("Les pièces gagnées en partie servent à ouvrir des coffres. Plus le coffre est cher, plus les objets rares sortent souvent.", 14, 500, Fonts.SECONDARY)
	sub.position = Vector2(34, 66)
	card.add_child(sub)
	var box := HBoxContainer.new()
	box.position = Vector2(44, 108)
	box.add_theme_constant_override("separation", 24)
	card.add_child(box)
	for c in Chests.LIST:
		box.add_child(_chest_card(c))


func _chest_card(c: Dictionary) -> Control:
	var p := Kit.rounded_panel(Color(1, 1, 1, 0.06), 24, Color(1, 1, 1, 0.1), 1)
	p.custom_minimum_size = Vector2(272, 440)
	p.pivot_offset = Vector2(136, 220)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_child(Kit.icon(load("res://assets/items/chest_%s_closed.png" % c.id), Vector2(66, 20), Vector2(140, 130)))
	var name_l := Fonts.label(c.name, 22, 800, Fonts.LABEL, -1)
	name_l.position = Vector2(0, 160)
	name_l.size = Vector2(272, 30)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(name_l)
	var vb := VBoxContainer.new()
	vb.position = Vector2(34, 204)
	vb.add_theme_constant_override("separation", 6)
	p.add_child(vb)
	for i in 4:
		var row := HBoxContainer.new()
		var l := Fonts.label(Items.RARITIES[i].name, 13, 600, Items.RARITIES[i].color)
		l.custom_minimum_size = Vector2(110, 0)
		row.add_child(l)
		var odd: float = c.odds[i]
		var bar = PillBar.new()
		bar.color = Items.RARITIES[i].color
		bar.custom_minimum_size = Vector2(70, 6)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.set_ratio(sqrt(odd), true)
		row.add_child(bar)
		var pct := Fonts.label(("%.1f %%" % (odd * 100)).replace(".0 ", " "), 12, 500, Fonts.SECONDARY)
		pct.custom_minimum_size = Vector2(54, 0)
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(pct)
		vb.add_child(row)
	var can: bool = Save.coins() >= c.price
	var b := Kit.button("Ouvrir  ·  %d" % c.price, Fonts.BLUE if can else Color(1, 1, 1, 0.1), Vector2(212, 50), 17)
	b.position = Vector2(30, 360)
	b.disabled = not can
	b.pressed.connect(func(): _buy_chest(c))
	p.add_child(b)
	if not can:
		var miss := Fonts.label("Il te manque %d pièces" % (c.price - Save.coins()), 12, 500, Fonts.SECONDARY)
		miss.position = Vector2(0, 414)
		miss.size = Vector2(272, 16)
		miss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(miss)
	_add_hover(p, 1.02)
	return p


func _buy_chest(c: Dictionary) -> void:
	if opening or not Save.spend(c.price):
		return
	var it := Chests.roll(c)
	var duplicate := Save.owns(it.id)
	var refund := 0
	if duplicate:
		refund = Chests.DUPLICATE_REFUND[it.rarity]
		Save.add_coins(refund)
	else:
		Save.give(it.id)
	opening = ChestOpening.new()
	opening.setup(c, it, duplicate, refund)
	opening.finished.connect(func(equip: bool):
		if equip:
			Save.equip(it.slot, it.id)
		opening = null
		_refresh_stage()
		_open_chests()
		sheet.modulate.a = 1.0
		sheet_spring = Spring.new(1.0, 1.0, 0.32)
		sheet_spring.target = 1.0)
	root.add_child(opening)


# ---------- Équipement ----------
func _open_equipment() -> void:
	var card := _open_sheet("Équipement")
	# Sélecteur de catégorie (contrôle segmenté)
	var seg := Kit.rounded_panel(Color(1, 1, 1, 0.08), 20)
	seg.position = Vector2(32, 84)
	seg.size = Vector2(520, 40)
	card.add_child(seg)
	var i := 0
	for slot in Items.SLOTS.keys():
		var active: bool = slot == equip_slot
		var b := Kit.button(Items.SLOTS[slot], Color(1, 1, 1, 0.18) if active else Color(0, 0, 0, 0), Vector2(126, 32), 14)
		b.position = Vector2(4 + i * 129, 4)
		b.pressed.connect(func():
			equip_slot = slot
			_open_equipment()
			sheet.modulate.a = 1.0
			sheet_spring = Spring.new(1.0, 1.0, 0.32)
			sheet_spring.target = 1.0)
		seg.add_child(b)
		seg.mouse_filter = Control.MOUSE_FILTER_PASS
		i += 1
	var owned_n := 0
	var total := 0
	var grid := GridContainer.new()
	grid.columns = 4
	grid.position = Vector2(32, 146)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	card.add_child(grid)
	for it in Items.LIST:
		if it.slot != equip_slot:
			continue
		total += 1
		if Save.owns(it.id):
			owned_n += 1
		grid.add_child(_item_tile(it))
	var count := Fonts.label("%d / %d collectés" % [owned_n, total], 14, 600, Fonts.SECONDARY)
	count.position = Vector2(580, 92)
	card.add_child(count)
	# Détail de l'objet survolé
	var detail_box := Kit.rounded_panel(Color(1, 1, 1, 0.05), 20)
	detail_box.position = Vector2(608, 146)
	detail_box.size = Vector2(320, 400)
	card.add_child(detail_box)
	equip_detail = Fonts.label("Passe la souris sur un objet pour voir ses bonus.\n\nClique sur un objet que tu possèdes pour l'équiper (ou le retirer).", 15, 500, Fonts.SECONDARY)
	equip_detail.position = Vector2(20, 20)
	equip_detail.size = Vector2(280, 360)
	equip_detail.custom_minimum_size = Vector2(280, 0)
	equip_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_box.add_child(equip_detail)


func _item_tile(it: Dictionary) -> Control:
	var owned: bool = Save.owns(it.id)
	var equipped: bool = Save.equipped(it.slot) == it.id
	var rc: Color = Items.RARITIES[it.rarity].color
	var p := Kit.rounded_panel(Color(rc, 0.14) if owned else Color(0, 0, 0, 0.3), 18, rc if owned else Color(1, 1, 1, 0.08), 4 if equipped else (2 if owned else 1))
	p.custom_minimum_size = Vector2(126, 126)
	p.pivot_offset = Vector2(63, 63)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var ic := Kit.icon(Items.icon(it.id), Vector2(20, 14), Vector2(86, 76))
	if not owned:
		ic.modulate = Color(0, 0, 0, 0.6)   # silhouette : pas encore trouvé
	p.add_child(ic)
	var l := Fonts.label(it.name if owned else "???", 12, 600, Fonts.LABEL if owned else Fonts.SECONDARY)
	l.position = Vector2(6, 96)
	l.size = Vector2(114, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	p.add_child(l)
	if equipped:
		var e := Kit.rounded_panel(rc, 9)
		e.position = Vector2(96, 8)
		e.size = Vector2(22, 22)
		p.add_child(e)
		var ck := Fonts.label("✓", 13, 800, Color.WHITE)
		ck.size = Vector2(22, 22)
		ck.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ck.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		e.add_child(ck)
	if owned:
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p.mouse_entered.connect(func():
		var r: Dictionary = Items.RARITIES[it.rarity]
		if owned:
			equip_detail.text = "%s\n%s\n\n%s\n\n%s" % [it.name, r.name.to_upper(), Items.describe(it), "Équipé — clique pour retirer" if equipped else "Clique pour équiper"]
		else:
			equip_detail.text = "Objet inconnu\n%s\n\nTrouve-le dans un coffre !" % r.name.to_upper()
		equip_detail.add_theme_color_override("font_color", Fonts.LABEL))
	p.gui_input.connect(func(ev):
		if owned and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			Save.equip(it.slot, "" if equipped else it.id)
			_refresh_stage()
			_open_equipment()
			sheet.modulate.a = 1.0
			sheet_spring = Spring.new(1.0, 1.0, 0.32)
			sheet_spring.target = 1.0)
	_add_hover(p, 1.05)
	return p


# ---------- Paramètres ----------
func _open_settings() -> void:
	var card := _open_sheet("Paramètres", 640.0, 470.0)
	var t := Fonts.label("CONTRÔLES TACTILES (téléphone, tablette)", 12, 700, Fonts.SECONDARY, 1)
	t.position = Vector2(34, 86)
	card.add_child(t)
	var vb := VBoxContainer.new()
	vb.position = Vector2(34, 112)
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)
	var place := Kit.button("Placer et régler les joysticks", Fonts.BLUE, Vector2(572, 56), 17)
	place.pressed.connect(_open_joy_editor)
	vb.add_child(place)
	var fl: bool = Save.get_value("joy_float")
	var flb := Kit.button("Joysticks flottants : " + ("OUI" if fl else "non"), Fonts.GREEN.darkened(0.25) if fl else Color(1, 1, 1, 0.12), Vector2(572, 50), 16)
	flb.pressed.connect(func():
		Save.set_value("joy_float", not bool(Save.get_value("joy_float")))
		_reopen(_open_settings))
	vb.add_child(flb)
	var expl := Fonts.label("Flottants : le joystick apparaît là où tu poses le pouce.\nSinon il reste à la place que tu as choisie.", 13, 500, Fonts.SECONDARY)
	vb.add_child(expl)
	var t2 := Fonts.label("AFFICHAGE", 12, 700, Fonts.SECONDARY, 1)
	vb.add_child(_spacer(4))
	vb.add_child(t2)
	var fps: bool = Save.get_value("show_fps")
	var fb := Kit.button("Compteur de FPS : " + ("affiché" if fps else "caché"), Fonts.GREEN.darkened(0.25) if fps else Color(1, 1, 1, 0.12), Vector2(572, 50), 16)
	fb.pressed.connect(func():
		Save.set_value("show_fps", not bool(Save.get_value("show_fps")))
		_reopen(_open_settings))
	vb.add_child(fb)


func _reopen(fn: Callable) -> void:
	fn.call()
	sheet.modulate.a = 1.0
	sheet_spring = Spring.new(1.0, 1.0, 0.32)
	sheet_spring.target = 1.0


func _open_joy_editor() -> void:
	if joy_editor:
		return
	joy_editor = JoyEditor.new()
	joy_editor.closed.connect(func(): joy_editor = null)
	root.add_child(joy_editor)


# ---------- Mode admin ----------
func _open_admin() -> void:
	var card := _open_sheet("Mode admin", 640.0, 520.0)
	var on := Save.get_flag("admin")
	var info := Fonts.label("Pour tester le jeu. En partie, les raccourcis F1 à F11 s'affichent en haut à gauche.", 14, 500, Fonts.SECONDARY)
	info.position = Vector2(34, 70)
	info.size = Vector2(570, 40)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(info)
	var actions := [
		["Mode admin : " + ("ACTIVÉ" if on else "désactivé"), Fonts.GREEN if on else Color(1, 1, 1, 0.14), func(): Save.set_flag("admin", not Save.get_flag("admin"))],
		["Invincible en jeu : " + ("OUI" if Save.get_flag("god") else "non"), Fonts.GREEN if Save.get_flag("god") else Color(1, 1, 1, 0.14), func(): Save.set_flag("god", not Save.get_flag("god"))],
		["+1 000 pièces", Fonts.YELLOW.darkened(0.3), func(): Save.add_coins(1000)],
		["+10 000 pièces", Fonts.YELLOW.darkened(0.3), func(): Save.add_coins(10000)],
		["Débloquer tous les objets", Fonts.PURPLE.darkened(0.2), func(): Save.unlock_all(Items.LIST.map(func(it): return it.id))],
		["Tout réinitialiser", Fonts.RED.darkened(0.2), func(): Save.reset()],
	]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(34, 130)
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	card.add_child(grid)
	for a in actions:
		var b := Kit.button(a[0], a[1], Vector2(278, 56), 15)
		var fn: Callable = a[2]
		b.pressed.connect(func():
			fn.call()
			_refresh_stage()
			_open_admin()
			sheet.modulate.a = 1.0
			sheet_spring = Spring.new(1.0, 1.0, 0.32)
			sheet_spring.target = 1.0)
		grid.add_child(b)
		_add_hover(b)


# ---------- Classement ----------
func _open_scores() -> void:
	var card := _open_sheet("Classement", 700.0, 560.0)
	var board := Scores.load_all()
	var vb := VBoxContainer.new()
	vb.position = Vector2(32, 96)
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)
	if board.is_empty():
		vb.add_child(Fonts.label("Aucune partie pour l'instant. Lance-toi !", 16, 500, Fonts.SECONDARY))
	var medal := [Fonts.YELLOW, Color(0.8, 0.82, 0.88), Color(0.85, 0.55, 0.3)]
	for i in board.size():
		var e: Dictionary = board[i]
		var row := Kit.rounded_panel(Color(1, 1, 1, 0.05 if i % 2 == 0 else 0.0), 10)
		row.custom_minimum_size = Vector2(636, 38)
		for c in [[str(i + 1), 14.0, medal[i] if i < 3 else Fonts.SECONDARY, 800],
				[str(e.get("name", "?")), 56.0, Fonts.LABEL, 600],
				["%d:%02d" % [int(e.get("time", 0)) / 60, int(e.get("time", 0)) % 60], 200.0, Fonts.SECONDARY, 500],
				["%d zombies" % int(e.get("kills", 0)), 290.0, Fonts.SECONDARY, 500],
				["%d pièces" % int(e.get("coins", 0)), 420.0, Fonts.YELLOW, 600],
				["%d pts" % int(e.get("score", 0)), 530.0, Fonts.LABEL, 800]]:
			var l := Fonts.label(c[0], 15, c[3], c[2])
			l.position = Vector2(c[1], 8)
			row.add_child(l)
		vb.add_child(row)


# ======================= Animations =======================
func _add_hover(c: Control, amount := 1.03) -> void:
	var s = Spring.new(1.0, 0.75, 0.3)
	hover_springs.append([c, s])
	c.resized.connect(func(): c.pivot_offset = c.size / 2.0)
	c.mouse_entered.connect(func(): s.target = amount)
	c.mouse_exited.connect(func(): s.target = 1.0)
	if c is Button:
		c.button_down.connect(func(): s.target = 0.97)
		c.button_up.connect(func(): s.target = amount)


func _process(delta: float) -> void:
	anim_t += delta
	shown_coins = lerpf(shown_coins, Save.coins(), 1.0 - exp(-delta * 8.0))
	coins_label.text = str(int(round(shown_coins)))
	var f := int(anim_t * 6.0) % 4
	stage_sprite.frame = f
	stage_hat.frame = f
	stage_pet.frame = int(anim_t * 5.0) % 2
	for h in hover_springs:
		if is_instance_valid(h[0]):
			h[0].scale = Vector2.ONE * h[1].step(delta)
	if sheet:
		for n in sheet.find_children("*", "Sprite2D", true, false):
			if n.has_meta("walk"):
				n.frame = f
		var a: float = sheet_spring.step(delta)
		sheet.modulate.a = clampf(a, 0.0, 1.0)
		var card: Control = sheet.get_node_or_null("Card")
		if card:
			card.scale = Vector2.ONE * (0.96 + 0.04 * a) * sheet_k
		if sheet_closing and a < 0.02:
			_close_sheet_now()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_close_sheet()


func _spacer(h: float) -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(0, h)
	return s
