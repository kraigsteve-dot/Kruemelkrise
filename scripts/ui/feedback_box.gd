extends CanvasLayer
class_name FeedbackBox
## Feedback-Taste für Tester (F2): kurze Notiz eintippen, sie landet mit Spielzeit, Geld,
## Werkzeug, Sauberkeit und Position in user://feedback.txt. Die Datei schicken Tester an Lars.
## Im Pausenmenü öffnet "Feedback-Ordner öffnen" den Ordner mit der Datei.

const FILE_PATH: String = "user://feedback.txt"

var _root: Control
var _input: TextEdit


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel: PanelContainer = UiStyle.panel()
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(UiStyle.label("FEEDBACK_TITLE", 30, UiStyle.ACCENT))
	var hint: Label = UiStyle.label("FEEDBACK_HINT", 16, UiStyle.CREAM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(560, 0)
	box.add_child(hint)
	_input = TextEdit.new()
	_input.custom_minimum_size = Vector2(560, 160)
	_input.add_theme_font_size_override("font_size", 18)
	_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.add_child(_input)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var save_b: Button = UiStyle.button("FEEDBACK_SAVE", _save)
	save_b.custom_minimum_size = Vector2(270, 50)
	row.add_child(save_b)
	var cancel_b: Button = UiStyle.button("FEEDBACK_CANCEL", close)
	cancel_b.custom_minimum_size = Vector2(270, 50)
	row.add_child(cancel_b)
	_root.hide()


func _unhandled_input(event: InputEvent) -> void:
	if not _root.visible:
		if event.is_action_pressed("feedback") and not Game.ui_open:
			open()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _root.visible


func open() -> void:
	_root.show()
	_input.text = ""
	Game.ui_open = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_input.grab_focus()


func close() -> void:
	_root.hide()
	Game.ui_open = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _save() -> void:
	var note: String = _input.text.strip_edges()
	if note != "":
		write_entry(note)
		Game.event_toast.emit(tr("FEEDBACK_SAVED"), ProjectSettings.globalize_path(FILE_PATH))
	close()


## Hängt einen Eintrag an die Feedback-Datei an. Gibt den geschriebenen Text zurück.
static func write_entry(note: String) -> String:
	var minutes: int = int(Game.play_time / 60.0)
	var zones: Array[String] = []
	for z in range(1, 6):
		if Game.is_zone_unlocked(z):
			zones.append(str(z))
	var pos: String = "-"
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null:
		var player: Node3D = tree.get_first_node_in_group("player") as Node3D
		if player != null:
			pos = "%.1f, %.1f" % [player.global_position.x, player.global_position.z]
	var lines: Array[String] = [
		"=== %s · %s ===" % [Time.get_datetime_string_from_system(false, true), _build_text()],
		"Spielzeit %d:%02d h · Geld %s · Werkzeug %s · Zonen offen: %s · Raum sauber %d %% · Position %s" % [
			minutes / 60, minutes % 60, NumberFormat.format(Game.money), Game.tool_id,
			", ".join(zones) if not zones.is_empty() else "keine", int(Game.clean_percent()), pos],
		note,
		"",
	]
	var text: String = "\n".join(lines)
	var file: FileAccess = FileAccess.open(FILE_PATH, FileAccess.READ_WRITE if FileAccess.file_exists(FILE_PATH) else FileAccess.WRITE)
	if file == null:
		return ""
	file.seek_end()
	file.store_string(text + "\n")
	file.close()
	return text


static func _build_text() -> String:
	var path: String = "res://data/build_info.json"
	if not FileAccess.file_exists(path):
		return "lokal"
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		return "Build %s" % String((data as Dictionary).get("commit", "?"))
	return "lokal"
