extends Control
## Hauptmenü: Weiterspielen, Neues Spiel, Optionen, Beenden.
## Im Hintergrund rieseln bunte Krümel.

const CRUMB_COLORS: Array[Color] = [
	Color(0.80, 0.62, 0.38), Color(0.93, 0.27, 0.27), Color(0.97, 0.78, 0.25),
	Color(0.25, 0.82, 0.80), Color(1.00, 0.45, 0.65), Color(0.45, 0.85, 0.45),
]

var _main_box: Control
var _options: OptionsPanel
var _dev_button: Button
var _outer: Control
var _collection: CollectionPanel
var _continue: Button
var _new_game: Button
var _info: Label
var _new_armed: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Game.playing = false
	Game.ui_open = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.play_music("menu")

	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.93, 0.85, 0.72)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var carpet: ColorRect = ColorRect.new()
	carpet.color = Color(0.72, 0.3, 0.27)
	carpet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carpet.anchor_top = 0.72
	carpet.anchor_right = 1.0
	carpet.anchor_bottom = 1.0
	add_child(carpet)
	_add_crumb_rain()

	# Vollflächige Container dürfen keine Klicks schlucken (sonst kommen sie nicht bei den Knöpfen an).
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var outer: VBoxContainer = VBoxContainer.new()
	outer.add_theme_constant_override("separation", 26)
	center.add_child(outer)
	_outer = outer
	outer.add_child(UiStyle.title(84))
	var tagline: Label = UiStyle.label("MENU_TAGLINE", 24, UiStyle.BROWN)
	outer.add_child(tagline)

	var panel: PanelContainer = UiStyle.panel()
	_main_box = panel
	outer.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	_continue = UiStyle.button("MENU_CONTINUE", _on_continue)
	box.add_child(_continue)
	_info = UiStyle.label("", 18, Color(0.9, 0.82, 0.7))
	box.add_child(_info)
	_new_game = UiStyle.button("MENU_NEW_GAME", _on_new_game)
	box.add_child(_new_game)
	box.add_child(UiStyle.button("MENU_OPTIONS", _show_options))
	box.add_child(UiStyle.button("MENU_COLLECTION", _show_collection))
	if OS.get_name() != "Web":
		box.add_child(UiStyle.button("MENU_QUIT", func() -> void: get_tree().quit()))

	_options = OptionsPanel.new()
	_options.hide()
	_options.closed.connect(func() -> void: _main_box.show())
	outer.add_child(_options)

	var coll_center: CenterContainer = CenterContainer.new()
	coll_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	coll_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(coll_center)
	_collection = CollectionPanel.new()
	_collection.hide()
	_collection.closed.connect(func() -> void: _outer.show())
	coll_center.add_child(_collection)

	# Dev-Modus: frisches Wohnzimmer mit unendlich Geld, speichert nichts (F1 im Spiel).
	var dev: Button = UiStyle.button("MENU_DEV", func() -> void: Game.start_dev_mode())
	dev.add_theme_font_size_override("font_size", 16)
	dev.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	dev.position += Vector2(16, -52)
	add_child(dev)
	_dev_button = dev

	var version: Label = UiStyle.label(_version_text(), 16, UiStyle.BROWN)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	version.position -= Vector2(16, 12)
	add_child(version)

	Game.locale_changed.connect(_refresh)
	_refresh()
	if Game.has_save():
		_continue.grab_focus()
	else:
		_new_game.grab_focus()


## Version + Build-Kennung (Commit), damit man sieht, welcher Build läuft.
func _version_text() -> String:
	var text: String = "v" + str(ProjectSettings.get_setting("application/config/version", ""))
	if FileAccess.file_exists("res://data/build_info.json"):
		var info: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/build_info.json"))
		if info is Dictionary:
			text += "  ·  Build %s (%s)" % [info.get("commit", "?"), info.get("date", "?")]
	return text


func _refresh() -> void:
	var has_save: bool = Game.has_save()
	_continue.disabled = not has_save
	_continue.visible = has_save
	_info.visible = has_save
	if has_save:
		var minutes: int = int(Game.play_time / 60.0)
		_info.text = tr("MENU_SAVE_INFO") % [minutes / 60, minutes % 60, NumberFormat.format(Game.money)]
	_new_game.text = "MENU_NEW_GAME_CONFIRM" if _new_armed else "MENU_NEW_GAME"


func _on_continue() -> void:
	get_tree().change_scene_to_file(Game.MAIN_SCENE)


func _on_new_game() -> void:
	if Game.has_save() and not _new_armed:
		_new_armed = true
		_refresh()
		return
	Game.new_game()
	get_tree().change_scene_to_file(Game.MAIN_SCENE)


func _show_collection() -> void:
	_new_armed = false
	_refresh()
	_outer.hide()
	_collection.show()


func _show_options() -> void:
	_new_armed = false
	_refresh()
	_main_box.hide()
	_options.show()


func _add_crumb_rain() -> void:
	for i in CRUMB_COLORS.size():
		var p: CPUParticles2D = CPUParticles2D.new()
		p.amount = 14
		p.lifetime = 9.0
		p.preprocess = 9.0
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(1100, 10)
		p.position = Vector2(640, -30)
		p.direction = Vector2(0, 1)
		p.spread = 10.0
		p.gravity = Vector2(0, 30)
		p.initial_velocity_min = 30.0
		p.initial_velocity_max = 70.0
		p.angular_velocity_min = -90.0
		p.angular_velocity_max = 90.0
		p.scale_amount_min = 4.0
		p.scale_amount_max = 9.0
		p.color = CRUMB_COLORS[i]
		add_child(p)
