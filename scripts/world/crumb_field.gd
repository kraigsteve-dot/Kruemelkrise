class_name CrumbField
extends Node3D
## Krümel-Felder-System.
## Der Teppich ist in quadratische Felder aufgeteilt. Jedes Feld speichert nur
## seine Krümelanzahl als Zahl. Sichtbar ist eine repräsentative Menge
## (MultiMesh): Je leerer ein Feld, desto weniger Krümel werden gezeichnet.

signal field_changed(remaining: int)

@export var size: Vector2 = Vector2(10.0, 8.0)
@export var cell_size: float = 0.5
@export var total_crumbs: int = 3_000_000
@export var visual_per_cell: int = 24
@export var crumb_radius: float = 0.018
@export var random_seed: int = 4711
@export var crumb_colors: Array[Color] = [
	Color(0.80, 0.62, 0.38),
	Color(0.70, 0.50, 0.30),
	Color(0.90, 0.75, 0.50),
	Color(0.93, 0.27, 0.27),
	Color(0.97, 0.78, 0.25),
	Color(0.25, 0.82, 0.80),
	Color(1.00, 0.45, 0.65),
	Color(0.45, 0.85, 0.45),
]

var cols: int = 0
var rows: int = 0
var counts: PackedInt32Array = PackedInt32Array()
var initial_per_cell: int = 0
var remaining: int = 0

var _multimesh: MultiMesh
var _base_transforms: Array[Transform3D] = []
var _visible_per_cell: PackedInt32Array = PackedInt32Array()

const HIDDEN_OFFSET: Vector3 = Vector3(0.0, -50.0, 0.0)


func _ready() -> void:
	add_to_group("crumb_field")
	cols = int(ceil(size.x / cell_size))
	rows = int(ceil(size.y / cell_size))
	var cell_count: int = cols * rows
	initial_per_cell = int(ceil(float(total_crumbs) / float(cell_count)))

	counts.resize(cell_count)
	_visible_per_cell.resize(cell_count)
	for i in cell_count:
		counts[i] = initial_per_cell

	var saved: Array = Game.consume_field_state()
	if saved.size() == cell_count:
		for i in cell_count:
			counts[i] = clampi(int(saved[i]), 0, initial_per_cell)

	_build_multimesh()
	_recount()
	for i in cell_count:
		_update_cell_visual(i)
	Game.crumb_field = self


func _exit_tree() -> void:
	if Game.crumb_field == self:
		Game.crumb_field = null


# ---------------------------------------------------------------------------
# Darstellung
# ---------------------------------------------------------------------------

func _build_multimesh() -> void:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = crumb_radius
	mesh.height = crumb_radius * 1.4
	mesh.radial_segments = 6
	mesh.rings = 3

	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.8
	mesh.material = material

	_multimesh = MultiMesh.new()
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_colors = true
	_multimesh.mesh = mesh
	_multimesh.instance_count = cols * rows * visual_per_cell

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = random_seed
	_base_transforms.clear()
	var half: Vector2 = size * 0.5
	for cell in cols * rows:
		var cx: int = cell % cols
		var cz: int = cell / cols
		for k in visual_per_cell:
			var x: float = -half.x + (cx + rng.randf()) * cell_size
			var z: float = -half.y + (cz + rng.randf()) * cell_size
			x = clampf(x, -half.x, half.x)
			z = clampf(z, -half.y, half.y)
			var s: float = rng.randf_range(0.6, 1.5)
			var rot: Basis = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.6, 1.0), s))
			var t: Transform3D = Transform3D(rot, Vector3(x, crumb_radius * 0.5, z))
			var index: int = cell * visual_per_cell + k
			_base_transforms.append(t)
			_multimesh.set_instance_transform(index, t)
			_multimesh.set_instance_color(index, crumb_colors[rng.randi() % crumb_colors.size()])

	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = "CrumbMultiMesh"
	mmi.multimesh = _multimesh
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _update_cell_visual(cell: int) -> void:
	# floor: Der erste Krümel, der aus einem vollen Feld verschwindet, ist sichtbar.
	var target: int = 0
	if counts[cell] > 0:
		target = maxi(1, int(floor(float(counts[cell]) / float(initial_per_cell) * visual_per_cell)))
	var current: int = _visible_per_cell[cell]
	if target == current:
		return
	for k in visual_per_cell:
		var index: int = cell * visual_per_cell + k
		var t: Transform3D = _base_transforms[index]
		if k >= target:
			t.origin += HIDDEN_OFFSET
		_multimesh.set_instance_transform(index, t)
	_visible_per_cell[cell] = target


func _recount() -> void:
	var total: int = 0
	for c in counts:
		total += c
	remaining = total


# ---------------------------------------------------------------------------
# Krümel entnehmen
# ---------------------------------------------------------------------------

func _cell_center(cell: int) -> Vector3:
	var cx: int = cell % cols
	var cz: int = cell / cols
	return Vector3(-size.x * 0.5 + (cx + 0.5) * cell_size, 0.0, -size.y * 0.5 + (cz + 0.5) * cell_size)


## Entnimmt bis zu `amount` Krümel im Umkreis `radius` um einen Weltpunkt.
## Nächste Felder zuerst. Gibt die tatsächlich entnommene Menge zurück.
func take_at(world_pos: Vector3, radius: float, amount: int) -> int:
	if amount <= 0 or remaining <= 0:
		return 0
	var local: Vector3 = to_local(world_pos)
	var half: Vector2 = size * 0.5
	if local.x < -half.x - radius or local.x > half.x + radius or local.z < -half.y - radius or local.z > half.y + radius:
		return 0

	var search: float = radius + cell_size * 0.71
	var min_cx: int = clampi(int(floor((local.x - search + half.x) / cell_size)), 0, cols - 1)
	var max_cx: int = clampi(int(floor((local.x + search + half.x) / cell_size)), 0, cols - 1)
	var min_cz: int = clampi(int(floor((local.z - search + half.y) / cell_size)), 0, rows - 1)
	var max_cz: int = clampi(int(floor((local.z + search + half.y) / cell_size)), 0, rows - 1)

	var candidates: Array = []
	for cz in range(min_cz, max_cz + 1):
		for cx in range(min_cx, max_cx + 1):
			var cell: int = cz * cols + cx
			if counts[cell] <= 0:
				continue
			var center: Vector3 = _cell_center(cell)
			var d: float = Vector2(center.x - local.x, center.z - local.z).length()
			if d <= search:
				candidates.append([d, cell])
	candidates.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])

	var taken: int = 0
	for entry in candidates:
		if taken >= amount:
			break
		var cell: int = entry[1]
		var take: int = mini(counts[cell], amount - taken)
		counts[cell] -= take
		taken += take
		_update_cell_visual(cell)

	if taken > 0:
		remaining -= taken
		field_changed.emit(remaining)
	return taken


## Entnimmt Krümel aus zufälligen, nicht leeren Feldern (für Helfer).
func take_random(amount: int) -> int:
	if amount <= 0 or remaining <= 0:
		return 0
	var taken: int = 0
	var tries: int = 0
	var cell_count: int = counts.size()
	while taken < amount and tries < 64 and remaining - taken > 0:
		tries += 1
		var cell: int = randi() % cell_count
		if counts[cell] <= 0:
			continue
		var take: int = mini(counts[cell], amount - taken)
		counts[cell] -= take
		taken += take
		_update_cell_visual(cell)
	if taken > 0:
		remaining -= taken
		field_changed.emit(remaining)
	return taken


func get_state() -> PackedInt32Array:
	return counts
