extends CharacterBody3D
## Spielfigur in Ich-Perspektive.
## WASD/Pfeiltasten laufen, Maus umsehen, Linksklick sammeln,
## E ausleeren/Ring aufheben, T Turbo, Q Espresso. Esc öffnet das Pausenmenü.

@export var base_speed: float = 3.0
@export var acceleration: float = 14.0
@export var mouse_sensitivity: float = 0.0025
@export var click_cooldown: float = 0.1
## Größe, auf die ein Fundstück beim Aufpoppen skaliert wird (Meter).
@export var find_display_size: float = 0.14

const FIND_SCENE_PATH: String = "res://scenes/items/finds/%s.tscn"

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _click_timer: float = 0.0
var _vacuum_accum: float = 0.0
var _last_collect_point: Vector3 = Vector3.ZERO

@onready var _head: Node3D = $Head
@onready var _ray: RayCast3D = $Head/Camera3D/RayCast3D


func _ready() -> void:
	add_to_group("player")
	mouse_sensitivity *= Settings.mouse_sensitivity
	Settings.changed.connect(func() -> void: mouse_sensitivity = 0.0025 * Settings.mouse_sensitivity)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Game.item_found.connect(_on_item_found)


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


## Zeigt im HUD, welches Upgrade eine gesperrte Zone öffnet.
func _update_aim_hint() -> void:
	Game.aim_hint = ""
	if Game.ui_open or not _ray.is_colliding():
		return
	var upgrade: String = Game.locked_zone_at(_ray.get_collision_point())
	if upgrade != "":
		Game.aim_hint = tr("HUD_ZONE_LOCKED") % Game.upgrade_name(upgrade)


# ---------------------------------------------------------------------------
# Fundstücke poppen dort auf, wo gerade gesammelt wurde
# ---------------------------------------------------------------------------

func _on_item_found(id: String, _value: float) -> void:
	var path: String = FIND_SCENE_PATH % id
	if not ResourceLoader.exists(path):
		return
	var scene: PackedScene = load(path)
	var item: Node3D = scene.instantiate()
	get_tree().current_scene.add_child(item)
	item.global_position = _last_collect_point + Vector3(0.0, 0.03, 0.0)
	var target: float = find_display_size / maxf(_model_size(item), 0.001)
	item.scale = Vector3.ONE * target * 0.2

	var tween: Tween = item.create_tween()
	tween.tween_property(item, "scale", Vector3.ONE * target, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(item, "global_position", item.global_position + Vector3(0.0, 0.45, 0.0), 0.5).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(item, "rotation:y", TAU * 1.5, 1.2)
	tween.tween_interval(0.6)
	tween.tween_property(item, "scale", Vector3.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(item.queue_free)


## Größte Ausdehnung eines Modells (bei Skalierung 1).
func _model_size(root: Node3D) -> float:
	var total: AABB = AABB()
	var first: bool = true
	var inv: Transform3D = root.global_transform.affine_inverse()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh == null:
			continue
		var box: AABB = (inv * mi.global_transform) * mi.mesh.get_aabb()
		if first:
			total = box
			first = false
		else:
			total = total.merge(box)
	return maxf(total.size.x, maxf(total.size.y, total.size.z))
