extends RefCounted
## Petits outils pour construire l'interface style Apple.

const Fonts := preload("res://scripts/ui/theme_fonts.gd")
const Glass := preload("res://scripts/ui/glass_panel.gd")


static func glass(pos: Vector2, size: Vector2, radius := 20.0, tint := Color(0.07, 0.08, 0.10, 0.6), blur := 8.0) -> ColorRect:
	var g := Glass.new()
	g.position = pos
	g.size = size
	g.radius = radius
	g.tint = tint
	g.blur = blur
	return g


static func button(text: String, col: Color, size := Vector2(200, 50), font_size := 18) -> Button:
	var b := Button.new()
	b.text = text
	b.size = size
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", Fonts.font(600))
	b.add_theme_font_size_override("font_size", font_size)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": col, "hover": col.lightened(0.12), "pressed": col.darkened(0.15), "disabled": Color(col, col.a * 0.4)}[state]
		sb.set_corner_radius_all(int(size.y / 2))
		sb.anti_aliasing = true
		b.add_theme_stylebox_override(state, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.4))
	return b


static func rounded_panel(col: Color, radius: int, border := Color.TRANSPARENT, border_w := 0) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	if border_w > 0:
		sb.border_color = border
		sb.set_border_width_all(border_w)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func icon(tex: Texture2D, pos: Vector2, size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.position = pos
	r.size = size
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
