extends Area3D
## Mülleimer: In der Nähe kann der Spieler mit E den Beutel ausleeren.
## Der erste Mülleimer rückt mit "Mülleimer rückt näher" (B3) an eine zweite Position.
## Der zweite Mülleimer erscheint erst mit "Mülleimer-Filiale" (B4).

## Upgrade, das diesen Mülleimer freischaltet (leer = immer da).
@export var required_upgrade: String = ""
## Upgrade, das den Mülleimer an `closer_position` verschiebt (leer = nie).
@export var move_upgrade: String = ""
@export var closer_position: Vector3 = Vector3.ZERO

const BASE_RANGE: float = 1.2

var _player_inside: bool = false


func _ready() -> void:
	add_to_group("trash_bin")
	Game.bag_emptied.connect(_on_bag_emptied)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	Game.stats_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var active: bool = required_upgrade == "" or Game.get_level(required_upgrade) > 0
	visible = active
	set_deferred("monitoring", active)
	if not active and _player_inside:
		_set_inside(false)
	if move_upgrade != "" and Game.get_level(move_upgrade) > 0:
		position = closer_position
	# Wurfarm (B5): größere Reichweite
	var range_shape: CollisionShape3D = get_node_or_null("Range")
	if range_shape != null and range_shape.shape is SphereShape3D:
		var sphere: SphereShape3D = range_shape.shape
		sphere.radius = BASE_RANGE * Game.bin_reach_mult


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_set_inside(true)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		_set_inside(false)


func _set_inside(inside: bool) -> void:
	if inside == _player_inside:
		return
	_player_inside = inside
	Game.near_bins += 1 if inside else -1
	Game.near_bins = maxi(0, Game.near_bins)


func _exit_tree() -> void:
	if _player_inside:
		_set_inside(false)


## Beim Ausleeren an diesem Mülleimer: Deckel klappt auf, Münzen sprudeln heraus.
func _on_bag_emptied(earned: float) -> void:
	if not _player_inside or earned <= 0.0:
		return
	var lid: Node3D = get_node_or_null("Body/LidMesh")
	if lid != null:
		var t: Tween = lid.create_tween()
		t.tween_property(lid, "rotation:x", deg_to_rad(-70), 0.12).set_ease(Tween.EASE_OUT)
		t.tween_property(lid, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var coins: CPUParticles3D = CPUParticles3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.035
	mesh.bottom_radius = 0.035
	mesh.height = 0.008
	mesh.radial_segments = 10
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.8, 0.25)
	mat.metallic = 0.8
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = Color(0.4, 0.3, 0.05)
	mesh.material = mat
	coins.mesh = mesh
	coins.amount = clampi(6 + int(log(earned + 1.0) * 2.0), 8, 30)
	coins.lifetime = 1.0
	coins.one_shot = true
	coins.explosiveness = 0.85
	coins.direction = Vector3(0, 1, 0)
	coins.spread = 30.0
	coins.initial_velocity_min = 2.2
	coins.initial_velocity_max = 3.5
	coins.gravity = Vector3(0, -7.0, 0)
	coins.angular_velocity_min = -540.0
	coins.angular_velocity_max = 540.0
	coins.position = Vector3(0, 0.75, 0)
	add_child(coins)
	coins.emitting = true
	get_tree().create_timer(1.6).timeout.connect(coins.queue_free)
