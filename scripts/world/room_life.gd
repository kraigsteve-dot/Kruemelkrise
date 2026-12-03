extends Node3D
## Leben im Wohnzimmer (nur Optik, ändert nichts an Krümeln oder Geld):
## - Eine Tür in der Südwand
## - Eine Katze, die alle paar Minuten hereinkommt, sich irgendwo hinsetzt,
##   sich putzt, leise miaut und wieder geht
## - Die Schwiegermutter steht während ihres Besuchs (Upgrade X3) in der Tür, Arme in die Hüften

const DOOR_POS: Vector3 = Vector3(-8.0, 0.0, 10.95)
const CAT_FIRST_VISIT: Vector2 = Vector2(60.0, 120.0)
const CAT_VISIT_GAP: Vector2 = Vector2(150.0, 300.0)
const CAT_SPEED: float = 1.1
const CAT_COLORS: Array[Color] = [
	Color(0.92, 0.55, 0.22), Color(0.15, 0.14, 0.14), Color(0.6, 0.6, 0.62), Color(0.95, 0.93, 0.88), Color(0.45, 0.3, 0.2),
]

var _door: Node3D
var _cat: Node3D
var _cat_parts: Dictionary = {}
var _cat_state: String = "away"   # away / walk_in / sit / walk_out
var _cat_timer: float = 0.0
var _cat_target: Vector3 = Vector3.ZERO
var _cat_phase: float = 0.0
var _mother: Partner
var _mother_shown: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("room_life")
	_rng.randomize()
	_build_door()
	_build_cat()
	_build_mother()
	_cat_timer = _rng.randf_range(CAT_FIRST_VISIT.x, CAT_FIRST_VISIT.y)


func _process(delta: float) -> void:
	_update_cat(delta)
	_update_mother()


# ---------------------------------------------------------------------------
# Katze
# ---------------------------------------------------------------------------

func _update_cat(delta: float) -> void:
	_cat_timer -= delta
	match _cat_state:
		"away":
			if _cat_timer <= 0.0:
				_start_visit()
		"walk_in", "walk_out":
			var to: Vector3 = _cat_target - _cat.position
			to.y = 0.0
			if to.length() < 0.08:
				if _cat_state == "walk_in":
					_cat_state = "sit"
					_cat_timer = _rng.randf_range(15.0, 30.0)
					_set_sitting(true)
					if _rng.randf() < 0.7:
						Sfx.play(Sfx.MEOW, -14.0, _rng.randf_range(0.9, 1.15))
				else:
					_cat_state = "away"
					_cat.hide()
					_door_open(false)
					_cat_timer = _rng.randf_range(CAT_VISIT_GAP.x, CAT_VISIT_GAP.y)
				return
			_cat.position += to.normalized() * minf(CAT_SPEED * delta, to.length())
			_cat.rotation.y = lerp_angle(_cat.rotation.y, atan2(to.x, to.z), delta * 8.0)
			_animate_walk(delta)
		"sit":
			# Putzen: Kopf nickt ab und zu, Schwanz wedelt langsam
			_cat_phase += delta
			var head: Node3D = _cat_parts["head"]
			head.rotation.x = 0.35 * maxf(0.0, sin(_cat_phase * 3.0)) if fmod(_cat_phase, 6.0) < 2.5 else 0.0
			var tail: Node3D = _cat_parts["tail"]
			tail.rotation.y = 0.5 * sin(_cat_phase * 1.5)
			if _cat_timer <= 0.0:
				_set_sitting(false)
				_cat_state = "walk_out"
				_cat_target = DOOR_POS + Vector3(0, 0, -0.3)
				_door_open(true)


func _start_visit() -> void:
	_cat.position = DOOR_POS + Vector3(0, 0, -0.3)
	_cat.show()
	_door_open(true)
	# Lieblingsplätze: mitten auf dem Teppich, vor dem Sofa, neben der Heizung, vor dem Fernseher
	var spots: Array[Vector3] = [
		Vector3(_rng.randf_range(-6, 6), 0, _rng.randf_range(-4, 4)),
		Vector3(_rng.randf_range(-1.5, 1.5), 0, -8.6),
		Vector3(12.6, 0, _rng.randf_range(0.0, 3.0)),
		Vector3(1.6 if _rng.randf() < 0.5 else -1.6, 0, 9.95),
	]
	_cat_target = spots[_rng.randi() % spots.size()]
	_cat_state = "walk_in"


func _animate_walk(delta: float) -> void:
	_cat_phase += delta * 10.0
	for i in 4:
		var leg: Node3D = _cat_parts["leg%d" % i]
		leg.rotation.x = 0.6 * sin(_cat_phase + (PI if i % 2 == 0 else 0.0) + (0.0 if i < 2 else PI * 0.5))
	var tail: Node3D = _cat_parts["tail"]
	tail.rotation.y = 0.25 * sin(_cat_phase * 0.4)


func _set_sitting(sitting: bool) -> void:
	var body: Node3D = _cat_parts["body"]
	var t: Tween = create_tween()
	t.tween_property(body, "rotation:x", deg_to_rad(-30) if sitting else 0.0, 0.3)
	t.parallel().tween_property(body, "position:y", 0.06 if sitting else 0.0, 0.3)
	for i in 4:
		var leg: Node3D = _cat_parts["leg%d" % i]
		leg.rotation.x = 0.0


func _build_cat() -> void:
	_cat = Node3D.new()
	_cat.name = "Cat"
	add_child(_cat)
	var fur: StandardMaterial3D = StandardMaterial3D.new()
	fur.albedo_color = CAT_COLORS[_rng.randi() % CAT_COLORS.size()]
	fur.roughness = 1.0
	var dark: StandardMaterial3D = StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.05, 0.05)
	var pink: StandardMaterial3D = StandardMaterial3D.new()
	pink.albedo_color = Color(0.95, 0.6, 0.65)

	var body: Node3D = Node3D.new()
	_cat.add_child(body)
	_cat_parts["body"] = body
	_add_box(body, Vector3(0.18, 0.15, 0.42), Vector3(0, 0.24, 0), fur)
	var head: Node3D = Node3D.new()
	head.position = Vector3(0, 0.34, 0.22)
	body.add_child(head)
	_cat_parts["head"] = head
	_add_box(head, Vector3(0.16, 0.14, 0.14), Vector3.ZERO, fur)
	for side in [-1, 1]:
		var ear: MeshInstance3D = MeshInstance3D.new()
		var prism: PrismMesh = PrismMesh.new()
		prism.size = Vector3(0.05, 0.06, 0.02)
		ear.mesh = prism
		ear.material_override = fur
		ear.position = Vector3(side * 0.05, 0.1, -0.01)
		head.add_child(ear)
		_add_box(head, Vector3(0.022, 0.022, 0.01), Vector3(side * 0.035, 0.02, 0.071), dark)
	_add_box(head, Vector3(0.02, 0.015, 0.01), Vector3(0, -0.015, 0.072), pink)
	for i in 4:
		var leg: Node3D = Node3D.new()
		var x: float = -0.06 if i % 2 == 0 else 0.06
		var z: float = 0.15 if i < 2 else -0.15
		leg.position = Vector3(x, 0.18, z)
		body.add_child(leg)
		_cat_parts["leg%d" % i] = leg
		_add_box(leg, Vector3(0.045, 0.18, 0.045), Vector3(0, -0.09, 0), fur)
	var tail: Node3D = Node3D.new()
	tail.position = Vector3(0, 0.28, -0.2)
	body.add_child(tail)
	_cat_parts["tail"] = tail
	var tail_mesh: MeshInstance3D = _add_box(tail, Vector3(0.035, 0.035, 0.3), Vector3(0, 0.08, -0.12), fur)
	tail_mesh.rotation.x = deg_to_rad(-35)
	_cat.hide()


# ---------------------------------------------------------------------------
# Tür und Schwiegermutter
# ---------------------------------------------------------------------------

func _build_door() -> void:
	var frame_col: Color = Color(0.95, 0.94, 0.9)
	var frame_mat: StandardMaterial3D = StandardMaterial3D.new()
	frame_mat.albedo_color = frame_col
	for x in [-0.55, 0.55]:
		_add_box(self, Vector3(0.08, 2.15, 0.06), DOOR_POS + Vector3(x, 1.075, 0), frame_mat)
	_add_box(self, Vector3(1.18, 0.08, 0.06), DOOR_POS + Vector3(0, 2.15, 0), frame_mat)
	var hall: StandardMaterial3D = StandardMaterial3D.new()
	hall.albedo_color = Color(0.35, 0.3, 0.27)
	_add_box(self, Vector3(1.02, 2.1, 0.02), DOOR_POS + Vector3(0, 1.05, 0.04), hall)
	# Türblatt mit Drehpunkt an der linken Kante
	_door = Node3D.new()
	_door.position = DOOR_POS + Vector3(-0.5, 0, -0.02)
	add_child(_door)
	var leaf: StandardMaterial3D = StandardMaterial3D.new()
	leaf.albedo_color = Color(0.82, 0.68, 0.5)
	_add_box(_door, Vector3(1.0, 2.08, 0.04), Vector3(0.5, 1.04, 0), leaf)
	var knob: StandardMaterial3D = StandardMaterial3D.new()
	knob.albedo_color = Color(0.85, 0.75, 0.4)
	knob.metallic = 0.8
	_add_box(_door, Vector3(0.05, 0.05, 0.08), Vector3(0.88, 1.0, -0.03), knob)


func _door_open(open: bool) -> void:
	_door.create_tween().tween_property(_door, "rotation:y", deg_to_rad(-75) if open else 0.0, 0.6) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _build_mother() -> void:
	var t: Dictionary = {
		"female": true, "skin": _rng.randi() % Partner.SKIN_TONES.size(), "hair": Partner.HAIR_COLORS.size() - 1,
		"style": "bun", "top": 4, "pants": 0, "dress": true, "beard": false, "glasses": true,
	}
	_mother = Partner.new(t)
	_mother.position = DOOR_POS + Vector3(0, 0, -0.45)
	_mother.rotation.y = PI   # schaut ins Zimmer
	add_child(_mother)
	_mother.hide()


func _update_mother() -> void:
	var show: bool = (Game.has_mother_in_law or Game.dev_mode) and Game.mother_time_left > 0.0
	if show == _mother_shown:
		return
	_mother_shown = show
	if show:
		_door_open(true)
		_mother.show()
		_mother.scale = Vector3(1, 0.01, 1)
		var t: Tween = _mother.create_tween()
		t.tween_property(_mother, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_mother.call_deferred("hands_on_hips")
	else:
		_mother.hide()
		if _cat_state == "away":
			_door_open(false)


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## Dev-Modus: Katze sofort hereinlassen.
func dev_cat_visit() -> void:
	if _cat_state == "away":
		_start_visit()
