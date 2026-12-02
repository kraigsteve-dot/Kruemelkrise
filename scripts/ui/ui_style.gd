class_name UiStyle
extends RefCounted
## Gemeinsame Optik für Menüs (Hauptmenü, Pause, Optionen, Statistik):
## warme Wohnzimmerfarben, große Knöpfe, gut lesbar.

const CREAM: Color = Color(1.0, 0.96, 0.88)
const BROWN: Color = Color(0.36, 0.24, 0.16)
const ACCENT: Color = Color(0.95, 0.55, 0.25)
const PANEL_BG: Color = Color(0.2, 0.14, 0.1, 0.92)


static func panel() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(28)
	sb.border_color = ACCENT
	sb.set_border_width_all(3)
	p.add_theme_stylebox_override("panel", sb)
	return p


static func button(text_key: String, callback: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text_key
	b.custom_minimum_size = Vector2(320, 54)
	b.add_theme_font_size_override("font_size", 24)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.set_corner_radius_all(12)
		sb.set_content_margin_all(8)
		match state:
			"normal":
				sb.bg_color = Color(0.45, 0.3, 0.2)
			"hover", "focus":
				sb.bg_color = ACCENT
			"pressed":
				sb.bg_color = Color(0.8, 0.42, 0.18)
			"disabled":
				sb.bg_color = Color(0.3, 0.25, 0.22)
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.55, 0.5))
	b.pressed.connect(func() -> void:
		Sfx.click()
		callback.call())
	return b


static func label(text_key: String, size: int = 22, color: Color = CREAM) -> Label:
	var l: Label = Label.new()
	l.text = text_key
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func title(size: int = 72) -> Label:
	var l: Label = label("GAME_TITLE", size, ACCENT)
	l.add_theme_color_override("font_outline_color", BROWN)
	l.add_theme_constant_override("outline_size", 14)
	return l
