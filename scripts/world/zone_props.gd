extends Node3D
## Zonen im Wohnzimmer: baut die Abdeckungen (Sofakissen, Staubwolle, Teppichrand …)
## und die Hilfsmittel (Wagenheber, Leiter, Bürste) und animiert sie beim Freischalten.
## Außerdem legt es den Ring ins Zimmer, sobald er freigesaugt ist.

const SOFA_LIFT: float = 0.3

@export var sofa_nodes: Array[NodePath] = []
@export var cushion_field: NodePath
@export var carpet_material: Material

var _cushions: Array[Node3D] = []
var _jacks: Array[Node3D] = []
var _dust: Array[Node3D] = []
var _brush: Node3D
var _ladder: Node3D
var _flap_pivot: Node3D
var _ring: Node3D
var _applied: Dictionary = {}   # Zone -> true, damit jede Animation nur einmal läuft


func _ready() -> void:
	_build_cushions()
	_build_jacks()
	_build_dust()
	_build_brush()
	_build_ladder()
	_build_flap()
	for zone in range(1, 6):
		if Game.is_zone_unlocked(zone):
			_apply_zone(zone, false)
	Game.upgrade_bought.connect(_on_upgrade_bought)
	Game.ring_revealed.connect(_spawn_ring)
	if Game.ring_state == "visible":
		_spawn_ring(Game.ring_position)


func _on_upgrade_bought(id: String, _level: int) -> void:
	if id.length() == 2 and id[0] == "Z":
		_apply_zone(int(id.substr(1)), true)


func _apply_zone(zone: int, animate: bool) -> void:
	if _applied.has(zone):
		return
	_applied[zone] = true
	var dur: float = 0.9 if animate else 0.0
	match zone:
		1:  # Wagenheber: Sofa samt Kissen hoch
			for jack in _jacks:
				_tween_scale(jack, Vector3.ONE, dur)
			var lifted: Array[Node3D] = []
			for path in sofa_nodes:
				var n: Node3D = get_node_or_null(path)
				if n != null:
					lifted.append(n)
			var cf: Node3D = get_node_or_null(cushion_field)
			if cf != null:
				lifted.append(cf)
			lifted.append_array(_cushions)
			for n in lifted:
				_tween_pos(n, n.position + Vector3(0, SOFA_LIFT, 0), dur)
		2:  # Kissen fliegen weg
			for i in _cushions.size():
				var c: Node3D = _cushions[i]
				if animate:
					var t: Tween = c.create_tween()
					t.tween_property(c, "position", c.position + Vector3((i - 1) * 0.8, 1.4, 1.2), 0.6).set_ease(Tween.EASE_OUT)
					t.parallel().tween_property(c, "rotation", Vector3(2.0, 1.0 * (i - 1), 0.8), 0.6)
					t.tween_property(c, "scale", Vector3.ZERO, 0.3)
					t.tween_callback(c.hide)
				else:
					c.hide()
		3:  # Staubwolle weg, Bürste lehnt an der Wand
			for d in _dust:
				_tween_scale(d, Vector3.ZERO, dur * 0.6)
			_tween_scale(_brush, Vector3.ONE, dur)
		4:  # Opas Klappleiter am Regal
			_tween_scale(_ladder, Vector3.ONE, dur)
		5:  # Teppichrand klappt hoch
			if animate:
				_flap_pivot.create_tween().tween_property(_flap_pivot, "rotation:x", deg_to_rad(-80.0), 1.2) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				_flap_pivot.rotation.x = deg_to_rad(-80.0)


func _tween_scale(n: Node3D, target: Vector3, dur: float) -> void:
	if n == null:
		return
	if dur <= 0.0:
		n.scale = target
		n.visible = target != Vector3.ZERO
		return
	n.visible = true
	var t: Tween = n.create_tween()
	t.tween_property(n, "scale", target, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if target == Vector3.ZERO:
		t.tween_callback(n.hide)


func _tween_pos(n: Node3D, target: Vector3, dur: float) -> void:
	if dur <= 0.0:
		n.position = target
		return
	n.create_tween().tween_property(n, "position", target, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------------------
# Bausteine (Low-Poly aus Grundformen)
# ---------------------------------------------------------------------------

static func _mat(color: Color, rough: float = 0.8, metal: float = 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _mat(color)
	parent.add_child(mi)
	return mi


func _build_cushions() -> void:
	for i in 3:
		var c: MeshInstance3D = _box(self, Vector3(0.74, 0.16, 0.7), Vector3(-0.76 + i * 0.76, 0.53, -10.35), Color(0.36, 0.45, 0.62))
		c.name = "Cushion%d" % i
		_cushions.append(c)


func _build_jacks() -> void:
	for x in [-1.2, 1.2]:
		for z in [-10.0, -10.8]:
			var jack: Node3D = Node3D.new()
			jack.position = Vector3(x, 0, z)
			add_child(jack)
			_box(jack, Vector3(0.18, 0.05, 0.12), Vector3(0, 0.025, 0), Color(0.85, 0.15, 0.12))
			_box(jack, Vector3(0.05, 0.26, 0.05), Vector3(0, 0.17, 0), Color(0.6, 0.6, 0.62))
			_box(jack, Vector3(0.12, 0.03, 0.1), Vector3(0, 0.3, 0), Color(0.85, 0.15, 0.12))
			jack.scale = Vector3.ZERO
			jack.hide()
			_jacks.append(jack)


func _build_dust() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 99
	var mat: StandardMaterial3D = _mat(Color(0.55, 0.53, 0.5), 1.0)
	for i in 14:
		var mesh: SphereMesh = SphereMesh.new()
		var r: float = rng.randf_range(0.07, 0.13)
		mesh.radius = r
		mesh.height = r * 1.3
		mesh.radial_segments = 7
		mesh.rings = 4
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = Vector3(rng.randf_range(13.58, 13.95), r * 0.5, rng.randf_range(0.75, 2.25))
		add_child(mi)
		_dust.append(mi)


func _build_brush() -> void:
	_brush = Node3D.new()
	_brush.position = Vector3(13.85, 0.0, 2.55)
	_brush.rotation = Vector3(0, 0, deg_to_rad(12))
	add_child(_brush)
	_box(_brush, Vector3(0.03, 0.9, 0.03), Vector3(0, 0.55, 0), Color(0.75, 0.55, 0.3))
	_box(_brush, Vector3(0.05, 0.22, 0.12), Vector3(0, 0.1, 0), Color(0.95, 0.85, 0.2))
	_brush.scale = Vector3.ZERO
	_brush.hide()


func _build_ladder() -> void:
	_ladder = Node3D.new()
	# Lehnt an der breiten Seite des Regals (Front zeigt Richtung Teppich, +z).
	_ladder.position = Vector3(-13.7, 0, -1.78)
	add_child(_ladder)
	var frame: Node3D = Node3D.new()
	frame.rotation = Vector3(deg_to_rad(-14), 0, 0)
	_ladder.add_child(frame)
	var wood: Color = Color(0.82, 0.68, 0.45)
	for x in [-0.22, 0.22]:
		_box(frame, Vector3(0.05, 2.0, 0.05), Vector3(x, 1.0, 0), wood)
	for k in 6:
		_box(frame, Vector3(0.44, 0.04, 0.05), Vector3(0, 0.3 + k * 0.3, 0), wood)
	_ladder.scale = Vector3.ZERO
	_ladder.hide()


func _build_flap() -> void:
	_flap_pivot = Node3D.new()
	_flap_pivot.name = "CarpetFlap"
	_flap_pivot.position = Vector3(0, 0.03, 7.0)
	add_child(_flap_pivot)
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(18.0, 0.03, 0.72)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = Vector3(0, 0, 0.36)
	if carpet_material != null:
		mi.material_override = carpet_material
	else:
		mi.material_override = _mat(Color(0.7, 0.25, 0.25))
	_flap_pivot.add_child(mi)


# ---------------------------------------------------------------------------
# Ring
# ---------------------------------------------------------------------------

func _spawn_ring(world_pos: Vector3) -> void:
	if _ring != null:
		return
	_ring = preload("res://scripts/world/ring_pickup.gd").new()
	_ring.name = "Ring"
	get_parent().add_child(_ring)
	_ring.global_position = world_pos + Vector3(0, 0.12, 0)
