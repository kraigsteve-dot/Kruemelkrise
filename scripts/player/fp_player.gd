extends CharacterBody3D
## Spielfigur in Ich-Perspektive.
## WASD/Pfeiltasten laufen, Maus umsehen, Linksklick sammeln,
## E ausleeren/Ring aufheben, T Turbo, Q Espresso. Esc öffnet das Pausenmenü.

@export var base_speed: float = 3.0
@export var acceleration: float = 14.0
@export var mouse_sensitivity: float = 0.0025
@export var click_cooldown: float = 0.18
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _click_timer: float = 0.0
var _vacuum_accum: float = 0.0
var _last_collect_point: Vector3 = Vector3.ZERO
var _crumb_fx: CPUParticles3D
var _wind_fx: CPUParticles3D
var _wind_mat: StandardMaterial3D
var _camera: Camera3D
var _fx_time: float = 0.0
var _aim_ring: MeshInstance3D
var _aim_mat: StandardMaterial3D

@onready var _head: Node3D = $Head
@onready var _collision: CollisionShape3D = $CollisionShape3D
@onready var _tool_holder: Node3D = $Head/Camera3D/ToolHolder
var _fly_velocity: Vector3 = Vector3.ZERO
const FLY_SPEED: float = 1.5        # langsam für ruhige Kamerafahrten
const FLY_SPEED_FAST: float = 6.0
@onready var _ray: RayCast3D = $Head/Camera3D/RayCast3D


func _ready() -> void:
	add_to_group("player")
	mouse_sensitivity *= Settings.mouse_sensitivity
	Settings.changed.connect(func() -> void: mouse_sensitivity = 0.0025 * Settings.mouse_sensitivity)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_build_crumb_fx()
	_build_wind_fx()
	_build_aim_ring()
	_camera = $Head/Camera3D
	_camera.fov = Settings.fov
	Settings.changed.connect(func() -> void: _camera.fov = Settings.fov)


func _unhandled_input(event: InputEvent) -> void:
	if Game.ui_open:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: InputEventMouseMotion = event
		rotate_y(-motion.relative.x * mouse_sensitivity)
		_head.rotate_x(-motion.relative.y * mouse_sensitivity * (-1.0 if Settings.invert_y else 1.0))
		_head.rotation.x = clampf(_head.rotation.x, deg_to_rad(-85.0), deg_to_rad(85.0))
	elif event is InputEventMouseButton and event.is_pressed() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# Erster Klick nach Esc holt nur die Maus zurück, sammelt aber nicht.
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact"):
		if Game.ring_nearby:
			Game.collect_ring()
		elif Game.stuck_robbie_nearby:
			var swarm: Node = get_tree().get_first_node_in_group("robbie_swarm")
			if swarm != null:
				swarm.free_robbie()
		elif Game.can_empty_here():
			Game.empty_bag()
	elif event.is_action_pressed("turbo") and not Game.dev_free_cam:
		Game.activate_turbo()
	elif event.is_action_pressed("espresso"):
		Game.activate_espresso()


func _physics_process(delta: float) -> void:
	_collision.disabled = Game.dev_free_cam
	_tool_holder.visible = not Game.dev_free_cam and not Game.dev_hide_hud
	if Game.dev_free_cam:
		_fly(delta)
		_aim_ring.visible = false
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta

	var input_dir: Vector2 = Vector2.ZERO
	if not Game.ui_open:
		input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var speed: float = base_speed * Game.current_move_mult()
	velocity.x = move_toward(velocity.x, direction.x * speed, acceleration * delta)
	velocity.z = move_toward(velocity.z, direction.z * speed, acceleration * delta)
	move_and_slide()

	_click_timer = maxf(0.0, _click_timer - delta)
	_fx_time = maxf(0.0, _fx_time - delta)
	_crumb_fx.emitting = _fx_time > 0.0
	_update_aim_hint()
	_update_aim_ring()
	Game.player_sucking = false
	if Game.ui_open or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_vacuum_accum = 0.0
		_update_big_vacuum_fx()
		return
	_handle_collecting(delta)
	_update_big_vacuum_fx()


func _handle_collecting(delta: float) -> void:
	if Game.tool_mode == "vacuum":
		if not Input.is_action_pressed("collect"):
			_vacuum_accum = 0.0
			return
		Game.player_sucking = true
		_vacuum_accum += Game.current_vacuum_rate() * delta
		var whole: int = int(_vacuum_accum)
		if whole <= 0:
			return
		_vacuum_accum -= whole
		_collect(whole)
	else:
		if Input.is_action_just_pressed("collect") and _click_timer <= 0.0:
			_click_timer = click_cooldown
			Game.player_sucking = true
			Game.register_click()
			_collect(Game.per_action)


func _collect(amount: int) -> void:
	var space: int = Game.bag_space()
	if space <= 0 or Game.fields.is_empty():
		return
	_ray.force_raycast_update()
	if not _ray.is_colliding():
		return
	var point: Vector3 = _ray.get_collision_point()
	_last_collect_point = point
	var taken: int = Game.collect_at(point, Game.tool_radius, mini(amount, space))
	if taken > 0:
		Game.comb_at(point, Game.tool_radius)
		Game.player_collected.emit(taken)
		Game.note_player_collect()
		_show_crumb_fx(point)


## Dev-Modus: freie Kamera. Fliegt in Blickrichtung, weich beschleunigt (für Trailer-Aufnahmen).
## Laufen-Tasten bewegen, Leertaste hoch, Strg runter, Turbo-Taste schnell.
func _fly(delta: float) -> void:
	var input_dir: Vector2 = Vector2.ZERO
	var vertical: float = 0.0
	if not Game.ui_open:
		input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		vertical = Input.get_action_strength("dev_up") - Input.get_action_strength("dev_down")
	var basis: Basis = _camera.global_transform.basis
	var dir: Vector3 = basis * Vector3(input_dir.x, 0.0, input_dir.y) + Vector3.UP * vertical
	if dir.length() > 1.0:
		dir = dir.normalized()
	var speed: float = FLY_SPEED_FAST if Input.is_action_pressed("turbo") else FLY_SPEED
	_fly_velocity = _fly_velocity.lerp(dir * speed, minf(1.0, delta * 2.5))
	global_position += _fly_velocity * delta
	global_position.y = clampf(global_position.y, -1.4, 1.2)
	velocity = Vector3.ZERO


## Kreis auf dem Boden: genau dort und so groß wird gesaugt bzw. gefegt.
func _build_aim_ring() -> void:
	_aim_ring = MeshInstance3D.new()
	_aim_ring.top_level = true
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.93
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 4
	_aim_ring.mesh = torus
	_aim_mat = StandardMaterial3D.new()
	_aim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aim_mat.no_depth_test = false
	_aim_mat.albedo_color = Color(1, 1, 1, 0.45)
	_aim_ring.material_override = _aim_mat
	_aim_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_aim_ring)


func _update_aim_ring() -> void:
	if Game.ui_open or Game.dev_hide_hud or not _ray.is_colliding() or Game.fields.is_empty():
		_aim_ring.visible = false
		return
	var point: Vector3 = _ray.get_collision_point()
	var normal: Vector3 = _ray.get_collision_normal()
	_aim_ring.visible = true
	var r: float = Game.tool_radius
	var basis: Basis = Basis.IDENTITY
	if absf(normal.dot(Vector3.UP)) < 0.999:
		basis = Basis(Quaternion(Vector3.UP, normal.normalized()))
	_aim_ring.global_transform = Transform3D(basis.scaled(Vector3(r, 0.02, r)), point + normal * 0.02)
	var locked: bool = Game.aim_hint != ""
	var active: bool = Input.is_action_pressed("collect") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if locked:
		_aim_mat.albedo_color = Color(1.0, 0.35, 0.3, 0.5)
	elif Game.is_bag_full():
		_aim_mat.albedo_color = Color(1.0, 0.7, 0.2, 0.55)
	else:
		_aim_mat.albedo_color = Color(1, 1, 1, 0.75 if active else 0.4)


## Zeigt im HUD, welches Upgrade eine gesperrte Zone öffnet.
func _update_aim_hint() -> void:
	Game.aim_hint = ""
	if Game.ui_open or not _ray.is_colliding():
		return
	var upgrade: String = Game.locked_zone_at(_ray.get_collision_point())
	if upgrade != "":
		# Zone benennen, nicht nur das Upgrade: "Unter dem Teppichrand – öffnet ab 2,8 Mio. Krümeln"
		var zone_name: String = Game.zone_display_name(int(upgrade.substr(1)))
		if Game.gate_reached(upgrade):
			Game.aim_hint = tr("HUD_ZONE_LOCKED_SHOP") % [zone_name, Game.upgrade_name(upgrade)]
		else:
			Game.aim_hint = tr("HUD_ZONE_LOCKED_GATE") % [zone_name, NumberFormat.format(Game.gate_of(upgrade))]


# ---------------------------------------------------------------------------
# Rückmeldung: Krümel fliegen von der Sammelstelle Richtung Werkzeug
# ---------------------------------------------------------------------------

func _build_crumb_fx() -> void:
	_crumb_fx = CPUParticles3D.new()
	_crumb_fx.top_level = true   # Richtung in Weltkoordinaten, unabhängig von der Drehung der Figur
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.014
	mesh.height = 0.02
	mesh.radial_segments = 5
	mesh.rings = 2
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	_crumb_fx.mesh = mesh
	_crumb_fx.amount = 24
	_crumb_fx.lifetime = 0.3
	_crumb_fx.local_coords = false
	_crumb_fx.emitting = false
	_crumb_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_crumb_fx.emission_sphere_radius = 0.12
	_crumb_fx.spread = 25.0
	_crumb_fx.gravity = Vector3.ZERO
	_crumb_fx.scale_amount_min = 0.7
	_crumb_fx.scale_amount_max = 1.3
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	ramp.colors = PackedColorArray([Color(0.8, 0.62, 0.38), Color(0.93, 0.27, 0.27), Color(0.97, 0.78, 0.25), Color(0.25, 0.82, 0.8)])
	_crumb_fx.color_initial_ramp = ramp
	add_child(_crumb_fx)


func _show_crumb_fx(point: Vector3) -> void:
	_crumb_fx.global_position = point + Vector3(0, 0.03, 0)
	# Ziel: die Düse/Spitze des Werkzeugs vor der Kamera
	var cam: Node3D = _head.get_node_or_null("Camera3D")
	var nozzle: Vector3 = cam.global_transform * Vector3(0.22, -0.32, -0.7) if cam != null else _head.global_position
	var to_nozzle: Vector3 = nozzle - point
	var vacuum: bool = Game.tool_mode == "vacuum"
	_crumb_fx.direction = to_nozzle.normalized()
	_crumb_fx.spread = 12.0 if vacuum else 25.0
	_crumb_fx.initial_velocity_min = to_nozzle.length() / 0.3 * 0.85
	_crumb_fx.initial_velocity_max = to_nozzle.length() / 0.3 * 1.0
	_crumb_fx.emission_sphere_radius = clampf(Game.tool_radius * 0.6, 0.08, 0.6) if vacuum else 0.1
	var wanted: int = 40 if vacuum else 16
	if _crumb_fx.amount != wanted:   # Ändern startet den Emitter neu, also nur bei Werkzeugwechsel
		_crumb_fx.amount = wanted
	_fx_time = 0.15
	_crumb_fx.emitting = true


# ---------------------------------------------------------------------------
# Große Sauger: Luftwirbel (ab Laubsauger), Bildwackeln (ab Triebwerk),
# Schwarzes Loch zieht Krümel aus großer Entfernung an
# ---------------------------------------------------------------------------

func _build_wind_fx() -> void:
	_wind_fx = CPUParticles3D.new()
	_wind_fx.top_level = true
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.04, 0.22)
	_wind_mat = StandardMaterial3D.new()
	_wind_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wind_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wind_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_wind_mat.albedo_color = Color(1, 1, 1, 0.5)
	quad.material = _wind_mat
	_wind_fx.mesh = quad
	_wind_fx.amount = 60
	_wind_fx.lifetime = 0.7
	_wind_fx.emitting = false
	_wind_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_wind_fx.gravity = Vector3(0, 1.5, 0)
	_wind_fx.initial_velocity_min = 0.1
	_wind_fx.initial_velocity_max = 0.4
	_wind_fx.radial_accel_min = -9.0
	_wind_fx.radial_accel_max = -6.0
	_wind_fx.tangential_accel_min = 6.0
	_wind_fx.tangential_accel_max = 9.0
	_wind_fx.particle_flag_align_y = true
	add_child(_wind_fx)


func _update_big_vacuum_fx() -> void:
	var tier: int = Game.tool_tier
	var active: bool = Game.player_sucking and Game.tool_mode == "vacuum" and tier >= 8 and _ray.is_colliding()
	_wind_fx.emitting = active
	if active:
		var hole: bool = tier >= 11
		_wind_fx.global_position = _ray.get_collision_point() + Vector3(0, 0.05, 0)
		_wind_fx.emission_sphere_radius = 5.0 if hole else Game.tool_radius * 1.4
		_wind_fx.radial_accel_min = -22.0 if hole else -9.0
		_wind_fx.radial_accel_max = -16.0 if hole else -6.0
		_wind_mat.albedo_color = Color(0.45, 0.2, 0.7, 0.55) if hole else Color(1, 1, 1, 0.5)
	# Ab dem Triebwerk wackelt das Bild ein wenig
	var shake: float = 0.0
	if Game.player_sucking and Game.tool_mode == "vacuum":
		if tier >= 11:
			shake = 0.018
		elif tier >= 10:
			shake = 0.01
	if shake > 0.0:
		_camera.h_offset = randf_range(-shake, shake)
		_camera.v_offset = randf_range(-shake, shake)
	elif _camera.h_offset != 0.0 or _camera.v_offset != 0.0:
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0
