extends Node3D
## Dev-Modus: Asset-Galerie. Zeigt alle Modelle nacheinander auf einem Drehteller
## (Werkzeuge, Funde, Kenney-Möbel, Ring, Saugroboter, Antrags-Partner) und spielt
## alle Sounds und Musikstücke ab. ←/→ blättern, Mausrad zoomt, Esc zurück.

const MODEL_DIRS: Array[String] = [
	"res://scenes/items/tools/",
	"res://scenes/items/finds/",
	"res://scenes/items/",
	"res://assets/models/kenney/",
	"res://assets/models/kenney_food/",
	"res://assets/models/kenney_car/",
	"res://assets/models/kenney_brick/",
]
const SOUNDS: Array[String] = [
	"PICKUPS", "SWEEP", "COINS", "BUY", "ACHIEVEMENT", "SHOP_OPEN", "SHOP_CLOSE", "BAG_FULL",
	"TURBO", "ESPRESSO", "DOORBELL", "UI_CLICK", "SPARKLE", "BEEP", "PLOPP", "MEOW", "PHONE",
	"vac_handheld", "vac_upright", "vac_cyclone", "vac_leafblower", "vac_jet", "vac_blackhole",
]
const MUSIC: Array[String] = ["menu", "game", "proposal"]

var _entries: Array[String] = []   # Pfad oder "special:<name>"
var _index: int = 0
var _sound_index: int = 0
var _music_index: int = 0
var _pivot: Node3D
var _current: Node3D
var _camera: Camera3D
var _distance: float = 2.0
var _base_distance: float = 2.0
var _label: Label
var _sound_label: Label
var _dragging: bool = false


func _ready() -> void:
	Game.ui_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_collect_entries()
	_build_stage()
	_build_ui()
	_show(0)


func _collect_entries() -> void:
	for dir_path in MODEL_DIRS:
		var dir: DirAccess = DirAccess.open(dir_path)
		if dir == null:
			continue
		var names: Array[String] = []
		for f in dir.get_files():
			# Im Export heißen Dateien z. B. "bear.glb.import" oder "w1.tscn.remap".
			var n: String = f.trim_suffix(".remap").trim_suffix(".import")
			if (n.ends_with(".tscn") or n.ends_with(".glb")) and not names.has(n):
				names.append(n)
		names.sort()
		for n in names:
			_entries.append(dir_path + n)
	_entries.append("special:ring")
	for i in 6:
		_entries.append("special:partner")


func _build_stage() -> void:
	var env: WorldEnvironment = WorldEnvironment.new()
	var e: Environment = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.2, 0.22, 0.26)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.8)
	e.ambient_light_energy = 0.6
	env.environment = e
	add_child(env)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.light_energy = 1.1
	add_child(sun)
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 3.0
	cyl.bottom_radius = 3.0
	cyl.height = 0.05
	floor_mesh.mesh = cyl
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.3, 0.27)
	floor_mesh.material_override = mat
	floor_mesh.position.y = -0.025
	add_child(floor_mesh)
	_pivot = Node3D.new()
	add_child(_pivot)
	_camera = Camera3D.new()
	_camera.fov = 50
	add_child(_camera)
	_camera.current = true


func _build_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var box: VBoxContainer = VBoxContainer.new()
	box.position = Vector2(20, 16)
	box.add_theme_constant_override("separation", 8)
	layer.add_child(box)
	box.add_child(UiStyle.label("Asset-Galerie (Dev)", 30))
	_label = UiStyle.label("", 20)
	box.add_child(_label)
	box.add_child(UiStyle.label("←/→ blättern · Maus ziehen dreht · Mausrad zoomt · Esc zurück", 16, Color(0.8, 0.8, 0.8)))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	row.add_child(_small_button("◀ Modell", func() -> void: _show(_index - 1)))
	row.add_child(_small_button("Modell ▶", func() -> void: _show(_index + 1)))
	row.add_child(_small_button("Sound ▶", _next_sound))
	row.add_child(_small_button("Musik ▶", _next_music))
	row.add_child(_small_button("Zurück ins Spiel", _back))
	_sound_label = UiStyle.label("", 18, Color(0.85, 0.95, 0.7))
	box.add_child(_sound_label)


func _small_button(text: String, cb: Callable) -> Button:
	var b: Button = UiStyle.button(text, cb)
	b.add_theme_font_size_override("font_size", 18)
	b.custom_minimum_size = Vector2(0, 36)
	return b


func _show(i: int) -> void:
	if _entries.is_empty():
		return
	_index = wrapi(i, 0, _entries.size())
	if _current != null:
		_current.queue_free()
		_current = null
	var entry: String = _entries[_index]
	var node: Node3D = _make(entry)
	if node == null:
		_label.text = "%d / %d – %s (konnte nicht geladen werden)" % [_index + 1, _entries.size(), entry]
		return
	_pivot.add_child(node)
	_current = node
	_pivot.rotation = Vector3.ZERO
	# Modell auf den Teller stellen und die Kamera passend weit weg setzen.
	var box: AABB = _bounds(node)
	node.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	var radius: float = maxf(box.size.length() * 0.5, 0.05)
	_base_distance = radius / tan(deg_to_rad(_camera.fov * 0.5)) * 1.7
	_distance = _base_distance
	_update_camera(box.size.y * 0.5)
	var shown: String = entry.trim_prefix("special:").get_file() if entry.begins_with("special:") else entry.trim_prefix("res://")
	_label.text = "%d / %d – %s  (%.2f × %.2f × %.2f m)" % [_index + 1, _entries.size(), shown, box.size.x, box.size.y, box.size.z]


func _make(entry: String) -> Node3D:
	if entry == "special:ring":
		var ring: Node3D = load("res://scripts/world/ring_pickup.gd").build_ring_model()
		ring.scale = Vector3.ONE * 4.0
		return ring
	if entry == "special:partner":
		return Partner.new()
	if not ResourceLoader.exists(entry):
		return null
	var res: Resource = load(entry)
	if res is PackedScene:
		var inst: Node = (res as PackedScene).instantiate()
		if inst is Node3D:
			return inst
		inst.free()
	return null


func _bounds(node: Node3D) -> AABB:
	var box: AABB = AABB()
	var first: bool = true
	for m in node.find_children("*", "VisualInstance3D", true, false):
		var vi: VisualInstance3D = m
		if not vi.is_visible_in_tree():
			continue
		var rel: Transform3D = node.global_transform.affine_inverse() * vi.global_transform
		var b: AABB = rel * vi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		box = AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
	return AABB(box.position * node.scale, box.size * node.scale)


func _update_camera(target_y: float = -1.0) -> void:
	if target_y >= 0.0:
		_camera.set_meta("target_y", target_y)
	var ty: float = float(_camera.get_meta("target_y", 0.5))
	_camera.position = Vector3(0, ty + _distance * 0.35, _distance)
	_camera.look_at(Vector3(0, ty, 0))


func _process(delta: float) -> void:
	if not _dragging and _pivot != null:
		_pivot.rotate_y(delta * 0.6)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
		_show(_index + 1)
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		_show(_index - 1)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distance = maxf(_base_distance * 0.3, _distance * 0.9)
			_update_camera()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distance = minf(_base_distance * 3.0, _distance * 1.1)
			_update_camera()
	elif event is InputEventMouseMotion and _dragging:
		_pivot.rotate_y((event as InputEventMouseMotion).relative.x * 0.01)


func _next_sound() -> void:
	var key: String = SOUNDS[_sound_index % SOUNDS.size()]
	_sound_index += 1
	var consts: Dictionary = Sfx.get_script().get_script_constant_map()
	var stream: Variant = consts.get(key)
	if stream == null and ResourceLoader.exists("res://assets/audio/%s.ogg" % key):
		var st: AudioStreamOggVorbis = (load("res://assets/audio/%s.ogg" % key) as AudioStreamOggVorbis).duplicate()
		st.loop = false   # Sauger-Loops in der Galerie nur einmal abspielen
		stream = st
	if stream is Array and not (stream as Array).is_empty():
		stream = (stream as Array)[0]
	if stream is AudioStream:
		Sfx.play(stream)
		_sound_label.text = "Sound %d/%d: %s" % [(_sound_index - 1) % SOUNDS.size() + 1, SOUNDS.size(), key]
	else:
		_sound_label.text = "Sound %s nicht gefunden" % key


func _next_music() -> void:
	var track: String = MUSIC[_music_index % MUSIC.size()]
	_music_index += 1
	Sfx.play_music(track)
	_sound_label.text = "Musik: %s" % track


func _back() -> void:
	Game.ui_open = false
	get_tree().change_scene_to_file(Game.MAIN_SCENE)
