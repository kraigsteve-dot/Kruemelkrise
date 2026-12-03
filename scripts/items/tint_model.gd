extends Node3D
## Färbt ein eingebundenes Modell (z. B. Kenney-Lego-Stein) einheitlich ein.

@export var color: Color = Color(0.85, 0.12, 0.1)
@export var roughness: float = 0.45


func _ready() -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	for node in find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = mat
