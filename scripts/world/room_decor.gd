extends Node3D
## Einrichtung des Wohnzimmers (nur Optik + einfache Kollision):
## Decke mit Lampe, Fenster über der Heizung, Fernseher auf Lowboard, Beistelltisch
## mit Tischlampe, Zimmerpflanze, Bilder und Uhr an der Wand, Bücher im Regal.
## Möbel aus dem Kenney Furniture Kit (CC0, assets/models/kenney), Rest aus Grundformen.
## Nichts steht auf dem Teppich (Krümelfeld bleibt frei).

const KENNEY: String = "res://assets/models/kenney/%s.glb"
## Kenney-Modelle sind klein (ein Sessel ca. 0,5 Einheiten) – auf Wohnzimmergröße bringen.
const K_SCALE: float = 2.3
const WOOD_DARK: Color = Color(0.36, 0.24, 0.16)
const WOOD_LIGHT: Color = Color(0.78, 0.6, 0.4)

var _clock_hand: Node3D
var _flutter: Array[Node3D] = []   # Pflanzen und Vorhänge, die beim Triebwerk flattern
var _flutter_time: float = 0.0


## Datei mit den Möbeln dieses Ortes (V2: andere Orte = andere Datei).
@export_file("*.json") var location_file: String = "res://data/locations/wohnzimmer.json"

var _location: Dictionary = {}


func _ready() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(location_file))
	_location = parsed if parsed is Dictionary else {}
	_build_ceiling()
	_build_window()
	_build_props()
	_build_pictures()
	_build_clock()
	_dress_room_furniture()


## Stellt alle Möbel aus der Ortsdatei auf.
func _build_props() -> void:
	for item in _location.get("props", []):
		var d: Dictionary = item
		var pos: Vector3 = _vec3(d.get("pos", [0, 0, 0]))
		var node: Node3D = _kenney(String(d["model"]), pos, float(d.get("scale", K_SCALE)), deg_to_rad(float(d.get("rot_deg", 0.0))))
		if d.has("solid"):
			_solid(_vec3(d["solid"]), _vec3(d.get("solid_center", [pos.x, 0, pos.z])))
		if bool(d.get("flutter", false)):
			_flutter.append(node)
		if d.has("light"):
			var l: Dictionary = d["light"]
			var light: OmniLight3D = OmniLight3D.new()
			var c: Array = l.get("color", [1, 1, 1])
			light.light_color = Color(float(c[0]), float(c[1]), float(c[2]))
			light.light_energy = float(l.get("energy", 0.5))
			light.omni_range = float(l.get("range", 5.0))
			light.position = pos + _vec3(l.get("offset", [0, 0, 0]))
			add_child(light)


static func _vec3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


## Sofa und Regal aus main.tscn bekommen Kenney-Modelle; die Kollision (und damit Zonen,
## Wagenheber-Anheben usw.) bleibt wie sie ist.
func _dress_room_furniture() -> void:
	var room: Node = get_node_or_null("../Room")
	if room == null:
		return
	for part in ["SofaSeat", "SofaBack", "SofaArmLeft", "SofaArmRight", "Bookshelf"]:
		var mesh: Node3D = room.get_node_or_null(part + "/Mesh")
		if mesh != null:
			mesh.visible = false
	var dress: Dictionary = _location.get("furniture_dress", {})
	for key in [["sofa", "SofaSeat"], ["shelf", "Bookshelf"]]:
		var target: Node3D = room.get_node_or_null(key[1])
		if target == null or not dress.has(key[0]):
			continue
		var d: Dictionary = dress[key[0]]
		_kenney(String(d["model"]), _vec3(d.get("offset", [0, 0, 0])), float(d.get("scale", K_SCALE)), deg_to_rad(float(d.get("rot_deg", 0.0))), target)


func _process(delta: float) -> void:
	if _clock_hand != null:
		_clock_hand.rotation.z -= delta * 0.1
	# Ab dem Flugzeugtriebwerk flattern Pflanzen und Vorhänge
	var strength: float = 0.0
	if Game.player_sucking and Game.tool_mode == "vacuum" and Game.tool_tier >= 10:
		strength = 0.18 if Game.tool_tier >= 11 else 0.1
	_flutter_time += delta
	for n in _flutter:
		var target: float = sin(_flutter_time * 9.0 + n.position.x) * strength
		n.rotation.z = lerpf(n.rotation.z, target, clampf(delta * 6.0, 0.0, 1.0))


# ---------------------------------------------------------------------------
# Hilfen
# ---------------------------------------------------------------------------

static func _mat(c: Color, rough: float = 0.8, emission: float = 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission
	return m


func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, shadow: bool = true) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, shadow: bool = true) -> MeshInstance3D:
	var m: BoxMesh = BoxMesh.new()
	m.size = size
	return _mesh(parent, m, pos, _mat(color), shadow)


func _cyl(top: float, bottom: float, h: float, seg: int = 10) -> CylinderMesh:
	var m: CylinderMesh = CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return m


## Kenney-Modell laden: unten auf y = 0, in x/z mittig, gleichmäßig skaliert, um y gedreht.
func _kenney(model: String, pos: Vector3, scale_f: float, rot_y: float = 0.0, parent: Node3D = null) -> Node3D:
	var path: String = KENNEY % model
	var holder: Node3D = Node3D.new()
	holder.name = model.capitalize().replace(" ", "")
	holder.position = pos
	holder.rotation.y = rot_y
	holder.scale = Vector3.ONE * scale_f
	(parent if parent != null else self).add_child(holder)
	if not ResourceLoader.exists(path):
		push_warning("Modell fehlt: " + path)
		return holder
	var inner: Node3D = (load(path) as PackedScene).instantiate()
	holder.add_child(inner)
	var box: AABB = _local_bounds(inner)
	inner.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	return holder


static func _local_bounds(root: Node3D) -> AABB:
	var total: AABB = AABB()
	var first: bool = true
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh == null:
			continue
		var t: Transform3D = Transform3D.IDENTITY
		var n: Node = mi
		while n != root and n is Node3D:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		var b: AABB = t * mi.mesh.get_aabb()
		total = b if first else total.merge(b)
		first = false
	return total


## Unsichtbarer Klotz, gegen den man läuft.
func _solid(size: Vector3, pos: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


# ---------------------------------------------------------------------------
# Einrichtung
# ---------------------------------------------------------------------------

func _build_ceiling() -> void:
	# Decke wirft keinen Schatten, sonst wäre das Fensterlicht weg.
	_box(self, Vector3(28.4, 0.2, 22.4), Vector3(0, 3.1, 0), Color(0.96, 0.94, 0.9), false)


func _build_window() -> void:
	# Fenster in der Ostwand über der Heizung: helle "Himmel"-Scheibe mit Rahmen und Sprossen.
	var x: float = 13.985
	var sky: StandardMaterial3D = _mat(Color(0.7, 0.86, 1.0), 0.3, 1.2)
	var pane: BoxMesh = BoxMesh.new()
	pane.size = Vector3(0.02, 1.2, 1.6)
	_mesh(self, pane, Vector3(x, 1.65, 1.5), sky, false)
	var frame: Color = Color(0.97, 0.97, 0.95)
	for y in [1.03, 2.27]:
		_box(self, Vector3(0.06, 0.06, 1.72), Vector3(x - 0.02, y, 1.5), frame, false)
	for z in [0.67, 1.5, 2.33]:
		_box(self, Vector3(0.06, 1.3, 0.06), Vector3(x - 0.02, 1.65, z), frame, false)
	_box(self, Vector3(0.06, 0.04, 1.6), Vector3(x - 0.02, 1.65, 1.5), frame, false)
	_box(self, Vector3(0.22, 0.04, 1.8), Vector3(x - 0.1, 1.0, 1.5), frame)   # Fensterbank
	# Vorhänge links und rechts
	var curtain: Color = Color(0.85, 0.45, 0.35)
	for z in [0.45, 2.55]:
		var pivot: Node3D = Node3D.new()
		pivot.position = Vector3(x - 0.08, 2.6, z)   # oben aufgehängt
		add_child(pivot)
		_box(pivot, Vector3(0.05, 1.7, 0.35), Vector3(0, -0.85, 0), curtain)
		_flutter.append(pivot)


func _build_pictures() -> void:
	# Drei abstrakte Bilder über dem Sofa (Nordwand)
	var z: float = -10.985
	var specs: Array = [
		[Vector3(-0.9, 1.75, z), Vector2(0.6, 0.8), [Color(0.95, 0.75, 0.3), Color(0.9, 0.35, 0.3)]],
		[Vector3(0.0, 1.85, z), Vector2(0.8, 0.6), [Color(0.3, 0.55, 0.8), Color(0.95, 0.9, 0.8)]],
		[Vector3(0.9, 1.75, z), Vector2(0.6, 0.8), [Color(0.4, 0.7, 0.45), Color(0.95, 0.6, 0.7)]],
	]
	for spec in specs:
		var pos: Vector3 = spec[0]
		var size: Vector2 = spec[1]
		var colors: Array = spec[2]
		_box(self, Vector3(size.x + 0.08, size.y + 0.08, 0.03), pos, Color(0.15, 0.12, 0.1))
		_box(self, Vector3(size.x, size.y, 0.035), pos + Vector3(0, 0, 0.003), colors[1])
		var shape: SphereMesh = SphereMesh.new()
		shape.radius = minf(size.x, size.y) * 0.3
		shape.height = shape.radius * 2.0
		shape.radial_segments = 12
		var mi: MeshInstance3D = _mesh(self, shape, pos + Vector3(0, 0, 0.02), _mat(colors[0]), false)
		mi.scale = Vector3(1, 1, 0.05)
	# Familienfoto an der Westwand
	_box(self, Vector3(0.03, 0.4, 0.5), Vector3(-13.985, 1.5, 1.0), Color(0.15, 0.12, 0.1))
	_box(self, Vector3(0.035, 0.32, 0.42), Vector3(-13.98, 1.5, 1.0), Color(0.6, 0.75, 0.85))


func _build_clock() -> void:
	var root: Node3D = Node3D.new()
	root.position = Vector3(3.2, 2.0, -10.98)
	add_child(root)
	var face: MeshInstance3D = _mesh(root, _cyl(0.22, 0.22, 0.04, 20), Vector3.ZERO, _mat(Color(0.98, 0.97, 0.94)))
	face.rotation.x = deg_to_rad(90)
	var rim: MeshInstance3D = _mesh(root, _cyl(0.24, 0.24, 0.03, 20), Vector3(0, 0, -0.01), _mat(Color(0.2, 0.2, 0.22)))
	rim.rotation.x = deg_to_rad(90)
	_box(root, Vector3(0.02, 0.12, 0.01), Vector3(0, 0.06, 0.025), Color(0.1, 0.1, 0.1))
	_clock_hand = Node3D.new()
	_clock_hand.position = Vector3(0, 0, 0.03)
	root.add_child(_clock_hand)
	_box(_clock_hand, Vector3(0.012, 0.18, 0.01), Vector3(0, 0.09, 0), Color(0.85, 0.2, 0.2))


