extends Node3D
## Wurzel des Wohnzimmers: meldet dem Spiel, dass jetzt gespielt wird,
## und startet die Spielmusik.


func _ready() -> void:
	Game.playing = true
	Game.ui_open = false
	get_tree().paused = false
	Sfx.play_music("game")


func _exit_tree() -> void:
	Game.playing = false
