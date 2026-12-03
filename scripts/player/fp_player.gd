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
var _fx_time: float = 0.0

@onready var _head: Node3D = $Head
@onready var _ray: RayCast3D = $Head/Camera3D/RayCast3D


func _ready() -> void:
	add_to_group("player")
	mouse_sensitivity *= Settings.mouse_sensitivity
	Settings.changed.connect(func() -> void: mouse_sensitivity = 0.0025 * Settings.mouse_sensitivity)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_build_crumb_fx()


func _unhandled_input(event: InputEvent) -> void:
	if Game.ui_open:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: InputEventMouseMotion = event
		rotate_y(-motion.relative.x * mouse_sensitivity)
		_head.rotate_x(-motion.relative.y * mouse_sensitivity)
		_head.rotation.x = clampf(_head.rotation.x, deg_to_rad(-85.0), deg_to_rad(85.0))
	elif event is InputEventMouseButton and event.is_pressed() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# Erster Klick nach Esc holt nur die Maus zurück, sammelt aber nicht.
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact"):
		if Game.ring_nearby:
			Game.collect_ring()
		elif Game.can_empty_here():
			Game.empty_bag()
	elif event.is_action_pressed("turbo"):
		Game.activate_turbo()
	elif event.is_action_pressed("espresso"):
		Game.activate_espresso()


func _physics_process(delta: float) -> void:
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
	if Game.ui_open or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_vacuum_accum = 0.0
		return
	_handle_collecting(delta)


func _handle_collecting(delta: float) -> void:
	if Game.tool_mode == "vacuum":
		if not Input.is_action_pressed("collect"):
			_vacuum_accum = 0.0
			return
		_vacuum_accum += Game.current_vacuum_rate() * delta
		var whole: int = int(_vacuum_accum)
		if whole <= 0:
			return
		_vacuum_accum -= whole
		_collect(whole)
	else:
		if Input.is_action_just_pressed("collect") and _click_timer <= 0.0:
			_click_timer = click_cooldown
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
		Game.player_collected.emit(taken)
		_show_crumb_fx(point)


## Zeigt im HUD, welches Upgrade eine gesperrte Zone öffnet.
func _update_aim_hint() -> void:
	Game.aim_hint = ""
	if Game.ui_open or not _ray.is_colliding():
		return
	var upgrade: String = Game.locked_zone_at(_ray.get_collision_point())
	if upgrade != "":
		Game.aim_hint = tr("HUD_ZONE_LOCKED") % Game.upgrade_name(upgrade)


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
