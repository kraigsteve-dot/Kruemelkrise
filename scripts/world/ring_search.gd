extends Node3D
## Suchwerkzeuge für den Ring (Upgrades F1–F7). Liest nur Werte aus Game:
## - Taschenlampe: Lichtkegel an der Kamera, die Zielstelle blitzt auf, wenn der Ring nah ist
## - Metalldetektor: piept schneller, je näher der Ring ist (ohne Ringfilter auch mal bei Kronkorken)
## - Hellseherin: Hinweis im Bild, welche Zonen es nicht sind
## - Spürhund Rex: Pfeil oben im Bild zeigt grob in Richtung Ring
## - Röntgenbrille: In der Nähe leuchtet ein Kreis, irgendwo darin liegt der Ring
## Grundsatz: Werkzeuge geben nur Hinweise – den Ring selbst sieht man erst, wenn er freigesaugt ist.

const GLINT_COOLDOWN: float = 1.2
const FALSE_ALARM_CHANCE: float = 0.06   # pro Sekunde, ohne Ringfilter

var _flashlight: SpotLight3D
var _glint: MeshInstance3D
var _glint_cooldown: float = 0.0
var _beep_timer: float = 0.0
var _false_alarm: float = 0.0
var _ghost: MeshInstance3D
var _arrow_jitter: float = 0.0
var _arrow_jitter_timer: float = 0.0

var _ui: Control
var _arrow: Label
var _detector: ProgressBar
var _psychic: Label


func _ready() -> void:
	_build_glint()
	_build_ghost()
	_build_ui()
	Game.upgrade_bought.connect(func(_id: String, _lvl: int) -> void: _update_static())
	Game.locale_changed.connect(_update_static)
	Game.ring_revealed.connect(func(_pos: Vector3) -> void: _update_static())
	_update_static.call_deferred()


func _process(delta: float) -> void:
	_glint_cooldown = maxf(0.0, _glint_cooldown - delta)
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var active: bool = Game.ring_state == "hidden" and player != null
	var ring_pos: Vector3 = Game.ring_world_position() if active else Vector3.INF
	if ring_pos == Vector3.INF:
		active = false

	_update_flashlight(player)
	_update_glint(player, ring_pos, active)
	_update_detector(delta, player, ring_pos, active)
	_update_arrow(delta, player, ring_pos, active)
	_update_ghost(player, ring_pos, active)


# ---------------------------------------------------------------------------
# Taschenlampe
# ---------------------------------------------------------------------------

func _update_flashlight(player: Node3D) -> void:
	if Game.flashlight_range <= 0.0 or player == null:
		if _flashlight != null:
			_flashlight.visible = false
		return
	if _flashlight == null or not is_instance_valid(_flashlight):
		var cam: Camera3D = player.get_node_or_null("Head/Camera3D")
		if cam == null:
			return
		_flashlight = SpotLight3D.new()
		_flashlight.light_color = Color(1.0, 0.96, 0.85)
		_flashlight.spot_range = 7.0
		_flashlight.spot_angle = 22.0
		_flashlight.light_energy = 1.4
		_flashlight.position = Vector3(0.15, -0.1, 0)
		cam.add_child(_flashlight)
	_flashlight.visible = true


func _update_glint(player: Node3D, ring_pos: Vector3, active: bool) -> void:
	if not active or Game.flashlight_range <= 0.0 or _glint_cooldown > 0.0:
		return
	var ray: RayCast3D = player.get_node_or_null("Head/Camera3D/RayCast3D")
	if ray == null or not ray.is_colliding():
		return
	var hit: Vector3 = ray.get_collision_point()
	var flat: float = Vector2(hit.x - ring_pos.x, hit.z - ring_pos.z).length()
	if flat > Game.flashlight_range or absf(hit.y - ring_pos.y) > 0.8:
		return
	_glint_cooldown = GLINT_COOLDOWN
	_glint.global_position = hit + Vector3(0, 0.04, 0)
	_glint.visible = true
	_glint.scale = Vector3.ZERO
	var t: Tween = _glint.create_tween()
	t.tween_property(_glint, "scale", Vector3.ONE, 0.12)
	t.parallel().tween_property(_glint, "rotation:z", PI * 0.5, 0.45)
	t.tween_property(_glint, "scale", Vector3.ZERO, 0.3)
	t.tween_callback(_glint.hide)
	Sfx.play(Sfx.SPARKLE, -16.0, 1.4)


# ---------------------------------------------------------------------------
# Metalldetektor
# ---------------------------------------------------------------------------

func _update_detector(delta: float, player: Node3D, ring_pos: Vector3, active: bool) -> void:
	_detector.visible = Game.detector_range > 0.0 and Game.ring_state == "hidden"
	if not _detector.visible or player == null:
		return
	var strength: float = 0.0
	if active:
		var d: float = Vector2(player.global_position.x - ring_pos.x, player.global_position.z - ring_pos.z).length()
		strength = clampf(1.0 - d / Game.detector_range, 0.0, 1.0)
	# Fehlalarm durch Kronkorken (bis zum Ringfilter)
	if not Game.detector_filter:
		if _false_alarm > 0.0:
			_false_alarm -= delta
			strength = maxf(strength, 0.45)
		elif randf() < FALSE_ALARM_CHANCE * delta:
			_false_alarm = 1.2
	_detector.value = lerpf(_detector.value, strength * 100.0, clampf(delta * 8.0, 0.0, 1.0))
	if strength <= 0.0:
		_beep_timer = 0.0
		return
	_beep_timer -= delta
	if _beep_timer <= 0.0:
		_beep_timer = lerpf(1.0, 0.08, strength)
		Sfx.play(Sfx.BEEP, lerpf(-14.0, -4.0, strength), lerpf(0.9, 1.4, strength))


# ---------------------------------------------------------------------------
# Spürhund und Röntgenbrille
# ---------------------------------------------------------------------------

func _update_arrow(delta: float, player: Node3D, ring_pos: Vector3, active: bool) -> void:
	_arrow.visible = Game.has_sniffer and active
	if not _arrow.visible:
		return
	# Rex ist ungenau: Richtung wackelt um bis zu ±25°.
	_arrow_jitter_timer -= delta
	if _arrow_jitter_timer <= 0.0:
		_arrow_jitter_timer = 2.0
		_arrow_jitter = deg_to_rad(randf_range(-25.0, 25.0))
	var to: Vector3 = ring_pos - player.global_position
	var forward: Vector3 = -player.global_basis.z
	var angle: float = atan2(forward.x * to.z - forward.z * to.x, forward.x * to.x + forward.z * to.z)
	_arrow.rotation = lerp_angle(_arrow.rotation, angle + _arrow_jitter, clampf(delta * 5.0, 0.0, 1.0))


func _update_ghost(player: Node3D, ring_pos: Vector3, active: bool) -> void:
	var show: bool = active and Game.xray_range > 0.0
	if show:
		var d: float = player.global_position.distance_to(ring_pos)
		show = d <= Game.xray_range
	_ghost.visible = show
	if show:
		# Kreis leicht versetzt, damit er nur die Gegend verrät, nicht die genaue Stelle.
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = Game.ring_cell * 7919 + Game.ring_zone
		var offset: Vector2 = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.2, 0.6)
		_ghost.global_position = ring_pos + Vector3(offset.x, 0.03, offset.y)
		var pulse: float = 0.3 + 0.15 * sin(Time.get_ticks_msec() * 0.004)
		(_ghost.material_override as StandardMaterial3D).albedo_color.a = pulse


# ---------------------------------------------------------------------------
# Aufbau
# ---------------------------------------------------------------------------

func _build_glint() -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.97, 0.75, 0.95)
	mat.no_depth_test = false
	var star: ArrayMesh = ArrayMesh.new()
	var verts: PackedVector3Array = PackedVector3Array()
	# Vierzackiger Stern aus zwei schmalen Rauten
	for rot in [0.0, PI * 0.5]:
		var a: Vector3 = Vector3(cos(rot), sin(rot), 0) * 0.09
		var b: Vector3 = Vector3(-sin(rot), cos(rot), 0) * 0.015
		verts.append_array([a, b, -b, -a, -b, b])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	star.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_glint = MeshInstance3D.new()
	_glint.mesh = star
	_glint.material_override = mat
	_glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glint.visible = false
	add_child(_glint)


func _build_ghost() -> void:
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.01
	disc.radial_segments = 32
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true   # auch durch Möbel sichtbar (z. B. oben auf dem Regal)
	mat.albedo_color = Color(0.5, 1.0, 0.7, 0.35)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = disc
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	_ghost = mi
	add_child(_ghost)


func _build_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)

	_arrow = Label.new()
	_arrow.text = "▲"
	_arrow.add_theme_font_size_override("font_size", 46)
	_arrow.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	_arrow.add_theme_color_override("font_outline_color", Color(0.3, 0.2, 0.1))
	_arrow.add_theme_constant_override("outline_size", 10)
	_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_arrow.size = Vector2(60, 60)
	_arrow.pivot_offset = Vector2(30, 30)
	_arrow.anchor_left = 0.5
	_arrow.anchor_right = 0.5
	_arrow.position = Vector2(-30, 70)
	_arrow.visible = false
	_ui.add_child(_arrow)

	var detector_box: VBoxContainer = VBoxContainer.new()
	detector_box.anchor_left = 1.0
	detector_box.anchor_right = 1.0
	detector_box.anchor_top = 0.5
	detector_box.anchor_bottom = 0.5
	detector_box.position = Vector2(-60, -100)
	_ui.add_child(detector_box)
	_detector = ProgressBar.new()
	_detector.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
	_detector.show_percentage = false
	_detector.custom_minimum_size = Vector2(26, 200)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Color(0.4, 0.95, 0.5)
	fill.set_corner_radius_all(6)
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.45)
	bg.set_corner_radius_all(6)
	_detector.add_theme_stylebox_override("fill", fill)
	_detector.add_theme_stylebox_override("background", bg)
	_detector.visible = false
	detector_box.add_child(_detector)

	_psychic = Label.new()
	_psychic.add_theme_font_size_override("font_size", 18)
	_psychic.add_theme_color_override("font_color", Color(0.85, 0.7, 1.0))
	_psychic.add_theme_color_override("font_outline_color", Color(0.15, 0.1, 0.2))
	_psychic.add_theme_constant_override("outline_size", 6)
	_psychic.anchor_left = 0.0
	_psychic.anchor_top = 1.0
	_psychic.anchor_bottom = 1.0
	_psychic.position = Vector2(20, -150)
	_ui.add_child(_psychic)


func _update_static() -> void:
	var excluded: Array[int] = Game.psychic_excluded_zones()
	if excluded.is_empty() or Game.ring_state != "hidden":
		_psychic.text = ""
		return
	var names: Array[String] = []
	for z in excluded:
		names.append(tr("ZONE_%d" % z))
	_psychic.text = tr("HUD_PSYCHIC") % ", ".join(PackedStringArray(names))
