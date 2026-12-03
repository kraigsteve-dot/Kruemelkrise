extends Node3D
## Einrichtung des Wohnzimmers (nur Optik + einfache Kollision):
## Decke mit Lampe, Fenster über der Heizung, Fernseher auf Lowboard, Beistelltisch
## mit Tischlampe, Zimmerpflanze, Bilder und Uhr an der Wand, Bücher im Regal.
## Alles aus Grundformen, steht nie auf dem Teppich (Krümelfeld bleibt frei).

const WOOD_DARK: Color = Color(0.36, 0.24, 0.16)
const WOOD_LIGHT: Color = Color(0.78, 0.6, 0.4)

var _clock_hand: Node3D


func _ready() -> void:
	_build_ceiling()
	_build_window()
	_build_tv()
	_build_side_table()
	_build_plant(Vector3(13.35, 0, -10.35))
	_build_plant(Vector3(-13.35, 0, 10.35), 0.8)
	_build_plant(Vector3(13.35, 0, 8.6), 1.2)
	_build_plant(Vector3(-13.35, 0, -10.35), 1.0)
	for lamp_pos in [Vector3(-8, 0, -5), Vector3(8, 0, -5), Vector3(-8, 0, 5), Vector3(8, 0, 5)]:
		_build_ceiling_lamp(lamp_pos)
	_build_pictures()
	_build_clock()
	_build_books()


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
	_box(self, Vector3(0.02, 0.35, 0.02), Vector3(0, 2.82, 0), Color(0.2, 0.2, 0.2), false)
	var shade: MeshInstance3D = _mesh(self, _cyl(0.12, 0.32, 0.25, 12), Vector3(0, 2.55, 0), _mat(Color(0.95, 0.75, 0.35)), false)
	shade.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bulb: SphereMesh = SphereMesh.new()
	bulb.radius = 0.07
	bulb.height = 0.14
	_mesh(self, bulb, Vector3(0, 2.45, 0), _mat(Color(1.0, 0.95, 0.8), 0.5, 3.0), false)


## Weitere Hängelampen, damit der große Raum überall Licht hat.
func _build_ceiling_lamp(pos: Vector3) -> void:
	_box(self, Vector3(0.02, 0.35, 0.02), Vector3(pos.x, 2.82, pos.z), Color(0.2, 0.2, 0.2), false)
	var shade: MeshInstance3D = _mesh(self, _cyl(0.1, 0.26, 0.22, 12), Vector3(pos.x, 2.56, pos.z), _mat(Color(0.95, 0.75, 0.35)), false)
	shade.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bulb: SphereMesh = SphereMesh.new()
	bulb.radius = 0.06
	bulb.height = 0.12
	_mesh(self, bulb, Vector3(pos.x, 2.47, pos.z), _mat(Color(1.0, 0.95, 0.8), 0.5, 3.0), false)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(1.0, 0.9, 0.75)
	light.light_energy = 0.45
	light.omni_range = 9.0
	light.position = Vector3(pos.x, 2.4, pos.z)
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
	# Lowboard an der Südwand, Fernseher darauf (gegenüber dem Sofa)
	var root: Node3D = Node3D.new()
	root.position = Vector3(0, 0, 10.62)
	add_child(root)
	_box(root, Vector3(2.2, 0.45, 0.5), Vector3(0, 0.225, 0), WOOD_DARK)
	for x in [-0.55, 0.55]:
		_box(root, Vector3(1.0, 0.32, 0.02), Vector3(x, 0.24, -0.255), WOOD_LIGHT)
		_box(root, Vector3(0.12, 0.02, 0.02), Vector3(x, 0.3, -0.27), Color(0.75, 0.75, 0.78))
	_box(root, Vector3(0.3, 0.04, 0.2), Vector3(0, 0.47, 0), Color(0.1, 0.1, 0.1))
	_box(root, Vector3(0.05, 0.15, 0.05), Vector3(0, 0.55, 0), Color(0.1, 0.1, 0.1))
	_box(root, Vector3(1.6, 0.92, 0.06), Vector3(0, 1.1, 0), Color(0.06, 0.06, 0.07))
	var screen: StandardMaterial3D = _mat(Color(0.12, 0.2, 0.3), 0.2, 0.6)
	var sm: BoxMesh = BoxMesh.new()
	sm.size = Vector3(1.5, 0.82, 0.01)
	_mesh(root, sm, Vector3(0, 1.1, -0.035), screen, false)
	_box(root, Vector3(0.2, 0.25, 0.2), Vector3(0.85, 0.575, 0), Color(0.2, 0.55, 0.45))   # Box/Konsole
	_solid(Vector3(2.2, 1.6, 0.5), Vector3(0, 0.8, 10.62))


func _build_side_table() -> void:
	# Beistelltisch rechts vom Sofa mit Tischlampe
	var root: Node3D = Node3D.new()
	root.position = Vector3(1.95, 0, -10.4)
	add_child(root)
	_box(root, Vector3(0.5, 0.04, 0.5), Vector3(0, 0.55, 0), WOOD_LIGHT)
	for x in [-0.21, 0.21]:
		for z in [-0.21, 0.21]:
			_box(root, Vector3(0.04, 0.53, 0.04), Vector3(x, 0.265, z), WOOD_LIGHT)
	_mesh(root, _cyl(0.05, 0.08, 0.06), Vector3(0, 0.6, 0), _mat(Color(0.25, 0.3, 0.35)))
	_box(root, Vector3(0.02, 0.3, 0.02), Vector3(0, 0.78, 0), Color(0.25, 0.3, 0.35))
	var shade: MeshInstance3D = _mesh(root, _cyl(0.1, 0.17, 0.2, 10), Vector3(0, 0.98, 0), _mat(Color(0.98, 0.9, 0.75)))
	shade.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.light_energy = 0.7
	lamp.omni_range = 2.5
	lamp.position = Vector3(0, 0.95, 0)
	root.add_child(lamp)
	_box(root, Vector3(0.15, 0.08, 0.1), Vector3(0.12, 0.61, 0.12), Color(0.85, 0.3, 0.3))   # Buch
	_solid(Vector3(0.5, 0.6, 0.5), Vector3(1.95, 0.3, -10.4))


func _build_plant(pos: Vector3, scale_f: float = 1.0) -> void:
	var root: Node3D = Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_f
	add_child(root)
	_mesh(root, _cyl(0.22, 0.17, 0.4, 10), Vector3(0, 0.2, 0), _mat(Color(0.82, 0.45, 0.3)))
	_mesh(root, _cyl(0.2, 0.2, 0.02, 10), Vector3(0, 0.39, 0), _mat(Color(0.3, 0.2, 0.12)))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(pos.x * 100.0)
	var leaf_mat: StandardMaterial3D = _mat(Color(0.3, 0.6, 0.3))
	var leaf_mat2: StandardMaterial3D = _mat(Color(0.4, 0.72, 0.35))
	for i in 9:
		var leaf: SphereMesh = SphereMesh.new()
		var r: float = rng.randf_range(0.14, 0.24)
		leaf.radius = r
		leaf.height = r * 2.2
		leaf.radial_segments = 6
		leaf.rings = 3
		var a: float = TAU * float(i) / 9.0
		var p: Vector3 = Vector3(cos(a) * 0.16, 0.6 + rng.randf_range(0.0, 0.7), sin(a) * 0.16)
		var mi: MeshInstance3D = _mesh(root, leaf, p, leaf_mat if i % 2 == 0 else leaf_mat2)
		mi.rotation = Vector3(rng.randf_range(-0.5, 0.5), a, rng.randf_range(-0.5, 0.5))
	_solid(Vector3(0.45 * scale_f, 1.2, 0.45 * scale_f), pos + Vector3(0, 0.6, 0))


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


func _build_books() -> void:
	# Bücher an der breiten Seite des Regals (zeigt zum Teppich, +z)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 33
	var colors: Array[Color] = [Color(0.8, 0.25, 0.25), Color(0.25, 0.45, 0.75), Color(0.95, 0.8, 0.3),
		Color(0.3, 0.6, 0.4), Color(0.6, 0.35, 0.65), Color(0.9, 0.55, 0.25), Color(0.85, 0.85, 0.8)]
	for row in 4:
		var y: float = 0.25 + row * 0.48
		_box(self, Vector3(0.84, 0.03, 0.03), Vector3(-13.58, y - 0.02, -2.285), WOOD_DARK)
		var x: float = -13.98
		while x < -13.25:
			var w: float = rng.randf_range(0.04, 0.08)
			var h: float = rng.randf_range(0.26, 0.38)
			if x + w > -13.2:
				break
			_box(self, Vector3(w, h, 0.03), Vector3(x + w * 0.5, y + h * 0.5, -2.29), colors[rng.randi() % colors.size()])
			x += w + 0.005
