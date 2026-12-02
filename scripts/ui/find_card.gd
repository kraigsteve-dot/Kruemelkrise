class_name FindCard
extends Control
## Große Fund-Karte in der Bildschirmmitte: drehendes 3D-Modell, Name,
## Beschreibung und Geldbetrag. Mehrere Funde kommen nacheinander (Warteschlange).
## Blockiert keine Eingaben – man kann weitersaugen.

const FIND_SCENE_PATH: String = "res://scenes/items/finds/%s.tscn"
const SHOW_TIME_NEW: float = 2.8
const SHOW_TIME_REPEAT: float = 1.8
const MAX_QUEUE: int = 3

var _queue: Array[Dictionary] = []
var _busy: bool = false
var _card: PanelContainer
var _viewport: SubViewport
var _model_root: Node3D
var _new_label: Label
var _name_label: Label
var _gag_label: Label
var _value_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.offset_top = 70.0   # etwas unter die Mitte, damit Erfolgs-Meldungen oben frei bleiben
	add_child(center)

	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.11, 0.08, 0.97)
	sb.set_corner_radius_all(22)
	sb.set_content_margin_all(22)
	sb.border_color = Color(1.0, 0.82, 0.35)
	sb.set_border_width_all(4)
	_card.add_theme_stylebox_override("panel", sb)
	center.add_child(_card)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.custom_minimum_size = Vector2(420, 0)
	_card.add_child(box)

	_new_label = _make_label(20, Color(0.5, 1.0, 0.6))
	box.add_child(_new_label)

	var vpc: SubViewportContainer = SubViewportContainer.new()
	vpc.custom_minimum_size = Vector2(190, 190)
	vpc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vpc.stretch = true
	vpc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(vpc)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.world_3d = World3D.new()   # eigene kleine Bühne, nicht das Wohnzimmer
	_viewport.transparent_bg = true
	_viewport.size = Vector2i(190, 190)
	vpc.add_child(_viewport)
	_build_stage()

	_name_label = _make_label(34, Color(1.0, 0.85, 0.4))
	box.add_child(_name_label)
	_gag_label = _make_label(20, Color(0.95, 0.9, 0.82))
	_gag_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gag_label.custom_minimum_size = Vector2(420, 0)
	box.add_child(_gag_label)
	_value_label = _make_label(30, Color(0.55, 1.0, 0.55))
	box.add_child(_value_label)

	_card.modulate.a = 0.0
	visible = false


func _process(delta: float) -> void:
	if _model_root != null and visible:
		_model_root.rotation.y += delta * 2.0


## Neuen Fund einreihen. `is_new`: zum ersten Mal gefunden.
func show_find(id: String, value: float, is_new: bool) -> void:
	_queue.append({"id": id, "value": value, "new": is_new})
	while _queue.size() > MAX_QUEUE:
		_queue.pop_front()
	if not _busy:
		_show_next()


func is_showing() -> bool:
	return _busy


func _show_next() -> void:
	if _queue.is_empty():
		_busy = false
		visible = false
		return
	_busy = true
	visible = true
	var f: Dictionary = _queue.pop_front()
	var id: String = String(f["id"])
	_new_label.text = tr("FIND_CARD_NEW") if bool(f["new"]) else ""
	_new_label.visible = bool(f["new"])
	_name_label.text = tr("FIND_%s_NAME" % id)
	_gag_label.text = tr("FIND_%s_GAG" % id)
	_value_label.text = tr("FIND_CARD_VALUE") % NumberFormat.format(float(f["value"]))
	_set_model(id)

	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2(0.4, 0.4)
	var t: Tween = create_tween()
	t.tween_property(_card, "modulate:a", 1.0, 0.15)
	t.parallel().tween_property(_card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(SHOW_TIME_NEW if bool(f["new"]) else SHOW_TIME_REPEAT)
	t.tween_property(_card, "modulate:a", 0.0, 0.25)
	t.parallel().tween_property(_card, "scale", Vector2(0.8, 0.8), 0.25)
	t.tween_callback(_show_next)


func _set_model(id: String) -> void:
	for c in _model_root.get_children():
		c.queue_free()
	var path: String = FIND_SCENE_PATH % id
	if not ResourceLoader.exists(path):
		return
	var scene: PackedScene = load(path)
	var item: Node3D = scene.instantiate()
	_model_root.add_child(item)
	# Auf einheitliche Größe bringen und mittig ausrichten
	var box: AABB = _bounds(item)
	var biggest: float = maxf(box.size.x, maxf(box.size.y, box.size.z))
	var s: float = 1.0 / maxf(biggest, 0.001)
	item.scale = Vector3.ONE * s
	item.position = -box.get_center() * s
	_model_root.rotation = Vector3(deg_to_rad(18), 0, 0)


func _bounds(root: Node3D) -> AABB:
	var total: AABB = AABB()
	var first: bool = true
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh == null:
			continue
		var local: Transform3D = Transform3D.IDENTITY
		var n: Node = mi
		while n != root and n is Node3D:
			local = (n as Node3D).transform * local
			n = n.get_parent()
		var box: AABB = local * mi.mesh.get_aabb()
		total = box if first else total.merge(box)
		first = false
	return total


func _build_stage() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0.95, 0.9)
	env.ambient_light_energy = 1.3
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	_viewport.add_child(we)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation = Vector3(deg_to_rad(-45), deg_to_rad(35), 0)
	light.light_energy = 1.6
	_viewport.add_child(light)
	var cam: Camera3D = Camera3D.new()
	cam.position = Vector3(0, 0, 1.9)
	cam.fov = 40.0
	cam.current = true
	_viewport.add_child(cam)
	_model_root = Node3D.new()
	_viewport.add_child(_model_root)


func _make_label(size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
