extends RefCounted
## Polices et couleurs système façon Apple.
## La police système est utilisée : SF Pro sur Mac, Segoe UI sur Windows.

const RED := Color("#FF453A")
const ORANGE := Color("#FF9F0A")
const YELLOW := Color("#FFD60A")
const GREEN := Color("#30D158")
const BLUE := Color("#0A84FF")
const PURPLE := Color("#BF5AF2")
const TEAL := Color("#64D2FF")
const LABEL := Color(1, 1, 1, 0.96)
const SECONDARY := Color(0.92, 0.92, 0.96, 0.6)

const NAMES := ["SF Pro Display", "SF Pro Text", "Segoe UI Variable Display", "Segoe UI", "Helvetica Neue", "Inter", "Arial"]

static var _cache := {}


## weight : 400 normal, 600 semi-gras, 700 gras.  tracking : espacement des lettres en px.
static func font(weight := 500, tracking := 0) -> Font:
	var key := "%d_%d" % [weight, tracking]
	if _cache.has(key):
		return _cache[key]
	var sys := SystemFont.new()
	sys.font_names = PackedStringArray(NAMES)
	sys.font_weight = weight
	sys.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	var f: Font = sys
	if tracking != 0:
		var v := FontVariation.new()
		v.base_font = sys
		v.spacing_glyph = tracking
		f = v
	_cache[key] = f
	return f


static func label(text: String, size: int, weight := 500, color := LABEL, tracking := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight, tracking))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
