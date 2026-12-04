class_name CollectionPanel
extends PanelContainer
## "Erfolge & Funde" im Hauptmenü: zwei Reiter.
## - Fundvitrine: 20 Fächer, gefundene zeigen Namen und Anzahl; Klick zeigt das Modell
##   drehend mit Spruch. Nicht gefundene bleiben "???".
## - Erfolge: Liste aller Erfolge, gesperrte mit "???" (Beschreibung bleibt sichtbar als Ziel).

signal closed

const FIND_SCENE_PATH: String = "res://scenes/items/finds/%s.tscn"

var _tabs: TabContainer
var _grid: GridContainer
var _preview_root: Node3D
var _preview_name: Label
var _preview_text: Label
var _ach_list: VBoxContainer
var _title_finds: Label
var _title_ach: Label


func _init() -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = UiStyle.PANEL_BG
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(22)
	sb.border_color = UiStyle.ACCENT
	sb.set_border_width_all(3)
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(900, 560)


func _ready() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_font_size_override("font_size", 20)
	box.add_child(_tabs)
	_build_finds_tab()
	_build_achievements_tab()
	box.add_child(UiStyle.button("MENU_BACK", func() -> void:
		hide()
		closed.emit()))
	Game.locale_changed.connect(refresh)
	visibility_changed.connect(func() -> void:
		if visible:
			refresh())
	refresh()


func _process(delta: float) -> void:
	if visible and _preview_root != null:
		_preview_root.rotation.y += delta * 1.5


func show_tab(index: int) -> void:
	if _tabs != null:
		_tabs.current_tab = clampi(index, 0, _tabs.get_tab_count() - 1)


func refresh() -> void:
	_tabs.set_tab_title(0, tr("COLL_FINDS") % [_found_kinds(), Game.finds.size()])
	_tabs.set_tab_title(1, tr("COLL_ACHIEVEMENTS") % [Achievements.unlocked_count(), Achievements.total_count()])
	_fill_grid()
	_fill_achievements()


func _found_kinds() -> int:
	var n: int = 0
	for f in Game.finds:
		if int(Game.found_items.get(String(f["id"]), 0)) > 0:
			n += 1
	return n


# ---------------------------------------------------------------------------
# Fundvitrine
# ---------------------------------------------------------------------------

func _build_finds_tab() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Finds"
	row.add_theme_constant_override("separation", 18)
	_tabs.add_child(row)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)

	var side: VBoxContainer = VBoxContainer.new()
	side.custom_minimum_size = Vector2(300, 0)
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	var vpc: SubViewportContainer = SubViewportContainer.new()
	vpc.custom_minimum_size = Vector2(260, 260)
	vpc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vpc.stretch = true
	side.add_child(vpc)
	var vp: SubViewport = SubViewport.new()
	vp.own_world_3d = true
	vp.world_3d = World3D.new()
	vp.transparent_bg = true
	vp.size = Vector2i(260, 260)
	vpc.add_child(vp)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0.95, 0.9)
	env.ambient_light_energy = 1.3
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation = Vector3(deg_to_rad(-45), deg_to_rad(35), 0)
	light.light_energy = 1.5
	vp.add_child(light)
	var cam: Camera3D = Camera3D.new()
	cam.position = Vector3(0, 0, 1.9)
	cam.fov = 40.0
	cam.current = true
	vp.add_child(cam)
	_preview_root = Node3D.new()
	_preview_root.rotation.x = deg_to_rad(18)
	vp.add_child(_preview_root)

	_preview_name = UiStyle.label("COLL_PICK", 26, Color(1.0, 0.85, 0.4))
	_preview_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_preview_name)
	_preview_text = UiStyle.label("", 18)
	_preview_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_preview_text)


func _fill_grid() -> void:
	for c in _grid.get_children():
		c.queue_free()
	for f in Game.finds:
		var id: String = String(f["id"])
		var count: int = int(Game.found_items.get(id, 0))
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(134, 64)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 14)
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.set_corner_radius_all(10)
		sb.bg_color = Color(0.45, 0.32, 0.2) if count > 0 else Color(0.22, 0.18, 0.15)
		b.add_theme_stylebox_override("normal", sb)
		var hover: StyleBoxFlat = sb.duplicate()
		hover.bg_color = UiStyle.ACCENT if count > 0 else sb.bg_color
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("focus", hover)
		if count > 0:
			b.text = "%s\n×%d" % [tr("FIND_%s_NAME" % id), count]
			b.pressed.connect(_show_find.bind(id, count))
		else:
			b.text = "???"
			b.disabled = true
			b.add_theme_color_override("font_disabled_color", Color(0.55, 0.5, 0.45))
		_grid.add_child(b)


func _show_find(id: String, count: int) -> void:
	Sfx.click()
	_preview_name.text = tr("FIND_%s_NAME" % id)
	_preview_text.text = tr("FIND_%s_GAG" % id) + "\n\n" + tr("COLL_COUNT") % count
	for c in _preview_root.get_children():
		c.queue_free()
	var path: String = FIND_SCENE_PATH % id
	if not ResourceLoader.exists(path):
		return
	var item: Node3D = (load(path) as PackedScene).instantiate()
	_preview_root.add_child(item)
	var box: AABB = _bounds(item)
	var s: float = 1.0 / maxf(maxf(box.size.x, maxf(box.size.y, box.size.z)), 0.001)
	item.scale = Vector3.ONE * s
	item.position = -box.get_center() * s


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


# ---------------------------------------------------------------------------
# Erfolge
# ---------------------------------------------------------------------------

func _build_achievements_tab() -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "Achievements"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(scroll)
	_ach_list = VBoxContainer.new()
	_ach_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ach_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_ach_list)


func _fill_achievements() -> void:
	for c in _ach_list.get_children():
		c.queue_free()
	for a in Achievements.achievements:
		var id: String = String(a["id"])
		var done: bool = Achievements.is_unlocked(id)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var mark: Label = UiStyle.label("★" if done else "☆", 26, Color(1.0, 0.8, 0.3) if done else Color(0.5, 0.45, 0.4))
		mark.custom_minimum_size = Vector2(36, 0)
		row.add_child(mark)
		var texts: VBoxContainer = VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(texts)
		var name_label: Label = UiStyle.label(Achievements.display_name(id) if done else "???", 20,
			UiStyle.CREAM if done else Color(0.6, 0.55, 0.5))
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		texts.add_child(name_label)
		var desc: Label = UiStyle.label(Achievements.description(id), 15, Color(0.8, 0.74, 0.65))
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texts.add_child(desc)
		_ach_list.add_child(row)
