class_name OptionsPanel
extends PanelContainer
## Optionen: Musik, Effekte, Mausempfindlichkeit, Vollbild, Sprache.
## Wird im Hauptmenü und im Pausenmenü benutzt. Änderungen gelten sofort.

signal closed


func _init() -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = UiStyle.PANEL_BG
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(28)
	sb.border_color = UiStyle.ACCENT
	sb.set_border_width_all(3)
	add_theme_stylebox_override("panel", sb)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	box.add_child(UiStyle.label("MENU_OPTIONS", 36, UiStyle.ACCENT))
	box.add_child(_slider_row("OPT_MUSIC", Settings.music_volume, 0.0, 1.0, "music_volume"))
	box.add_child(_slider_row("OPT_SFX", Settings.sfx_volume, 0.0, 1.0, "sfx_volume"))
	box.add_child(_slider_row("OPT_MOUSE", Settings.mouse_sensitivity, 0.3, 3.0, "mouse_sensitivity"))

	var detail: Control = _slider_row("OPT_CRUMBS", float(Settings.crumb_detail), 0.0, 2.0, "crumb_detail")
	(detail.get_child(1) as HSlider).step = 1.0
	(detail.get_child(1) as HSlider).tick_count = 3
	(detail.get_child(1) as HSlider).ticks_on_borders = true
	box.add_child(detail)
	box.add_child(UiStyle.label("OPT_CRUMBS_HINT", 15, Color(0.85, 0.78, 0.68)))

	var fs: CheckButton = CheckButton.new()
	fs.text = "OPT_FULLSCREEN"
	fs.button_pressed = Settings.fullscreen
	fs.add_theme_font_size_override("font_size", 22)
	fs.add_theme_color_override("font_color", UiStyle.CREAM)
	fs.toggled.connect(func(on: bool) -> void: Settings.set_value("fullscreen", on))
	box.add_child(fs)

	var lang: Button = UiStyle.button("OPT_LANGUAGE", func() -> void: Game.toggle_locale())
	box.add_child(lang)
	box.add_child(UiStyle.button("MENU_BACK", func() -> void:
		hide()
		closed.emit()))


func _slider_row(key: String, value: float, lo: float, hi: float, setting: String) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var l: Label = UiStyle.label(key, 22)
	l.custom_minimum_size = Vector2(240, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(l)
	var s: HSlider = HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(280, 32)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(v: float) -> void: Settings.set_value(setting, v))
	row.add_child(s)
	return row
