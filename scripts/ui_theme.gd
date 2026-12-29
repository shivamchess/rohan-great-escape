class_name UITheme
extends RefCounted

## Cute & modern pastel design tokens + StyleBoxFlat builders with Fredoka / Nunito typography.

const CREAM := Color("#FFF8EC")
const CREAM_GLASS := Color(1.0, 0.973, 0.925, 0.92)
const WHITE := Color("#FFFFFF")
const INK := Color("#2D3436")
const INK_SOFT := Color("#5A6268")
const CORAL := Color("#FF6B6B")
const CORAL_DARK := Color("#E04F5F")
const MANGO := Color("#FFB347")
const MINT := Color("#4ECDC4")
const MINT_DARK := Color("#2FB3AA")
const SKY := Color("#5FA8D3")
const BERRY := Color("#6C5CE7")
const GOLD := Color("#FFD166")
const BLUSH := Color("#FFE5E5")
const SAGE := Color("#DFF7F2")

static var _font_title: FontVariation = null
static var _font_body: FontVariation = null


static func title_font() -> FontVariation:
	if _font_title == null:
		var base := load("res://assets/fonts/Fredoka.ttf") as FontFile
		_font_title = FontVariation.new()
		_font_title.base_font = base
		_font_title.variation_opentype = { 2003265652: 650 } # wght=650
	return _font_title


static func body_font() -> FontVariation:
	if _font_body == null:
		var base := load("res://assets/fonts/Nunito-Bold.ttf") as FontFile
		_font_body = FontVariation.new()
		_font_body.base_font = base
		_font_body.variation_opentype = { 2003265652: 700 } # wght=700
	return _font_body


static func card_style(bg: Color = CREAM_GLASS, border: Color = WHITE, radius: int = 22, border_w: int = 3, shadow_sz: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.18, 0.14, 0.10, 0.18)
	sb.shadow_size = shadow_sz
	sb.shadow_offset = Vector2(0, 6)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb


static func pill_style(bg: Color, border: Color = INK, radius: int = 18, border_w: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.18, 0.14, 0.10, 0.14)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func make_button(text: String, bg: Color, text_col: Color = WHITE, font_sz: int = 20, min_sz: Vector2 = Vector2(180, 52), border_col: Color = Color(1, 1, 1, 0.45)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", title_font())
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", text_col)
	b.add_theme_color_override("font_hover_color", text_col)
	b.add_theme_color_override("font_pressed_color", text_col)

	var normal := pill_style(bg, border_col, 24, 3)
	var hover := pill_style(bg.lightened(0.08), WHITE, 24, 3)
	var pressed := pill_style(bg.darkened(0.10), WHITE, 24, 3)
	pressed.shadow_offset = Vector2(0, 1)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	return b


static func make_label(text: String, size: int = 18, col: Color = INK, use_title: bool = false, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_override("font", title_font() if use_title else body_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


static func icon_rect(path: String, sz: int = 28) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load(path)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(sz, sz)
	return tr
