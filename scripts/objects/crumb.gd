@tool
extends Area3D
## Ein einzelner bunter Krümel.
## Die Farbe kommt über ein Material aus res://assets/materials/.
## @tool sorgt dafür, dass die Farbe auch im Editor sichtbar ist.

@export var crumb_material: Material:
	set(value):
		crumb_material = value
		_apply_look()

## Verformt nur das sichtbare Modell, damit jeder Krümel anders aussieht.
## (Die Kollisionsform bleibt unverzerrt – Physik mag keine ungleichmäßige Skalierung.)
@export var mesh_scale: Vector3 = Vector3.ONE:
	set(value):
		mesh_scale = value
		_apply_look()

@export var spin_speed: float = 0.8
@export var bob_height: float = 0.05
@export var bob_speed: float = 2.0

var _time: float = 0.0
var _base_y: float = 0.0

@onready var _mesh: MeshInstance3D = $Mesh


func _ready() -> void:
	_apply_look()
	_base_y = _mesh.position.y
	# Zufälliger Start, damit nicht alle Krümel synchron wippen.
	_time = randf() * TAU


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	rotate_y(spin_speed * delta)
	_mesh.position.y = _base_y + sin(_time * bob_speed) * bob_height


func _apply_look() -> void:
	var mesh := get_node_or_null("Mesh") as MeshInstance3D
	if mesh:
		mesh.material_override = crumb_material
		mesh.scale = mesh_scale
