class_name CrumbField
extends Node3D
## Krümel-Felder-System.
## Der Teppich ist in quadratische Felder aufgeteilt. Jedes Feld speichert nur
## seine Krümelanzahl als Zahl. Sichtbar ist eine repräsentative Menge
## (MultiMesh): Je leerer ein Feld, desto weniger Krümel werden gezeichnet.

signal field_changed(remaining: int)

## Eindeutiger Name im Spielstand ("main" = großer Teppich).
@export var field_id: String = "main"
## 0 = Teppich (immer offen), 1–5 = Zone, die erst mit Upgrade Z1–Z5 freigeschaltet wird.
@export var zone: int = 0
## Nur Treffer in dieser Höhe (± Meter zur Feldhöhe) sammeln hier.
## So greift ein Treffer oben am Regal nicht ins Feld unter dem Sofa.
@export var vertical_tolerance: float = 100.0
## Zusätzliche Reichweite, damit man unter Möbel und hinter die Heizung kommt.
@export var extra_reach: float = 0.0
## Krümel erst zeigen, wenn die Zone offen ist (sie liegen unter Möbeln/Abdeckungen).
@export var hide_while_locked: bool = true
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
var _instance_visible: PackedByteArray = PackedByteArray()
var _combed: PackedByteArray = PackedByteArray()   # Saugspur: von hier ist die oberste Schicht weg

## In einer Saugspur bleibt nur jeder n-te Krümel sichtbar (der Rest steckt tiefer im Teppich).
const COMB_KEEP_EVERY: int = 10

const HIDDEN_OFFSET: Vector3 = Vector3(0.0, -50.0, 0.0)


func _ready() -> void:
	add_to_group("crumb_field")
	cols = int(ceil(size.x / cell_size))
	rows = int(ceil(size.y / cell_size))
	var cell_count: int = cols * rows
	initial_per_cell = int(ceil(float(total_crumbs) / float(cell_count)))
	# Krümel-Details aus den Optionen: mehr sichtbare Krümel pro Feld
	visual_per_cell = maxi(4, int(round(visual_per_cell * Settings.crumb_detail_factor())))

	counts.resize(cell_count)
	_visible_per_cell.resize(cell_count)
	for i in cell_count:
		counts[i] = initial_per_cell

	var saved: Array = Game.consume_field_state(field_id)
	if saved.size() == cell_count:
		for i in cell_count:
			counts[i] = clampi(int(saved[i]), 0, initial_per_cell)

	_build_multimesh()
	_recount()
	for i in cell_count:
		_update_cell_visual(i)
	Game.register_field(self)
	_update_lock_visual()
	Game.upgrade_bought.connect(func(_id: String, _lvl: int) -> void: _update_lock_visual())


func _update_lock_visual() -> void:
	var mmi: Node3D = get_node_or_null("CrumbMultiMesh")
	if mmi != null:
		mmi.visible = is_unlocked() or not hide_while_locked


func _exit_tree() -> void:
	Game.unregister_field(self)


func is_unlocked() -> bool:
	return zone <= 0 or Game.is_zone_unlocked(zone)


## Liegt ein Weltpunkt über/neben diesem Feld (für Sperr-Hinweise)?
func covers_point(world_pos: Vector3, margin: float = 0.3) -> bool:
	var local: Vector3 = to_local(world_pos)
	if absf(local.y) > vertical_tolerance:
		return false
	var half: Vector2 = size * 0.5 + Vector2(margin + extra_reach, margin + extra_reach)
	return absf(local.x) <= half.x and absf(local.z) <= half.y


func cell_world_position(cell: int) -> Vector3:
	return to_global(_cell_center(cell))


func cell_fill(cell: int) -> float:
	if cell < 0 or cell >= counts.size() or initial_per_cell <= 0:
		return 0.0
	return float(counts[cell]) / float(initial_per_cell)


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
	_instance_visible.resize(_multimesh.instance_count)
	_instance_visible.fill(1)
	_combed.resize(_multimesh.instance_count)
	_combed.fill(0)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = random_seed
	_base_transforms.clear()
	var half: Vector2 = size * 0.5
	for cell in cols * rows:
		_visible_per_cell[cell] = visual_per_cell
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


## Passt die sichtbaren Krümel eines Feldes an seine Zahl an.
## `near` (lokal): Es verschwinden die Krümel, die diesem Punkt am nächsten liegen –
## man sieht also genau dort, wo man klickt/saugt, wie der Teppich sauber wird.
func _update_cell_visual(cell: int, near: Vector3 = Vector3.INF) -> void:
	# floor: Der erste Krümel, der aus einem vollen Feld verschwindet, ist sichtbar.
	var target: int = 0
	if counts[cell] > 0:
		target = maxi(1, int(floor(float(counts[cell]) / float(initial_per_cell) * visual_per_cell)))
	var current: int = _visible_per_cell[cell]
	if target == current:
		return
	var base: int = cell * visual_per_cell
	if target < current and near == Vector3.INF:
		# Ohne Bezugspunkt (Laden, Helfer): einfach von hinten ausblenden – die Lage ist eh zufällig.
		var to_hide: int = current - target
		for k in range(visual_per_cell - 1, -1, -1):
			if to_hide <= 0:
				break
			if _instance_visible[base + k] == 1:
				_set_instance(base + k, false)
				to_hide -= 1
	elif target < current:
		for n in current - target:
			var pick: int = -1
			var best: float = INF
			for k in visual_per_cell:
				var index: int = base + k
				if _instance_visible[index] == 0:
					continue
				var score: float = _base_transforms[index].origin.distance_squared_to(near)
				if score < best:
					best = score
					pick = index
			if pick < 0:
				break
			_set_instance(pick, false)
	else:
		var missing: int = target - current
		for k in visual_per_cell:
			if missing <= 0:
				break
			if _instance_visible[base + k] == 0:
				_set_instance(base + k, true)
				missing -= 1
	_visible_per_cell[cell] = target


func _set_instance(index: int, visible_now: bool) -> void:
	_instance_visible[index] = 1 if visible_now else 0
	var t: Transform3D = _base_transforms[index]
	if not visible_now or _combed_hidden(index):
		t.origin += HIDDEN_OFFSET
	_multimesh.set_instance_transform(index, t)


func _combed_hidden(index: int) -> bool:
	return _combed[index] == 1 and index % COMB_KEEP_EVERY != 0


## Saugspur: Alle Krümel-Modelle im Kreis werden ausgedünnt – man sieht sofort,
## wo man gesaugt hat. Reine Optik, die Krümelzahl ändert sich dadurch nicht.
func comb_at(world_pos: Vector3, radius: float) -> void:
	if _multimesh == null or not is_unlocked() or remaining <= 0:
		return
	var local: Vector3 = to_local(world_pos)
	if absf(local.y) > vertical_tolerance:
		return
	radius += extra_reach
	var half: Vector2 = size * 0.5
	if local.x < -half.x - radius or local.x > half.x + radius or local.z < -half.y - radius or local.z > half.y + radius:
		return
	var min_cx: int = clampi(int(floor((local.x - radius + half.x) / cell_size)), 0, cols - 1)
	var max_cx: int = clampi(int(floor((local.x + radius + half.x) / cell_size)), 0, cols - 1)
	var min_cz: int = clampi(int(floor((local.z - radius + half.y) / cell_size)), 0, rows - 1)
	var max_cz: int = clampi(int(floor((local.z + radius + half.y) / cell_size)), 0, rows - 1)
	var r2: float = radius * radius
	for cz in range(min_cz, max_cz + 1):
		for cx in range(min_cx, max_cx + 1):
			var base: int = (cz * cols + cx) * visual_per_cell
			for k in visual_per_cell:
				var index: int = base + k
				if _combed[index] == 1:
					continue
				var o: Vector3 = _base_transforms[index].origin
				if (o.x - local.x) * (o.x - local.x) + (o.z - local.z) * (o.z - local.z) > r2:
					continue
				_combed[index] = 1
				if _instance_visible[index] == 1 and _combed_hidden(index):
					_set_instance(index, true)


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
	if amount <= 0 or remaining <= 0 or not is_unlocked():
		return 0
	var local: Vector3 = to_local(world_pos)
	if absf(local.y) > vertical_tolerance:
		return 0
	radius += extra_reach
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
		_update_cell_visual(cell, local)
		Game.check_ring(self, cell, take)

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
		Game.check_ring(self, cell)
	if taken > 0:
		remaining -= taken
		field_changed.emit(remaining)
	return taken


func get_state() -> PackedInt32Array:
	return counts
