extends CanvasLayer
## Pausenmenü im Wohnzimmer (Esc): Weiter, Optionen, Hauptmenü.
## Hält das Spiel an, solange es offen ist.

var _root: Control
var _main_box: Control
var _options: OptionsPanel
var _stats: PanelContainer
var _collection: CollectionPanel
var _stats_rows: VBoxContainer


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	var panel: PanelContainer = UiStyle.panel()
	_main_box = panel
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(UiStyle.label("MENU_PAUSED", 40, UiStyle.ACCENT))
	box.add_child(UiStyle.button("MENU_RESUME", close))
	box.add_child(UiStyle.button("MENU_OPTIONS", _show_options))
	box.add_child(UiStyle.button("MENU_FINDS", func() -> void: _show_collection(0)))
	box.add_child(UiStyle.button("MENU_ACHIEVEMENTS", func() -> void: _show_collection(1)))
	box.add_child(UiStyle.button("MENU_STATS", _show_stats))
	box.add_child(UiStyle.button("MENU_FEEDBACK_FOLDER", func() -> void:
		OS.shell_open(ProjectSettings.globalize_path("user://"))))
	box.add_child(UiStyle.button("MENU_TO_MAIN", func() -> void: Game.go_to_menu()))
	var controls: Label = UiStyle.label("HUD_CONTROLS", 14, Color(0.8, 0.75, 0.7))
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.custom_minimum_size = Vector2(320, 0)
	box.add_child(controls)

	_collection = CollectionPanel.new()
	_collection.hide()
	_collection.closed.connect(func() -> void: _main_box.show())
	center.add_child(_collection)

	_options = OptionsPanel.new()
	_options.hide()
	_options.closed.connect(func() -> void: _main_box.show())
	center.add_child(_options)

	_stats = UiStyle.panel()
	_stats.hide()
	center.add_child(_stats)
	var sbox: VBoxContainer = VBoxContainer.new()
	sbox.add_theme_constant_override("separation", 10)
	_stats.add_child(sbox)
	sbox.add_child(UiStyle.label("MENU_STATS", 36, UiStyle.ACCENT))
	_stats_rows = VBoxContainer.new()
	sbox.add_child(_stats_rows)
	sbox.add_child(UiStyle.button("MENU_BACK", func() -> void:
		_stats.hide()
		_main_box.show()))
	_root.hide()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _root.visible:
			close()
		elif not Game.ui_open:
			open()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _root.visible


func open() -> void:
	_root.show()
	_main_box.show()
	_options.hide()
	_stats.hide()
	_collection.hide()
	Game.ui_open = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	_root.hide()
	Game.ui_open = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _show_collection(tab: int) -> void:
	Sfx.click()
	_main_box.hide()
	_collection.refresh()
	_collection.show()
	_collection.show_tab(tab)


func _show_stats() -> void:
	for c in _stats_rows.get_children():
		c.queue_free()
	for line in StatsText.lines():
		var l: Label = UiStyle.label(line, 22)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_stats_rows.add_child(l)
	_main_box.hide()
	_stats.show()


func _show_options() -> void:
	_main_box.hide()
	_options.show()
