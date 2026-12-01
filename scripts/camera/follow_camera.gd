extends Camera3D
## Kamera, die dem Ziel (z. B. dem Spieler) weich von schräg oben folgt.

@export var target_path: NodePath
@export var follow_offset: Vector3 = Vector3(0.0, 6.0, 8.0)
@export var smoothing: float = 5.0

var _target: Node3D


func _ready() -> void:
	_target = get_node_or_null(target_path) as Node3D
	if _target:
		global_position = _target.global_position + follow_offset
		look_at(_target.global_position, Vector3.UP)


func _physics_process(delta: float) -> void:
	if _target == null:
		return
	var desired := _target.global_position + follow_offset
	global_position = global_position.lerp(desired, clampf(smoothing * delta, 0.0, 1.0))
	look_at(_target.global_position, Vector3.UP)
