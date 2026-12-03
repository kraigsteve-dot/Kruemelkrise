class_name Partner
extends Node3D
## Low-Poly-Figur, die den Antrag bekommt. Jedes Mal zufällig anders:
## Mann oder Frau, sechs Hauttöne, sechs Haarfarben, verschiedene Frisuren
## und Outfits. Nur Grundformen, passend zum Stil der Fundsachen.
## Kann laufen (walk), sich umsehen (look_side) und jubeln (cheer).

const SKIN_TONES: Array[Color] = [
	Color(1.0, 0.87, 0.77), Color(0.96, 0.78, 0.64), Color(0.86, 0.64, 0.47),
	Color(0.71, 0.49, 0.33), Color(0.53, 0.35, 0.23), Color(0.36, 0.24, 0.16),
]
const HAIR_COLORS: Array[Color] = [
	Color(0.08, 0.07, 0.07), Color(0.24, 0.14, 0.08), Color(0.45, 0.29, 0.15),
	Color(0.93, 0.79, 0.46), Color(0.68, 0.27, 0.12), Color(0.72, 0.72, 0.74),
]
const OUTFIT_COLORS: Array[Color] = [
	Color(0.2, 0.45, 0.75), Color(0.85, 0.3, 0.35), Color(0.3, 0.65, 0.45),
	Color(0.95, 0.75, 0.25), Color(0.55, 0.35, 0.7), Color(0.95, 0.95, 0.92),
	Color(0.15, 0.15, 0.18), Color(0.95, 0.55, 0.25),
]
const PANTS_COLORS: Array[Color] = [
	Color(0.18, 0.22, 0.35), Color(0.12, 0.12, 0.14), Color(0.45, 0.38, 0.3), Color(0.3, 0.32, 0.3),
]
const HAIR_STYLES_M: Array[String] = ["short", "short", "buzz", "curly", "bald", "long", "bun"]
const HAIR_STYLES_F: Array[String] = ["long", "long", "bun", "ponytail", "curly", "short"]

## Alle Merkmale, die gewürfelt wurden (für Tests und gegen Wiederholung).
var traits: Dictionary = {}

var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _head: Node3D
var _body: Node3D
var _walk_phase: float = 0.0


static func random_traits(rng: RandomNumberGenerator) -> Dictionary:
	var female: bool = rng.randf() < 0.5
	var styles: Array[String] = HAIR_STYLES_F if female else HAIR_STYLES_M
	var t: Dictionary = {
		"female": female,
		"skin": rng.randi() % SKIN_TONES.size(),
		"hair": rng.randi() % HAIR_COLORS.size(),
		"style": styles[rng.randi() % styles.size()],
		"top": rng.randi() % OUTFIT_COLORS.size(),
		"pants": rng.randi() % PANTS_COLORS.size(),
		"dress": female and rng.randf() < 0.5,
		"beard": (not female) and rng.randf() < 0.35,
		"glasses": rng.randf() < 0.25,
	}
	# Graue Haare seltener
	if t["hair"] == HAIR_COLORS.size() - 1 and rng.randf() < 0.5:
		t["hair"] = rng.randi() % (HAIR_COLORS.size() - 1)
	return t


static func signature(t: Dictionary) -> String:
	return "%s-%d-%d-%s" % ["f" if t["female"] else "m", t["skin"], t["hair"], t["style"]]


func _init(t: Dictionary = {}) -> void:
	if t.is_empty():
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.randomize()
		t = random_traits(rng)
	traits = t
	_build()


# ---------------------------------------------------------------------------
# Bewegung
# ---------------------------------------------------------------------------

## Ein Schritt Laufanimation (Beine und Arme schwingen, Körper wippt).
func walk(delta: float, speed: float = 1.0) -> void:
	_walk_phase += delta * 7.0 * speed
	var swing: float = sin(_walk_phase) * 0.5 * speed
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	_arm_l.rotation.x = -swing * 0.7
	_arm_r.rotation.x = swing * 0.7
	_body.position.y = absf(sin(_walk_phase)) * 0.03 * speed


func stand() -> void:
	for n in [_leg_l, _leg_r, _arm_l, _arm_r]:
		var node: Node3D = n
		node.create_tween().tween_property(node, "rotation:x", 0.0, 0.25)
	_body.position.y = 0.0


## Hände vor der Brust gefaltet – Überraschung.
func surprised() -> void:
	var t: Tween = create_tween().set_parallel(true)
	t.tween_property(_arm_l, "rotation", Vector3(deg_to_rad(-75), 0, deg_to_rad(28)), 0.4)
	t.tween_property(_arm_r, "rotation", Vector3(deg_to_rad(-75), 0, deg_to_rad(-28)), 0.4)


## Arme in die Hüften – strenger Blick (Schwiegermutter).
func hands_on_hips() -> void:
	var t: Tween = create_tween().set_parallel(true)
	t.tween_property(_arm_l, "rotation", Vector3(deg_to_rad(10), 0, deg_to_rad(-35)), 0.3)
	t.tween_property(_arm_r, "rotation", Vector3(deg_to_rad(10), 0, deg_to_rad(35)), 0.3)


func look_side() -> void:
	var t: Tween = create_tween()
	t.tween_property(_head, "rotation:y", deg_to_rad(40), 0.4)
	t.tween_interval(0.8)
	t.tween_property(_head, "rotation:y", 0.0, 0.4)


## Arme hoch und Freudensprünge.
func cheer() -> void:
	var t: Tween = create_tween().set_parallel(true)
	t.tween_property(_arm_l, "rotation", Vector3(0, 0, deg_to_rad(-160)), 0.3)
	t.tween_property(_arm_r, "rotation", Vector3(0, 0, deg_to_rad(160)), 0.3)
	var jump: Tween = create_tween().set_loops(3)
	jump.tween_property(_body, "position:y", 0.25, 0.22).set_ease(Tween.EASE_OUT)
	jump.tween_property(_body, "position:y", 0.0, 0.22).set_ease(Tween.EASE_IN)


## Augenhöhe der Figur (für die Kamera).
func eye_height() -> float:
	return 1.56 if traits["female"] else 1.62


# ---------------------------------------------------------------------------
# Aufbau
# ---------------------------------------------------------------------------

static func _mat(c: Color, rough: float = 0.75) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scale_v
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _box(size: Vector3) -> BoxMesh:
	var m: BoxMesh = BoxMesh.new()
	m.size = size
	return m


static func _sphere(r: float, seg: int = 8, rings: int = 5) -> SphereMesh:
	var m: SphereMesh = SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = rings
	return m


static func _cyl(top: float, bottom: float, h: float, seg: int = 7) -> CylinderMesh:
	var m: CylinderMesh = CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return m


func _build() -> void:
	var female: bool = traits["female"]
	var s: float = 0.96 if female else 1.0   # etwas kleiner
	var skin: StandardMaterial3D = _mat(SKIN_TONES[traits["skin"]])
	var hair: StandardMaterial3D = _mat(HAIR_COLORS[traits["hair"]], 0.9)
	var top: StandardMaterial3D = _mat(OUTFIT_COLORS[traits["top"]])
	var pants: StandardMaterial3D = _mat(PANTS_COLORS[traits["pants"]])
	var shoes: StandardMaterial3D = _mat(Color(0.12, 0.1, 0.09))
	var dark: StandardMaterial3D = _mat(Color(0.08, 0.06, 0.06), 0.4)
	var dress: bool = traits["dress"]

	_body = Node3D.new()
	_body.name = "Body"
	_body.scale = Vector3(s, s, s)
	add_child(_body)

	# Beine (Drehpunkt an der Hüfte)
	var hip_y: float = 0.86
	var leg_x: float = 0.09
	for side in [-1, 1]:
		var leg: Node3D = Node3D.new()
		leg.position = Vector3(side * leg_x, hip_y, 0)
		_body.add_child(leg)
		var leg_mat: Material = skin if dress else pants
		_mesh(leg, _cyl(0.065 if dress else 0.075, 0.055, 0.8), Vector3(0, -0.42, 0), leg_mat)
		_mesh(leg, _box(Vector3(0.11, 0.07, 0.22)), Vector3(0, -0.83, 0.04), shoes)
		if side < 0:
			_leg_l = leg
		else:
			_leg_r = leg

	# Rumpf
	var shoulder_w: float = 0.2 if female else 0.24
	if dress:
		_mesh(_body, _cyl(0.17, 0.3, 0.62), Vector3(0, 0.82, 0), top)   # Rock
		_mesh(_body, _cyl(shoulder_w * 0.85, 0.16, 0.5), Vector3(0, 1.26, 0), top)
	else:
		_mesh(_body, _box(Vector3(0.36, 0.16, 0.22)), Vector3(0, 0.9, 0), pants)   # Hüfte
		if female:
			_mesh(_body, _cyl(shoulder_w * 0.85, 0.16, 0.5), Vector3(0, 1.22, 0), top)
		else:
			_mesh(_body, _box(Vector3(shoulder_w * 2.0, 0.52, 0.26)), Vector3(0, 1.22, 0), top)

	# Arme (Drehpunkt an der Schulter)
	var shoulder_y: float = 1.44
	for side in [-1, 1]:
		var arm: Node3D = Node3D.new()
		arm.position = Vector3(side * (shoulder_w + 0.05), shoulder_y, 0)
		arm.rotation.z = side * deg_to_rad(6)
		_body.add_child(arm)
		_mesh(arm, _cyl(0.055, 0.05, 0.3), Vector3(0, -0.15, 0), top)
		_mesh(arm, _cyl(0.045, 0.04, 0.28), Vector3(0, -0.43, 0), skin)
		_mesh(arm, _sphere(0.05, 6, 4), Vector3(0, -0.6, 0), skin)
		if side < 0:
			_arm_l = arm
		else:
			_arm_r = arm

	# Hals und Kopf
	_mesh(_body, _cyl(0.05, 0.055, 0.1), Vector3(0, 1.5, 0), skin)
	_head = Node3D.new()
	_head.position = Vector3(0, 1.64, 0)
	_body.add_child(_head)
	var hr: float = 0.12
	_mesh(_head, _sphere(hr, 9, 6), Vector3.ZERO, skin, Vector3(0.95, 1.08, 1.0))
	for side in [-1, 1]:
		_mesh(_head, _sphere(0.016, 6, 3), Vector3(side * 0.042, 0.02, hr - 0.01), dark)
	_mesh(_head, _box(Vector3(0.05, 0.012, 0.01)), Vector3(0, -0.045, hr - 0.005), _mat(Color(0.55, 0.2, 0.2)))
	_mesh(_head, _sphere(0.018, 5, 3), Vector3(0, -0.005, hr + 0.005), skin)   # Nase

	if traits["glasses"]:
		var frame: StandardMaterial3D = _mat(Color(0.1, 0.1, 0.12), 0.3)
		for side in [-1, 1]:
			_mesh(_head, _box(Vector3(0.06, 0.04, 0.01)), Vector3(side * 0.045, 0.02, hr + 0.012), frame)
		_mesh(_head, _box(Vector3(0.03, 0.008, 0.01)), Vector3(0, 0.03, hr + 0.012), frame)

	if traits["beard"]:
		_mesh(_head, _box(Vector3(0.17, 0.08, 0.08)), Vector3(0, -0.075, 0.075), hair)

	_build_hair(String(traits["style"]), hair, hr)


func _build_hair(style: String, hair: Material, hr: float) -> void:
	var cap_scale: Vector3 = Vector3(1.03, 0.9, 1.04)
	match style:
		"bald":
			return
		"buzz":
			_mesh(_head, _sphere(hr * 1.02, 9, 6), Vector3(0, 0.025, -0.01), hair, Vector3(1.0, 0.85, 1.0))
		"short":
			_mesh(_head, _sphere(hr * 1.06, 9, 6), Vector3(0, 0.035, -0.02), hair, cap_scale)
		"curly":
			_mesh(_head, _sphere(hr * 1.08, 9, 6), Vector3(0, 0.035, -0.02), hair, cap_scale)
			for i in 9:
				var a: float = TAU * float(i) / 9.0
				var p: Vector3 = Vector3(cos(a) * 0.11, 0.07 + 0.04 * sin(a * 2.0), sin(a) * 0.1 - 0.03)
				if p.z > 0.06 and absf(p.x) < 0.06:
					p.y += 0.05   # Stirn frei lassen
				_mesh(_head, _sphere(0.06, 7, 4), p, hair)
			_mesh(_head, _sphere(0.08, 7, 4), Vector3(0, 0.13, -0.03), hair)
		"long":
			_mesh(_head, _sphere(hr * 1.07, 9, 6), Vector3(0, 0.03, -0.02), hair, cap_scale)
			_mesh(_head, _box(Vector3(0.27, 0.36, 0.1)), Vector3(0, -0.12, -0.07), hair)
			for side in [-1, 1]:
				_mesh(_head, _box(Vector3(0.05, 0.26, 0.12)), Vector3(side * 0.115, -0.07, 0.0), hair)
		"bun":
			_mesh(_head, _sphere(hr * 1.05, 9, 6), Vector3(0, 0.03, -0.02), hair, cap_scale)
			_mesh(_head, _sphere(0.065, 7, 4), Vector3(0, 0.1, -0.11), hair)
		"ponytail":
			_mesh(_head, _sphere(hr * 1.05, 9, 6), Vector3(0, 0.03, -0.02), hair, cap_scale)
			var tail: MeshInstance3D = _mesh(_head, _cyl(0.035, 0.05, 0.3), Vector3(0, -0.06, -0.15), hair)
			tail.rotation.x = deg_to_rad(-15)
