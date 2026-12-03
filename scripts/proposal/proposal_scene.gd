extends Node3D
## Antrags-Szene nach dem Ringfund, in Ich-Perspektive.
## Ablauf: Ring glitzert im Teppich -> "DER RING!" -> es klingelt, dein Schatz kommt
## herein (jedes Mal eine andere Figur) -> du gehst auf ein Knie -> "Ja!" -> Statistik.
## Klick, Leertaste oder E springt zum nächsten Schritt.

const AUTO_ADVANCE: float = 4.5
const LAST_PARTNER_PATH: String = "user://settings.cfg"

var _camera: Camera3D
var _look_target: Vector3 = Vector3(0, 0, -0.9)
var _ring_model: Node3D
var _ring_box: Node3D
var _partner: Partner
var _partner_walking: bool = false
var _partner_target: Vector3 = Vector3(0, 0, -1.5)
var _confetti: Array[CPUParticles3D] = []

var _subtitle: Label
var _big: Label
var _stats_panel: Control
var _rows: VBoxContainer
var _steps: Array[Dictionary] = []
var _step: int = -1
var _step_timer: float = 0.0
var _finished: bool = false


func _ready() -> void:
	Game.playing = false
	Game.ui_open = true
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.play_music("")
	_build_world()
	_build_ui()
	_build_steps()
	_next_step()


func _process(delta: float) -> void:
	if _camera != null:
		var current: Vector3 = _camera.global_position - _camera.global_basis.z
		_camera.look_at(current.lerp(_look_target, clampf(delta * 3.0, 0.0, 1.0)))
	if _partner_walking:
		var to: Vector3 = _partner_target - _partner.position
		to.y = 0.0
		if to.length() < 0.05:
			_partner_walking = false
			_partner.stand()
		else:
			_partner.position += to.normalized() * minf(1.3 * delta, to.length())
			_partner.rotation.y = atan2(to.x, to.z)
			_partner.walk(delta)
	elif _partner != null and _partner.visible:
		# Blick zur Kamera
		var face: Vector3 = _camera.global_position - _partner.global_position
		_partner.rotation.y = lerp_angle(_partner.rotation.y, atan2(face.x, face.z), delta * 4.0)

	if _finished:
		return
	_step_timer += delta
	if _step_timer >= float(_steps[_step].get("time", AUTO_ADVANCE)):
		_next_step()


func _unhandled_input(event: InputEvent) -> void:
	if _finished:
		return
	var advance: bool = event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		advance = advance or (mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT)
	if advance and _step_timer > 0.4:
		_next_step()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------------
# Ablauf
# ---------------------------------------------------------------------------

func _build_steps() -> void:
	_steps = [
		{"text": "PROPOSAL_FOUND", "time": 3.5, "do": _step_found},
		{"big": "PROPOSAL_RING", "time": 2.8, "do": _step_ring},
		{"text": "PROPOSAL_1", "do": _step_blow},
		{"text": "PROPOSAL_2", "time": 5.0, "do": _step_doorbell},
		{"text": "PROPOSAL_3", "do": _step_kneel},
		{"text": "PROPOSAL_4", "time": 3.0, "do": func() -> void: pass},
	]
	if Game.get_level("W10") > 0:
		_steps.append({"text": "PROPOSAL_5", "time": 3.5, "do": func() -> void: _partner.look_side()})
	_steps.append({"text": "PROPOSAL_6", "time": 4.0, "do": _step_yes})
	_steps.append({"big": "PROPOSAL_7", "time": 3.5, "do": func() -> void: pass})
	_steps.append({"time": 9999.0, "do": _show_stats})


func _next_step() -> void:
	if _step >= _steps.size() - 1:
		return
	_step += 1
	_step_timer = 0.0
	var s: Dictionary = _steps[_step]
	_subtitle.text = tr(String(s.get("text", "")))
	_subtitle.get_parent().visible = s.has("text")
	_big.text = tr(String(s.get("big", "")))
	_big.visible = s.has("big")
	if s.has("big"):
		_big.scale = Vector2(0.3, 0.3)
		_big.pivot_offset = _big.size * 0.5
		create_tween().tween_property(_big, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var action: Callable = s["do"]
	action.call()


func _step_found() -> void:
	_camera.position = Vector3(0, 1.25, 0)
	_look_target = _ring_model.global_position
	var t: Tween = create_tween()
	t.tween_property(_camera, "position", Vector3(0, 0.75, -0.25), 3.2).set_ease(Tween.EASE_IN_OUT)


func _step_ring() -> void:
	Sfx.play(Sfx.SPARKLE, 0.0)
	Sfx.play_music("proposal")
	var t: Tween = create_tween().set_parallel(true)
	t.tween_property(_ring_model, "position:y", 0.35, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_ring_model, "scale", Vector3.ONE * 1.6, 0.8)


func _step_blow() -> void:
	# Ring wandert ins Schmuckkästchen vor der Kamera.
	_camera.position = Vector3(0, 1.6, 0)
	_look_target = Vector3(0, 1.0, -1.0)
	_ring_model.hide()
	_ring_box.show()
	_ring_box.scale = Vector3.ZERO
	create_tween().tween_property(_ring_box, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _step_doorbell() -> void:
	Sfx.play(Sfx.DOORBELL, 0.0)
	_look_target = Vector3(2.6, 1.5, -5.5)
	_partner.show()
	_partner.position = Vector3(2.6, 0, -6.6)
	_partner_target = Vector3(2.4, 0, -4.2)
	_partner_walking = true
	var t: Tween = create_tween()
	t.tween_interval(2.0)
	t.tween_callback(func() -> void:
		_partner_target = Vector3(0.0, 0, -1.5)
		_partner_walking = true)
	t.tween_method(func(v: Vector3) -> void: _look_target = v, Vector3(2.6, 1.5, -5.5), Vector3(0, 1.5, -1.5), 2.5)


func _step_kneel() -> void:
	_partner.position = Vector3(0.0, 0, -1.5)
	_partner_walking = false
	_partner.stand()
	var t: Tween = create_tween()
	t.tween_property(_camera, "position", Vector3(0, 0.95, 0), 0.9).set_ease(Tween.EASE_IN_OUT)
	_look_target = Vector3(0, _partner.eye_height() * 0.85, -1.5)
	# Kästchen klappt auf und wird hochgehalten
	var lid: Node3D = _ring_box.get_node("Lid")
	var lt: Tween = create_tween()
	lt.tween_interval(0.8)
	lt.tween_property(lid, "rotation:x", deg_to_rad(-110), 0.5)
	lt.parallel().tween_property(_ring_box, "position", Vector3(0.06, -0.2, -0.55), 0.5)
	_partner.surprised()


func _step_yes() -> void:
	_partner.cheer()
	Sfx.play(Sfx.BUY, 0.0, 1.0)
	Sfx.play(Sfx.COINS, -4.0, 0.8)
	for p in _confetti:
		p.emitting = true


func _show_stats() -> void:
	_finished = true
	_subtitle.get_parent().hide()
	_big.hide()
	_stats_panel.show()
	var rows: VBoxContainer = _rows
	for c in rows.get_children():
		c.queue_free()
	var minutes: int = int(Game.play_time / 60.0)
	var finds: int = 0
	for id in Game.found_items:
		finds += int(Game.found_items[id])
	var lines: Array[String] = [
		tr("STATS_TIME") % ("%d:%02d h" % [minutes / 60, minutes % 60]),
		tr("STATS_CRUMBS") % NumberFormat.format(Game.crumbs_collected),
		tr("STATS_EARNED") % NumberFormat.format(Game.get_stat("total_earned")),
		tr("STATS_PAYOUTS") % NumberFormat.format(Game.get_stat("bag_emptied")),
		tr("STATS_FINDS") % NumberFormat.format(finds),
		tr("STATS_UPGRADES") % NumberFormat.format(Game.get_stat("upgrades_bought")),
		tr("STATS_ACHIEVEMENTS") % [Achievements.unlocked_count(), Achievements.total_count()],
	]
	for line in lines:
		var l: Label = UiStyle.label(line, 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		rows.add_child(l)


# ---------------------------------------------------------------------------
# Aufbau
# ---------------------------------------------------------------------------

func _build_world() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.82, 0.74, 0.66)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.94, 0.88)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.rotation = Vector3(deg_to_rad(-50), deg_to_rad(30), 0)
	add_child(sun)
	var warm: OmniLight3D = OmniLight3D.new()
	warm.light_color = Color(1.0, 0.88, 0.75)
	warm.omni_range = 6.0
	warm.light_energy = 0.8
	warm.position = Vector3(0, 2.4, -1.0)
	add_child(warm)

	_add_box(Vector3(14, 0.2, 12), Vector3(0, -0.1, 0), load("res://assets/materials/floor_wood.tres"))
	_add_box(Vector3(10, 0.02, 8), Vector3(0, 0.01, 0), load("res://assets/materials/carpet.tres"))
	var wall: Material = load("res://assets/materials/wall.tres")
	# Rückwand mit Türöffnung bei x = 2,6
	_add_box(Vector3(9.0, 2.8, 0.2), Vector3(-2.5, 1.4, -6.1), wall)
	_add_box(Vector3(3.6, 2.8, 0.2), Vector3(5.2, 1.4, -6.1), wall)
	_add_box(Vector3(1.4, 0.7, 0.2), Vector3(2.6, 2.45, -6.1), wall)
	_add_box(Vector3(1.4, 2.1, 0.05), Vector3(2.6, 1.05, -7.0), _plain(Color(0.95, 0.9, 0.8)))  # Flur
	_add_box(Vector3(0.2, 2.8, 12), Vector3(-7.1, 1.4, 0), wall)
	_add_box(Vector3(0.2, 2.8, 12), Vector3(7.1, 1.4, 0), wall)
	_add_box(Vector3(14.4, 2.8, 0.2), Vector3(0, 1.4, 6.1), wall)
	var sofa: Material = load("res://assets/materials/sofa_fabric.tres")
	_add_box(Vector3(2.6, 0.45, 0.95), Vector3(-2.5, 0.225, -5.4), sofa)
	_add_box(Vector3(2.6, 0.9, 0.25), Vector3(-2.5, 0.45, -5.88), sofa)

	# Ring im Teppich (glitzert)
	_ring_model = preload("res://scripts/world/ring_pickup.gd").build_ring_model()
	_ring_model.position = Vector3(0, 0.07, -0.9)
	add_child(_ring_model)
	var glint: OmniLight3D = OmniLight3D.new()
	glint.light_color = Color(1.0, 0.92, 0.6)
	glint.omni_range = 0.8
	glint.light_energy = 2.0
	glint.position = Vector3(0, 0.15, 0)
	_ring_model.add_child(glint)
	var rt: Tween = create_tween().set_loops()
	rt.tween_property(_ring_model, "rotation:y", TAU, 3.0).from(0.0)

	_camera = Camera3D.new()
	_camera.fov = 70.0
	_camera.near = 0.02
	_camera.position = Vector3(0, 1.25, 0)
	add_child(_camera)
	_camera.look_at(_look_target)

	_ring_box = _build_ring_box()
	_ring_box.position = Vector3(0.12, -0.28, -0.5)
	_ring_box.hide()
	_camera.add_child(_ring_box)

	_partner = Partner.new(_pick_partner_traits())
	_partner.hide()
	add_child(_partner)

	var colors: Array[Color] = [Color(0.93, 0.27, 0.27), Color(0.97, 0.78, 0.25), Color(0.25, 0.82, 0.8),
		Color(1.0, 0.45, 0.65), Color(0.45, 0.85, 0.45), Color(0.8, 0.62, 0.38)]
	for c in colors:
		var p: CPUParticles3D = CPUParticles3D.new()
		var m: BoxMesh = BoxMesh.new()
		m.size = Vector3(0.04, 0.04, 0.01)
		var mat: StandardMaterial3D = _plain(c)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.material = mat
		p.mesh = m
		p.amount = 40
		p.lifetime = 3.0
		p.one_shot = true
		p.explosiveness = 0.9
		p.emitting = false
		p.direction = Vector3(0, 1, 0)
		p.spread = 50.0
		p.initial_velocity_min = 3.0
		p.initial_velocity_max = 5.5
		p.gravity = Vector3(0, -3.0, 0)
		p.angular_velocity_min = -360.0
		p.angular_velocity_max = 360.0
		p.position = Vector3(0, 0.3, -1.0)
		add_child(p)
		_confetti.append(p)


## Nie zweimal hintereinander dieselbe Figur.
func _pick_partner_traits() -> Dictionary:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(LAST_PARTNER_PATH)
	var last: String = String(cfg.get_value("proposal", "last_partner", ""))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var t: Dictionary = Partner.random_traits(rng)
	for i in 10:
		if Partner.signature(t) != last:
			break
		t = Partner.random_traits(rng)
	cfg.set_value("proposal", "last_partner", Partner.signature(t))
	cfg.save(LAST_PARTNER_PATH)
	return t


func _build_ring_box() -> Node3D:
	var root: Node3D = Node3D.new()
	var velvet: StandardMaterial3D = _plain(Color(0.55, 0.08, 0.15))
	velvet.roughness = 1.0
	var base: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.09, 0.05, 0.09)
	base.mesh = bm
	base.material_override = velvet
	root.add_child(base)
	var lid: Node3D = Node3D.new()
	lid.name = "Lid"
	lid.position = Vector3(0, 0.025, -0.045)   # Scharnier hinten
	root.add_child(lid)
	var lm: MeshInstance3D = MeshInstance3D.new()
	var lb: BoxMesh = BoxMesh.new()
	lb.size = Vector3(0.09, 0.025, 0.09)
	lm.mesh = lb
	lm.material_override = velvet
	lm.position = Vector3(0, 0.0125, 0.045)
	lid.add_child(lm)
	var ring: Node3D = preload("res://scripts/world/ring_pickup.gd").build_ring_model()
	ring.scale = Vector3.ONE * 0.4
	ring.position = Vector3(0, 0.04, 0)
	root.add_child(ring)
	return root


func _add_box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var m: BoxMesh = BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.position = pos
	mi.material_override = mat
	add_child(mi)


func _plain(c: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = c
	return m


func _build_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var root: Control = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var sub_panel: PanelContainer = UiStyle.panel()
	sub_panel.anchor_left = 0.15
	sub_panel.anchor_right = 0.85
	sub_panel.anchor_top = 0.8
	sub_panel.anchor_bottom = 0.93
	sub_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sub_panel)
	_subtitle = UiStyle.label("", 30)
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub_panel.add_child(_subtitle)

	_big = UiStyle.label("", 110, Color(1.0, 0.85, 0.35))
	_big.add_theme_color_override("font_outline_color", UiStyle.BROWN)
	_big.add_theme_constant_override("outline_size", 20)
	_big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_big)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.hide()
	root.add_child(center)
	_stats_panel = center
	var panel: PanelContainer = UiStyle.panel()
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(UiStyle.label("STATS_TITLE", 42, UiStyle.ACCENT))
	_rows = VBoxContainer.new()
	box.add_child(_rows)
	box.add_child(UiStyle.button("STATS_CONTINUE", func() -> void: Game.continue_after_proposal()))
	box.add_child(UiStyle.button("MENU_TO_MAIN", func() -> void: Game.go_to_menu()))
