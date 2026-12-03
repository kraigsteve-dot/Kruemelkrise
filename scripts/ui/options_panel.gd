class_name OptionsPanel
extends PanelContainer
## Optionen: Lautstärken, Maus (Empfindlichkeit, invertieren), Sichtfeld, Krümel-Details,
## Vollbild, Sprache und Tastenbelegung. Wird im Hauptmenü und im Pausenmenü benutzt.
## Änderungen gelten sofort. Lang genug zum Scrollen.

signal closed

var _rebind_action: String = ""
var _rebind_buttons: Dictionary = {}   # Aktion -> Button


func _init() -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = UiStyle.PANEL_BG
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(24)
	sb.border_color = UiStyle.ACCENT
	sb.set_border_width_all(3)
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(640, 0)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var outer: VBoxContainer = VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	add_child(outer)
	outer.add_child(UiStyle.label("MENU_OPTIONS", 34, UiStyle.ACCENT))

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(600, 430)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	scroll.add_child(box)

	box.add_child(_section("OPT_SECTION_AUDIO"))
	box.add_child(_slider_row("OPT_MUSIC", Settings.music_volume, 0.0, 1.0, 0.05, "music_volume"))
	box.add_child(_slider_row("OPT_SFX", Settings.sfx_volume, 0.0, 1.0, 0.05, "sfx_volume"))

	box.add_child(_section("OPT_SECTION_CONTROLS"))
	box.add_child(_slider_row("OPT_MOUSE", Settings.mouse_sensitivity, 0.3, 3.0, 0.05, "mouse_sensitivity"))
	box.add_child(_check_row("OPT_INVERT_Y", Settings.invert_y, "invert_y"))
	box.add_child(_slider_row("OPT_FOV", Settings.fov, 60.0, 100.0, 1.0, "fov", true))

	box.add_child(_section("OPT_SECTION_GRAPHICS"))
	var detail: Control = _slider_row("OPT_CRUMBS", float(Settings.crumb_detail), 0.0, 2.0, 1.0, "crumb_detail")
	box.add_child(detail)
	box.add_child(UiStyle.label("OPT_CRUMBS_HINT", 14, Color(0.85, 0.78, 0.68)))
	box.add_child(_check_row("OPT_FULLSCREEN", Settings.fullscreen, "fullscreen"))

	box.add_child(_section("OPT_SECTION_KEYS"))
	for action in Settings.REBINDABLE:
		box.add_child(_key_row(action))
	box.add_child(UiStyle.button("OPT_KEYS_RESET", func() -> void:
		Settings.reset_bindings()
		_refresh_keys()))

	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	outer.add_child(bottom)
	var lang: Button = UiStyle.button("OPT_LANGUAGE", func() -> void: Game.toggle_locale())
	lang.custom_minimum_size = Vector2(280, 50)
	bottom.add_child(lang)
	var back: Button = UiStyle.button("MENU_BACK", func() -> void:
		_rebind_action = ""
		hide()
		closed.emit())
	back.custom_minimum_size = Vector2(280, 50)
	bottom.add_child(back)


## Wartet auf die nächste Taste/Maustaste, wenn eine Belegung geändert wird.
func _input(event: InputEvent) -> void:
	if _rebind_action == "" or not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: InputEventKey = event
		if key.physical_keycode == KEY_ESCAPE or key.keycode == KEY_ESCAPE:
			_rebind_action = ""   # Abbrechen
		else:
			Settings.rebind(_rebind_action, event)
			_rebind_action = ""
		get_viewport().set_input_as_handled()
		_refresh_keys()
	elif event is InputEventMouseButton and event.pressed:
		Settings.rebind(_rebind_action, event)
		_rebind_action = ""
		get_viewport().set_input_as_handled()
		_refresh_keys()


func _section(key: String) -> Label:
	var l: Label = UiStyle.label(key, 20, Color(1.0, 0.75, 0.45))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _row_label(key: String) -> Label:
	var l: Label = UiStyle.label(key, 19)
	l.custom_minimum_size = Vector2(230, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _slider_row(key: String, value: float, lo: float, hi: float, step: float, setting: String, show_value: bool = false) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(_row_label(key))
	var s: HSlider = HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if step >= 1.0 and hi - lo <= 4.0:
		s.tick_count = int(hi - lo) + 1
		s.ticks_on_borders = true
	row.add_child(s)
	var value_label: Label = null
	if show_value:
		value_label = UiStyle.label("%d°" % int(value), 17)
		value_label.custom_minimum_size = Vector2(50, 0)
		row.add_child(value_label)
	s.value_changed.connect(func(v: float) -> void:
		Settings.set_value(setting, v)
		if value_label != null:
			value_label.text = "%d°" % int(v))
	return row


func _check_row(key: String, value: bool, setting: String) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_child(_row_label(key))
	var c: CheckButton = CheckButton.new()
	c.button_pressed = value
	c.toggled.connect(func(on: bool) -> void: Settings.set_value(setting, on))
	row.add_child(c)
	return row


func _key_row(action: String) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(_row_label("ACTION_" + action.to_upper()))
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(220, 40)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(func() -> void:
		Sfx.click()
		_rebind_action = action
		_refresh_keys())
	row.add_child(b)
	_rebind_buttons[action] = b
	_refresh_key(action)
	return row


func _refresh_keys() -> void:
	for action in _rebind_buttons:
		_refresh_key(action)


func _refresh_key(action: String) -> void:
	var b: Button = _rebind_buttons[action]
	b.text = tr("OPT_PRESS_KEY") if action == _rebind_action else Settings.action_label(action)
