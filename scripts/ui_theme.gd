class_name PixelTheme
extends RefCounted

## Pikselli kar/kış teması: köşesiz kalın çerçeveler, sert gölge, buz mavisi.
## Tüm renkler ve yazı tipi burada. Yeni arayüz öğeleri bu temayı kullanır.

const INK := Color(0.03, 0.06, 0.10, 1.0)
const SNOW := Color(0.95, 0.98, 1.0, 1.0)
const ICE := Color(0.56, 0.83, 0.96, 1.0)
const FROST := Color(0.34, 0.66, 0.85, 1.0)
const MUTED := Color(0.62, 0.72, 0.82, 1.0)
const PANEL_BG := Color(0.043, 0.098, 0.157, 0.88)
const BUTTON_BG := Color(0.10, 0.23, 0.33, 1.0)
const BUTTON_BG_DOWN := Color(0.06, 0.15, 0.22, 1.0)
const BUTTON_OFF := Color(0.09, 0.13, 0.18, 1.0)
const DANGER := Color(1.0, 0.42, 0.40, 1.0)

const FONT_BASE := preload("res://assets/fonts/PixelifySans.ttf")

const BORDER := 3
const SHADOW := Vector2(4, 4)


static func panel_box(bg: Color, border_color: Color = ICE, shadow: bool = true) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border_color
	box.set_border_width_all(BORDER)
	box.set_corner_radius_all(0)
	box.anti_aliasing = false
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	if shadow:
		box.shadow_color = Color(INK, 0.75)
		box.shadow_offset = SHADOW
		box.shadow_size = 0
	return box


static func _no_aa(font: Font) -> Font:
	if font is FontFile:
		var file := font as FontFile
		file.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		file.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return font


## Kalın (bold) varyasyonu: aynı piksel yazı tipi, wght 700.
static func bold_font() -> Font:
	var fv := FontVariation.new()
	fv.base_font = FONT_BASE
	fv.variation_opentype = {"wght": 700}
	return fv


static func build() -> Theme:
	var theme := Theme.new()
	_no_aa(FONT_BASE)
	var bold := bold_font()
	theme.default_font = FONT_BASE
	theme.default_font_size = 16

	# Yazılar: kar beyazı, sert koyu piksel gölge.
	theme.set_color("font_color", "Label", SNOW)
	theme.set_color("font_shadow_color", "Label", Color(INK, 0.9))
	theme.set_constant("shadow_offset_x", "Label", 2)
	theme.set_constant("shadow_offset_y", "Label", 2)
	theme.set_constant("outline_size", "Label", 0)

	# Panel: koyu buz mavisi, kalın buz çerçevesi, sert gölge.
	theme.set_stylebox("panel", "Panel", panel_box(PANEL_BG, FROST))
	theme.set_stylebox("panel", "PanelContainer", panel_box(PANEL_BG, FROST))

	# Düğmeler: köşesiz, çerçeveli, basınca aşağı kayar.
	var normal := panel_box(BUTTON_BG, ICE)
	normal.border_width_bottom = 6
	var hover := panel_box(Color(0.14, 0.30, 0.42, 1.0), SNOW)
	hover.border_width_bottom = 6
	var pressed := panel_box(BUTTON_BG_DOWN, FROST)
	pressed.border_width_top = 6
	var disabled := panel_box(BUTTON_OFF, MUTED)
	disabled.border_width_bottom = 6
	theme.set_stylebox("normal", "Button", normal)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("disabled", "Button", disabled)
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_font("font", "Button", bold)
	theme.set_font_size("font_size", "Button", 24)
	theme.set_color("font_color", "Button", SNOW)
	theme.set_color("font_hover_color", "Button", SNOW)
	theme.set_color("font_pressed_color", "Button", ICE)
	theme.set_color("font_focus_color", "Button", SNOW)
	theme.set_color("font_disabled_color", "Button", MUTED)
	theme.set_constant("shadow_offset_x", "Button", 0)
	theme.set_constant("shadow_offset_y", "Button", 0)
	return theme
