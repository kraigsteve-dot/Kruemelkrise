extends Node
## Rendert jedes Werkzeug aus der Ich-Perspektive (prüft die Lage in der Hand).
## Aufruf: xvfb-run godot --rendering-driver opengl3 res://tests/tool_shots.tscn
## Bilder landen in user://tools/.

const OUT: String = "user://tools/"
const TOOLS: Array[String] = ["W1", "W2", "W3", "W4", "W4b", "W5", "W6", "W7", "W8", "W9", "W10"]


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	get_window().size = Vector2i(1280, 720)
	Game.new_game()
	Game.dev_mode = true
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	for id in TOOLS:
		Game.dev_tool_override = id
		Game._recompute()
		Game.stats_changed.emit()
		await _frames(12)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OUT + id + ".png")
		print("tool ", id)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
