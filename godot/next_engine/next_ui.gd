extends Reference
# Next Engine 2.0 - helpers de interface (fontes, botões, painéis) do Eldoria.

const GOLD := Color(0.98, 0.82, 0.45)
const CREAM := Color(0.97, 0.94, 0.86)
const TEAL := Color(0.13, 0.45, 0.48)
const PANEL := Color(0.05, 0.11, 0.16, 0.88)

static func font(path: String, size: int) -> DynamicFont:
	var f := DynamicFont.new()
	var data := DynamicFontData.new()
	data.font_path = path
	f.font_data = data
	f.size = size
	f.use_filter = true
	return f

static func title_font(size: int) -> DynamicFont:
	return font("res://assets/fonts/CinzelDecorative-Bold.ttf", size)

static func body_font(size: int) -> DynamicFont:
	return font("res://assets/fonts/Rajdhani-Bold.ttf", size)

static func label(text: String, size: int, color: Color = CREAM, title := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_font_override("font", title_font(size) if title else body_font(size))
	l.add_color_override("font_color", color)
	l.add_color_override("font_color_shadow", Color(0, 0, 0, 0.65))
	l.add_constant_override("shadow_offset_x", 2)
	l.add_constant_override("shadow_offset_y", 2)
	return l

static func button(text: String, min_w := 300.0) -> Button:
	var b := Button.new()
	b.text = text
	b.rect_min_size = Vector2(min_w, 54)
	b.add_font_override("font", body_font(28))
	b.add_color_override("font_color", CREAM)
	b.add_color_override("font_color_hover", Color(1, 1, 1))
	b.add_color_override("font_color_pressed", GOLD)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.22, 0.28, 0.92)
	normal.border_color = GOLD
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(10)
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.13, 0.38, 0.42, 0.97)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.35, 0.27, 0.1, 0.97)
	b.add_stylebox_override("normal", normal)
	b.add_stylebox_override("hover", hover)
	b.add_stylebox_override("pressed", pressed)
	b.add_stylebox_override("focus", hover)
	return b

static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL
	s.border_color = Color(0.98, 0.82, 0.45, 0.75)
	s.set_border_width_all(2)
	s.set_corner_radius_all(14)
	s.content_margin_left = 26
	s.content_margin_right = 26
	s.content_margin_top = 20
	s.content_margin_bottom = 20
	p.add_stylebox_override("panel", s)
	return p

static func center(ctrl: Control) -> CenterContainer:
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_WIDE)
	c.add_child(ctrl)
	return c
