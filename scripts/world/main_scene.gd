extends Node3D
## Wurzel des Wohnzimmers: meldet dem Spiel, dass jetzt gespielt wird,
## und startet die Spielmusik.


func _ready() -> void:
	Game.playing = true
	Game.ui_open = false
	get_tree().paused = false
	Sfx.play_music("game")
	add_child(load("res://scripts/world/dog.gd").new())
	if Game.dev_mode:
		add_child(DevPanel.new())


func _exit_tree() -> void:
	Game.playing = false
