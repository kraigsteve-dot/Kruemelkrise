extends CharacterBody3D
## Einfache Spielfigur.
## Bewegung mit WASD oder Pfeiltasten, Schwerkraft, dreht sich in Laufrichtung.
## Noch keine Spielmechaniken (kein Springen, kein Einsammeln).

@export var move_speed: float = 5.0
@export var acceleration: float = 20.0
@export var turn_speed: float = 10.0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var _body: Node3D = $Body


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input_dir.x, 0.0, input_dir.y)
	var target_velocity := direction * move_speed

	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)

	if direction.length_squared() > 0.001:
		var target_angle := atan2(-direction.x, -direction.z)
		_body.rotation.y = lerp_angle(_body.rotation.y, target_angle, turn_speed * delta)

	move_and_slide()
