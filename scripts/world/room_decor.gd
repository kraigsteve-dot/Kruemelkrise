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


func _ready() -> void:
	_build_ceiling()
	_build_window()
	_build_tv()
	_build_side_table()
	_build_plant(Vector3(13.2, 0, -10.3))
	_build_plant(Vector3(-13.2, 0, 10.3))
	_build_plant(Vector3(13.2, 0, 8.4))
	_build_plant(Vector3(-13.2, 0, -10.3))
	for lamp_pos in [Vector3(-8, 0, -5), Vector3(8, 0, -5), Vector3(-8, 0, 5), Vector3(8, 0, 5)]:
		_build_ceiling_lamp(lamp_pos)
	_build_pictures()
	_build_clock()
	_build_lounge()
	_build_corner_office()
	_build_misc()
	_dress_room_furniture()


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
	var seat: Node3D = room.get_node_or_null("SofaSeat")
	if seat != null:
		# Sitz-Mitte liegt bei y 0,225 und z -10,4; die Sofa-Fläche reicht bis zur Lehne (z -11,0).
		_kenney("loungeDesignSofa", Vector3(0, -0.225, -0.06), K_SCALE * 1.02, 0.0, seat)
	var shelf: Node3D = room.get_node_or_null("Bookshelf")
	if shelf != null:
		# Regal steht an der Westwand und zeigt ins Zimmer (+x); Mitte liegt bei y 1,05.
		_kenney("bookcaseOpen", Vector3(0, -1.05, 0), 2.39, PI * 0.5, shelf)


func _process(delta: float) -> void:
	if _clock_hand != null:
		_clock_hand.rotation.z -= delta * 0.1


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
	# Hängelampe über dem Teppich (das Licht selbst ist CeilingLight in main.tscn)
	_kenney("lampSquareCeiling", Vector3(0, 3.0 - 0.23 * K_SCALE, 0), K_SCALE)


## Weitere Hängelampen, damit der große Raum überall Licht hat.
func _build_ceiling_lamp(pos: Vector3) -> void:
	_kenney("lampSquareCeiling", Vector3(pos.x, 3.0 - 0.23 * K_SCALE, pos.z), K_SCALE)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(1.0, 0.9, 0.75)
	light.light_energy = 0.45
	light.omni_range = 9.0
	light.position = Vector3(pos.x, 2.3, pos.z)
	add_child(light)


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
		_box(self, Vector3(0.05, 1.7, 0.35), Vector3(x - 0.08, 1.75, z), curtain)


func _build_tv() -> void:
	# Fernsehschrank an der Südwand, Fernseher darauf, Lautsprecher daneben (schauen zum Sofa)
	var cab: Node3D = _kenney("cabinetTelevision", Vector3(0, 0, 10.62), K_SCALE, PI)
	_kenney("televisionModern", Vector3(0, 0.31 * K_SCALE, 10.68), K_SCALE, PI)
	for x in [-2.3, 2.3]:
		_kenney("speaker", Vector3(x, 0, 10.65), K_SCALE, PI)
	_solid(Vector3(1.9, 1.8, 0.6), Vector3(0, 0.9, 10.62))
	for x in [-2.3, 2.3]:
		_solid(Vector3(0.4, 1.5, 0.4), Vector3(x, 0.75, 10.65))
	cab.name = "TvCabinet"


func _build_side_table() -> void:
	# Beistelltisch rechts vom Sofa mit Tischlampe
	_kenney("sideTable", Vector3(1.95, 0, -10.45), 1.8)
	_kenney("lampRoundTable", Vector3(1.85, 0.38 * 1.8, -10.45), 2.0)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.light_energy = 0.7
	lamp.omni_range = 2.5
	lamp.position = Vector3(1.85, 1.1, -10.45)
	add_child(lamp)
	_solid(Vector3(0.95, 0.7, 0.45), Vector3(1.95, 0.35, -10.45))
	# Stehlampe links vom Sofa
	_kenney("lampRoundFloor", Vector3(-4.2, 0, -10.6), K_SCALE)
	_solid(Vector3(0.4, 2.0, 0.4), Vector3(-4.2, 1.0, -10.6))


func _build_plant(pos: Vector3, scale_f: float = 1.0) -> void:
	_kenney("pottedPlant", pos, 2.6 * scale_f)
	_solid(Vector3(0.6, 1.4, 0.6) * scale_f, pos + Vector3(0, 0.7, 0))


## Leseecke vor dem Fernseher: zwei Sessel, Couchtisch (zwischen Teppichrand und TV)
func _build_lounge() -> void:
	_kenney("loungeChairRelax", Vector3(-3.4, 0, 8.9), K_SCALE, PI)
	_kenney("loungeChairRelax", Vector3(3.4, 0, 8.9), K_SCALE, PI)
	_kenney("tableCoffee", Vector3(0, 0, 8.9), K_SCALE)
	_kenney("radio", Vector3(0.2, 0.23 * K_SCALE, 8.9), 1.6)
	for x in [-3.4, 3.4]:
		_solid(Vector3(1.15, 1.2, 1.5), Vector3(x, 0.6, 8.9))
	_solid(Vector3(1.5, 0.55, 0.95), Vector3(0, 0.27, 8.9))


## Schreibtischecke im Nordosten
func _build_corner_office() -> void:
	_kenney("desk", Vector3(10.6, 0, -10.35), K_SCALE)
	_kenney("computerScreen", Vector3(10.6, 0.38 * K_SCALE, -10.55), K_SCALE)
	_kenney("chairDesk", Vector3(10.6, 0, -9.4), K_SCALE, PI)
	_kenney("plantSmall2", Vector3(11.3, 0.38 * K_SCALE, -10.5), K_SCALE)
	_solid(Vector3(1.7, 0.9, 1.3), Vector3(10.6, 0.45, -10.35))


## Kleinkram: Garderobe an der Tür, Umzugskartons, Teddy auf dem Sessel
func _build_misc() -> void:
	_kenney("coatRackStanding", Vector3(-9.4, 0, 10.5), K_SCALE)
	_solid(Vector3(0.6, 1.8, 0.6), Vector3(-9.4, 0.9, 10.5))
	_kenney("cardboardBoxClosed", Vector3(-12.6, 0, 8.6), K_SCALE, 0.3)
	_kenney("cardboardBoxClosed", Vector3(-12.2, 0, 9.3), K_SCALE, -0.2)
	_kenney("cardboardBoxOpen", Vector3(-11.6, 0, 8.7), K_SCALE, 0.6)
	_kenney("cardboardBoxClosed", Vector3(-12.4, 0.28 * K_SCALE, 8.95), K_SCALE * 0.9, 0.8)
	_solid(Vector3(1.8, 1.2, 1.5), Vector3(-12.1, 0.6, 8.9))
	_kenney("bear", Vector3(3.4, 0.45, 8.75), 1.4)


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


