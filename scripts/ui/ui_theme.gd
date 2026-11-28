class_name UiTheme
extends RefCounted
## Dark theme for all screens; big touch targets.

const BG := Color("0f0d14")
const PANEL := Color("1b1822")
const TEXT := Color("e6e0d6")
const DIM := Color("8f8796")
const ACCENT := Color("b8402e")
const GOOD := Color("6fae7a")
const KI := Color("5f8fc4")
const GOLD := Color("d6b25e")


static func box(color: Color, border := Color("4a4250"), radius := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


static func build() -> Theme:
	var t := Theme.new()
	t.default_font_size = 15
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", TEXT)
	t.set_color("font_pressed_color", "Button", TEXT)
	t.set_color("font_focus_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", Color(DIM, 0.6))
	t.set_stylebox("normal", "Button", box(Color("24202c")))
	t.set_stylebox("hover", "Button", box(Color("2c2735")))
	t.set_stylebox("pressed", "Button", box(Color("3a2a30"), ACCENT))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("disabled", "Button", box(Color("18151d"), Color("2a2630")))
	t.set_stylebox("panel", "PanelContainer", box(PANEL, Color("3a3440"), 8))
	var bar_bg := box(Color("120f16"), Color("3a3440"), 3)
	bar_bg.set_content_margin_all(0)
	t.set_stylebox("background", "ProgressBar", bar_bg)
	var bar_fill := box(ACCENT, ACCENT, 3)
	bar_fill.set_content_margin_all(0)
	t.set_stylebox("fill", "ProgressBar", bar_fill)
	t.set_constant("separation", "VBoxContainer", 8)
	t.set_constant("separation", "HBoxContainer", 8)
	return t
