extends Node3D
## Leihhund Bello (Upgrade H4): läuft der Spielfigur hinterher, schnüffelt über den Boden
## und frisst dabei Krümel. Bringt kein Geld, zählt aber für die Sauberkeit (neue Zonen).

const FOLLOW_DISTANCE: float = 1.8
const SPEED: float = 3.2

var _player: Node3D
var _body: Node3D
var _tail: Node3D
var _head: Node3D
var _legs: Array[Node3D] = []
var _target: Vector3 = Vector3.ZERO
var _retarget: float = 0.0
var _phase: float = 0.0
var _eat_accum: float = 0.0


func _ready() -> void:
	add_to_group("dog")
	_build()
	Game.stats_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var active: bool = Game.dog_rate > 0.0
	if active and not visible:
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player != null:
			position = _player.global_position + Vector3(1.0, 0, 1.0)
			position.y = 0.0
	visible = active
	set_process(active)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player == null:
			return
	_retarget -= delta
	var p: Vector3 = _player.global_position
	p.y = 0.0
	if _retarget <= 0.0 or _target.distance_to(p) > FOLLOW_DISTANCE * 2.5:
		# Schnüffelt um die Spielfigur herum, mal links, mal rechts
		var angle: float = randf() * TAU
		_target = p + Vector3(cos(angle), 0, sin(angle)) * FOLLOW_DISTANCE
		_target.x = clampf(_target.x, -13.5, 13.5)
		_target.z = clampf(_target.z, -9.5, 10.5)
		_retarget = randf_range(1.5, 3.5)
	var to: Vector3 = _target - position
	to.y = 0.0
	var moving: bool = to.length() > 0.2
	if moving:
		var step: float = minf(to.length(), SPEED * delta)
		position += to.normalized() * step
		var look: float = atan2(to.x, to.z)
		rotation.y = lerp_angle(rotation.y, look, minf(1.0, delta * 8.0))
	_animate(delta, moving)

	if Game.ui_open:
		return
	_eat_accum += Game.dog_rate * delta
	var whole: int = int(_eat_accum)
	if whole > 0:
		_eat_accum -= whole
		var mouth: Vector3 = global_position + global_transform.basis.z * 0.45
		mouth.y = 0.0
		Game.dog_eat(mouth, whole)


func _animate(delta: float, moving: bool) -> void:
	_phase += delta * (12.0 if moving else 4.0)
	_tail.rotation.y = sin(_phase * 1.6) * 0.6
	for i in _legs.size():
		var leg: Node3D = _legs[i]
		leg.rotation.x = sin(_phase + (PI if i % 2 == 0 else 0.0)) * (0.5 if moving else 0.0)
	# Schnüffeln: Kopf geht zum Boden
	_head.rotation.x = 0.35 + sin(_phase * 0.7) * 0.15


func _mat(color: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build() -> void:
	var fur: StandardMaterial3D = _mat(Color(0.78, 0.55, 0.3))
	var dark: StandardMaterial3D = _mat(Color(0.35, 0.22, 0.12))
	var black: StandardMaterial3D = _mat(Color(0.08, 0.07, 0.07))
	var red: StandardMaterial3D = _mat(Color(0.8, 0.15, 0.15))
	_body = Node3D.new()
	add_child(_body)
	_box(_body, Vector3(0.32, 0.28, 0.7), Vector3(0, 0.42, 0), fur)
	_head = Node3D.new()
	_head.position = Vector3(0, 0.55, 0.38)
	_body.add_child(_head)
	_box(_head, Vector3(0.26, 0.24, 0.26), Vector3(0, 0.02, 0.08), fur)
	_box(_head, Vector3(0.16, 0.12, 0.16), Vector3(0, -0.04, 0.25), fur)
	_box(_head, Vector3(0.07, 0.05, 0.04), Vector3(0, 0.0, 0.34), black)   # Nase
	_box(_head, Vector3(0.04, 0.04, 0.02), Vector3(-0.07, 0.07, 0.21), black)
	_box(_head, Vector3(0.04, 0.04, 0.02), Vector3(0.07, 0.07, 0.21), black)
	_box(_head, Vector3(0.06, 0.16, 0.1), Vector3(-0.15, 0.0, 0.05), dark)  # Ohren
	_box(_head, Vector3(0.06, 0.16, 0.1), Vector3(0.15, 0.0, 0.05), dark)
	_box(_body, Vector3(0.34, 0.06, 0.08), Vector3(0, 0.55, 0.3), red)      # Halsband
	for x in [-0.11, 0.11]:
		for z in [-0.25, 0.25]:
			var leg: Node3D = Node3D.new()
			leg.position = Vector3(x, 0.3, z)
			_body.add_child(leg)
			_box(leg, Vector3(0.09, 0.3, 0.09), Vector3(0, -0.15, 0), fur)
			_legs.append(leg)
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.52, -0.35)
	_body.add_child(_tail)
	var tail_mesh: MeshInstance3D = _box(_tail, Vector3(0.06, 0.06, 0.25), Vector3(0, 0.06, -0.1), dark)
	tail_mesh.rotation.x = -0.6
