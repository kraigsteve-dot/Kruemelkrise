extends Node3D
## Zeigt das aktuelle Werkzeug in der Hand (Ich-Perspektive).
## Wechselt das Modell bei jedem neuen Werkzeug, wippt beim Laufen,
## vibriert beim Saugen, holt bei Handfeger/Schaufel Schwung und dreht
## markierte Teile (Gruppe "spin", z. B. Bürsten oder Turbinen).

const TOOL_SCENE_PATH: String = "res://scenes/items/tools/%s.tscn"

## Pro Werkzeug: [Position, Rotation in Grad, Skalierung] relativ zur Hand.
const TOOL_OFFSETS: Dictionary = {
	"W1": [Vector3(0, 0, 0), Vector3(-15, 0, 0), 1.0],
	"W2": [Vector3(0, 0, 0), Vector3(-15, 0, 0), 1.0],
	"W3": [Vector3(0, 0, 0), Vector3(-8, 0, 0), 1.0],
	"W4": [Vector3(0.06, 0.19, -0.34), Vector3(-10, -25, 14), 0.62],
	"W4b": [Vector3(0.03, 0.09, -0.3), Vector3(0, -15, 0), 1.2],
	"W5": [Vector3(0.06, 0.19, -0.34), Vector3(-10, -25, 14), 0.62],
	"W6": [Vector3(0.06, 0.19, -0.34), Vector3(-10, -25, 14), 0.58],
	"W7": [Vector3(0.02, 0.03, -0.33), Vector3(0, 0, 0), 0.75],
	"W8": [Vector3(0.12, 0.0, -0.45), Vector3(0, -20, 0), 0.5],
	"W9": [Vector3(0.22, -0.04, -0.5), Vector3(0, -15, 0), 0.45],
	"W10": [Vector3(0.0, 0.05, -0.1), Vector3(0, 0, 0), 1.0],
}

@export var bob_amount: float = 0.02
@export var bob_speed: float = 9.0
@export var spin_speed: float = 18.0

var _current_id: String = ""
var _model: Node3D = null
var _spinners: Array[Node3D] = []
var _base_position: Vector3
var _bob_time: float = 0.0
var _swing: float = 0.0

@onready var _player: CharacterBody3D = owner as CharacterBody3D


func _ready() -> void:
	_base_position = position
	Game.stats_changed.connect(_refresh_tool)
	Game.player_collected.connect(_on_collected)
	_refresh_tool()


func _refresh_tool() -> void:
	var id: String = Game.tool_id
	if id == _current_id:
		return
	_current_id = id
	if _model != null:
		_model.queue_free()
		_model = null
	_spinners.clear()
	var path: String = TOOL_SCENE_PATH % id.to_lower()
	if id == "W0" or not ResourceLoader.exists(path):
		return
	var scene: PackedScene = load(path)
	_model = scene.instantiate()
	add_child(_model)
	if TOOL_OFFSETS.has(id):
		var o: Array = TOOL_OFFSETS[id]
		var rot_deg: Vector3 = o[1]
		_model.position = o[0]
		_model.rotation_degrees = rot_deg
		_model.scale = Vector3.ONE * float(o[2])
	# Werkzeug soll keine Schatten auf die Kamera werfen.
	for node in _model.find_children("*", "GeometryInstance3D", true, false):
		var geo: GeometryInstance3D = node
		geo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for node in _model.find_children("*", "Node3D", true, false):
		if node.is_in_group("spin"):
			_spinners.append(node)


func _on_collected(_amount: int) -> void:
	if Game.tool_mode == "click":
		_swing = 1.0


func _process(delta: float) -> void:
	if _model == null:
		return
	var sucking: bool = (
		Game.tool_mode == "vacuum"
		and not Game.ui_open
		and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		and Input.is_action_pressed("collect")
	)

	# Wippen beim Laufen
	var speed: float = 0.0
	if _player != null:
		speed = Vector2(_player.velocity.x, _player.velocity.z).length()
	if speed > 0.1:
		_bob_time += delta * bob_speed
	var bob: Vector3 = Vector3(cos(_bob_time * 0.5) * bob_amount, absf(sin(_bob_time)) * bob_amount, 0.0) * clampf(speed / 3.0, 0.0, 1.0)

	# Vibrieren beim Saugen (stärker im Turbo)
	var shake: Vector3 = Vector3.ZERO
	if sucking:
		var strength: float = 0.004 * (3.0 if Game.turbo_time_left > 0.0 else 1.0)
		shake = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * strength

	# Schwung bei Handfeger/Schaufel
	_swing = move_toward(_swing, 0.0, delta * 6.0)
	position = _base_position + bob + shake + Vector3(0, -0.04, -0.06) * sin(_swing * PI)
	rotation_degrees.x = -25.0 * sin(_swing * PI)

	# Drehende Teile
	if sucking:
		for spinner in _spinners:
			var axis: Vector3 = spinner.get_meta("spin_axis", Vector3.UP)
			spinner.rotate_object_local(axis.normalized(), spin_speed * delta)
