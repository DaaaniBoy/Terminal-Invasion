class_name Style
extends RefCounted
## Paleta Lo-Fi Cyberpunk + tema da interface "Terminal".

const BG := Color("070b10")
const PANEL := Color("0b121a")
const PANEL2 := Color("111c27")
const LINE := Color("1f3b3f")
const GREEN := Color("39ff88")
const CYAN := Color("33e1ff")
const MAGENTA := Color("ff3fa4")
const AMBER := Color("ffb000")
const RED := Color("ff4455")
const TEXT := Color("c8f7dc")
const DIM := Color("4f7f70")

static var _font: Font
static var _bold: Font


static func font() -> Font:
	if _font == null:
		_font = _sys(400)
	return _font


static func font_bold() -> Font:
	if _bold == null:
		_bold = _sys(700)
	return _bold


static func _sys(weight: int) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "Lucida Console", "Courier New", "monospace"])
	f.font_weight = weight
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return f


static func class_color(cls: String) -> Color:
	match cls:
		Balance.INJ:
			return GREEN
		Balance.OTI:
			return CYAN
		Balance.OPE:
			return MAGENTA
	return TEXT


static func class_tag(cls: String) -> String:
	return L.t({Balance.INJ: "INJ", Balance.OTI: "OTM", Balance.OPE: "OPR"}.get(cls, "???"))


static func box(bg: Color, border: Color, bw := 1, radius := 0, margin := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s


static func label(text: String, size := 16, color := TEXT, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", font_bold())
	return l


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


const BIG_SUFFIXES := [[1e18, "quint"], [1e15, "quatri"], [1e12, "tri"], [1e9, "bi"]]
const BIG_SUFFIXES_EN := [[1e18, "Qi"], [1e15, "Qa"], [1e12, "T"], [1e9, "B"]]


## Números com separador de milhar; a partir de 1 bilhão vira compacto ("494,1 quatri").
## Em inglês: "1,234,567" e "494.1 Qa".
static func fmt(n) -> String:
	var en := L.lang == "en"
	var f := float(n)
	if absf(f) >= 1e9:
		for suf in (BIG_SUFFIXES_EN if en else BIG_SUFFIXES):
			if absf(f) >= suf[0]:
				var txt := "%.1f %s" % [f / suf[0], suf[1]]
				return txt if en else txt.replace(".", ",")
	var s := str(int(n))
	var neg := s.begins_with("-")
	if neg:
		s = s.substr(1)
	var out := ""
	while s.length() > 3:
		out = ("," if en else ".") + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if neg else "") + s + out


static func clk(c: float) -> String:
	if is_equal_approx(c, roundf(c)):
		return "x" + fmt(int(roundf(c)))
	return "x%.1f" % c


static func button(text: String, color := GREEN, min_w := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if min_w > 0:
		b.custom_minimum_size.x = min_w
	if color != GREEN:
		b.add_theme_stylebox_override("normal", _btn(Color(color, 0.06), color))
		b.add_theme_stylebox_override("hover", _btn(color, color))
		b.add_theme_stylebox_override("pressed", _btn(color.darkened(0.3), color))
		b.add_theme_color_override("font_color", color)
	b.pressed.connect(func(): Sfx.play("click"))
	return b


static func _btn(bg: Color, border: Color) -> StyleBoxFlat:
	var s := box(bg, border, 1, 0, 10)
	s.content_margin_left = 18
	s.content_margin_right = 18
	return s


static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 16
	t.set_color("font_color", "Label", TEXT)

	t.set_stylebox("normal", "Button", _btn(Color(GREEN, 0.06), GREEN))
	t.set_stylebox("hover", "Button", _btn(GREEN, GREEN))
	t.set_stylebox("pressed", "Button", _btn(GREEN.darkened(0.3), GREEN))
	t.set_stylebox("disabled", "Button", _btn(Color(DIM, 0.04), Color(DIM, 0.5)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", GREEN)
	t.set_color("font_hover_color", "Button", BG)
	t.set_color("font_pressed_color", "Button", BG)
	t.set_color("font_hover_pressed_color", "Button", BG)
	t.set_color("font_focus_color", "Button", GREEN)
	t.set_color("font_disabled_color", "Button", DIM)
	t.set_font("font", "Button", font_bold())

	t.set_stylebox("panel", "PanelContainer", box(Color(PANEL, 0.92), LINE, 1, 0, 12))
	t.set_stylebox("panel", "Panel", box(Color(PANEL, 0.92), LINE, 1, 0, 12))

	t.set_font("normal_font", "RichTextLabel", font())
	t.set_font("bold_font", "RichTextLabel", font_bold())
	t.set_font_size("normal_font_size", "RichTextLabel", 12)
	t.set_font_size("bold_font_size", "RichTextLabel", 12)
	t.set_color("default_color", "RichTextLabel", TEXT)

	t.set_stylebox("panel", "TooltipPanel", box(PANEL2, GREEN, 1, 0, 8))
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font_size("font_size", "TooltipLabel", 13)

	var sep := StyleBoxLine.new()
	sep.color = LINE
	sep.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep)
	return t
