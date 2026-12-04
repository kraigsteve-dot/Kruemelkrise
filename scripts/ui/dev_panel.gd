extends CanvasLayer
class_name DevPanel
## Dev-Modus (nur über den Knopf im Hauptmenü): F1 öffnet ein Panel zum Testen.
## Unendlich Geld, Werkzeuge direkt wählen, Upgrades/Zonen freischalten,
## Ereignisse auslösen, Funde zeigen, Ring, Antrag und Asset-Galerie.
## Der echte Spielstand wird im Dev-Modus nie überschrieben.

const TOOLS: Array[String] = ["W0", "W1", "W2", "W3", "W4", "W4b", "W5", "W6", "W7", "W8", "W9", "W10"]
const GALLERY_SCENE: String = "res://scenes/dev/asset_gallery.tscn"

var _root: Control
var _money_btn: Button
var _tool_label: Label
var _speed_btn: Button
var _cam_btn: Button
var _hud_btn: Button
var _badge: Label
var _find_index: int = 0
var _status: Label


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS

	var badge: Label = UiStyle.label("DEV-MODUS · F1", 18, Color(1.0, 0.45, 0.35))
	_badge = badge
	badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	badge.position.y += 6
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(badge)

	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_root.custom_minimum_size = Vector2(380, 0)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var panel: PanelContainer = UiStyle.panel()
	panel.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	panel.offset_left = 12
	panel.offset_top = 40
	panel.offset_bottom = -12
	panel.offset_right = 392
	_root.add_child(panel)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)

	box.add_child(UiStyle.label("Dev-Modus", 28))
	_status = UiStyle.label("", 16, Color(0.85, 0.95, 0.7))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)

	_section(box, "Geld & Upgrades")
	_money_btn = _btn(box, "", _toggle_money)
	_btn(box, "Alle Upgrades kaufen", _buy_all)
	_btn(box, "Alle Zonen öffnen", _open_zones)
	_btn(box, "Upgrades zurücksetzen", _reset_upgrades)

	_section(box, "Werkzeug")
	var row: HBoxContainer = HBoxContainer.new()
	box.add_child(row)
	var prev: Button = _btn(row, "◀", func() -> void: _step_tool(-1))
	prev.custom_minimum_size = Vector2(48, 36)
	prev.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tool_label = UiStyle.label("", 17)
	_tool_label.custom_minimum_size = Vector2(240, 0)
	_tool_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tool_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tool_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(_tool_label)
	var next: Button = _btn(row, "▶", func() -> void: _step_tool(1))
	next.custom_minimum_size = Vector2(48, 36)
	next.size_flags_horizontal = Control.SIZE_SHRINK_END
	_btn(box, "Werkzeug wieder nach Käufen", _clear_tool)
	_speed_btn = _btn(box, "", _toggle_speed)

	_section(box, "Ereignisse")
	_btn(box, "Goldener Keks", _cookie)
	_btn(box, "Robbie unters Sofa", _robbie)
	_btn(box, "Katze kommt rein", _cat)
	_btn(box, "Schwiegermutter (30 s)", _mother)
	_btn(box, "Nächster Fund zeigen", _next_find)

	_section(box, "Ring & Ende")
	_btn(box, "Ring aufdecken", _reveal_ring)
	_btn(box, "Zum Ring teleportieren", _teleport_ring)
	_btn(box, "Antrags-Szene starten", _proposal)

	_section(box, "Trailer")
	_cam_btn = _btn(box, "", _toggle_free_cam)
	_hud_btn = _btn(box, "", _toggle_hud)
	box.add_child(UiStyle.label("Freie Kamera: WASD, Leertaste hoch, Strg runter, Turbo-Taste schnell", 14, Color(0.8, 0.8, 0.8)))

	_section(box, "Assets")
	_btn(box, "Asset-Galerie (Modelle & Sounds)", _gallery)
	_btn(box, "Dev-Modus beenden", func() -> void: Game.go_to_menu())

	Game.stats_changed.connect(_refresh)
	_root.hide()
	_refresh()


func _section(box: VBoxContainer, text: String) -> void:
	var l: Label = UiStyle.label(text, 20, Color(1.0, 0.8, 0.45))
	box.add_child(l)


func _btn(parent: Control, text: String, cb: Callable) -> Button:
	var b: Button = UiStyle.button(text, cb)
	b.add_theme_font_size_override("font_size", 18)
	b.custom_minimum_size.y = 36
	parent.add_child(b)
	return b


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("dev_panel"):
		toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("dev_free_cam"):
		_toggle_free_cam()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("dev_hide_hud"):
		_toggle_hud()
		get_viewport().set_input_as_handled()
	elif _root.visible and event.is_action_pressed("ui_cancel"):
		toggle()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _root.visible


func toggle() -> void:
	if _root.visible:
		_root.hide()
		Game.ui_open = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif not Game.ui_open:
		_root.show()
		Game.ui_open = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_refresh()


func _refresh() -> void:
	if _money_btn == null:
		return
	_money_btn.text = "Unendlich Geld: %s" % ("AN" if Game.dev_infinite_money else "aus")
	_speed_btn.text = "Schnell laufen: %s" % ("AN (×3)" if Game.dev_speed > 1.0 else "aus")
	_cam_btn.text = "Freie Kamera (F3): %s" % ("AN" if Game.dev_free_cam else "aus")
	_hud_btn.text = "Anzeigen ausblenden (F4): %s" % ("AN" if Game.dev_hide_hud else "aus")
	var id: String = Game.tool_id
	var name: String = "Bloße Hände" if id == "W0" else Game.upgrade_name(id)
	_tool_label.text = "%s – %s%s" % [id, name, "" if Game.dev_tool_override == "" else " (gewählt)"]


func _say(text: String) -> void:
	_status.text = text


# ---------------------------------------------------------------------------
# Aktionen
# ---------------------------------------------------------------------------

func _toggle_money() -> void:
	Game.dev_infinite_money = not Game.dev_infinite_money
	if Game.dev_infinite_money:
		Game.money = Game.DEV_MONEY
		Game.money_changed.emit(Game.money)
	_refresh()


func _buy_all() -> void:
	var n: int = Game.dev_unlock_all(false)
	_say("%d Upgrades auf Maximum." % n)


func _open_zones() -> void:
	Game.dev_unlock_all(true)
	_say("Alle Zonen offen.")


func _reset_upgrades() -> void:
	Game.levels = {}
	Game.dev_tool_override = ""
	Game._recompute()
	Game.stats_changed.emit()
	toggle()
	get_tree().reload_current_scene()


func _step_tool(dir: int) -> void:
	var idx: int = TOOLS.find(Game.tool_id)
	idx = wrapi(idx + dir, 0, TOOLS.size())
	Game.dev_tool_override = TOOLS[idx]
	Game._recompute()
	Game.stats_changed.emit()
	_refresh()


func _clear_tool() -> void:
	Game.dev_tool_override = ""
	Game._recompute()
	Game.stats_changed.emit()
	_refresh()


func _toggle_speed() -> void:
	Game.dev_speed = 1.0 if Game.dev_speed > 1.0 else 3.0
	_refresh()


func _toggle_free_cam() -> void:
	Game.dev_free_cam = not Game.dev_free_cam
	_refresh()


## Blendet alle Anzeigen aus (HUD, Zielpanel, Hinweise, Saugkreis, Werkzeug) – für saubere Aufnahmen.
func _toggle_hud() -> void:
	Game.dev_hide_hud = not Game.dev_hide_hud
	var scene: Node = get_tree().current_scene
	if scene != null:
		for layer_node in scene.find_children("*", "CanvasLayer", true, false):
			if layer_node == self or String(layer_node.name) in ["PauseMenu", "Shop"]:
				continue
			(layer_node as CanvasLayer).visible = not Game.dev_hide_hud
	_badge.visible = not Game.dev_hide_hud
	_refresh()


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D


func _cookie() -> void:
	var cookie: Node = get_tree().get_first_node_in_group("golden_cookie")
	if cookie == null:
		_say("Kein Keks-Spawner in der Szene.")
		return
	var p: Node3D = _player()
	var at: Vector3 = Vector3.INF
	if p != null:
		at = p.global_position - p.global_transform.basis.z * 2.5
		at.y = 0.0
	cookie.spawn_now(at)
	toggle()


func _robbie() -> void:
	var swarm: Node = get_tree().get_first_node_in_group("robbie_swarm")
	if swarm == null:
		_say("Kein Robbie-Schwarm.")
		return
	if Game.helper_rate <= 0.0 or swarm.get("_robbies") == null or (swarm.get("_robbies") as Array).is_empty():
		Game.dev_buy("H2")
		swarm.call("_sync_count")
	swarm.send_robbie_to_sofa()
	_say("Robbie fährt zum Sofa.")


func _cat() -> void:
	var life: Node = get_tree().get_first_node_in_group("room_life")
	if life == null:
		_say("Kein Raumleben.")
		return
	life.call("dev_cat_visit")
	_say("Die Katze kommt.")


func _mother() -> void:
	Game.dev_buy("X3")
	Game.mother_time_left = 30.0
	Game.boost_activated.emit("mother_in_law")
	toggle()


func _next_find() -> void:
	if Game.finds.is_empty():
		return
	var f: Dictionary = Game.finds[_find_index % Game.finds.size()]
	_find_index += 1
	Game._give_find(f)
	toggle()


func _reveal_ring() -> void:
	var r: String = Game.dev_reveal_ring()
	_say(r)


func _teleport_ring() -> void:
	if Game.ring_state != "visible":
		Game.dev_reveal_ring()
	var p: Node3D = _player()
	if p == null:
		return
	var pos: Vector3 = Game.ring_position
	var dir: Vector3 = Vector3(-pos.x, 0, -pos.z).normalized() if Vector2(pos.x, pos.z).length() > 0.5 else Vector3.BACK
	p.global_position = Vector3(pos.x, 0.1, pos.z) + dir * 1.0
	p.look_at(Vector3(pos.x, p.global_position.y, pos.z), Vector3.UP)
	toggle()


func _proposal() -> void:
	Game.ui_open = false
	get_tree().paused = false
	get_tree().change_scene_to_file(Game.PROPOSAL_SCENE)


func _gallery() -> void:
	Game.ui_open = false
	get_tree().paused = false
	get_tree().change_scene_to_file(GALLERY_SCENE)
