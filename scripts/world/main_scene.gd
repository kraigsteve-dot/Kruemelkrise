extends Node3D
## Wurzel des Wohnzimmers: meldet dem Spiel, dass jetzt gespielt wird,
## und startet die Spielmusik.


func _ready() -> void:
	Game.playing = true
	Game.ui_open = false
	get_tree().paused = false
	Sfx.play_music("game")
	add_child(load("res://scripts/world/dog.gd").new())
	# Fund-Vitrine an der Fernsehwand, rechts neben dem Fernseher
	var shelf: Node3D = load("res://scripts/world/find_shelf.gd").new()
	shelf.position = Vector3(7.0, 0.0, 10.78)
	shelf.rotation.y = PI
	add_child(shelf)
	add_child(Tutorial.new())
	add_child(PhoneMessages.new())
	add_child(FeedbackBox.new())
	if Game.dev_mode:
		add_child(DevPanel.new())


func _exit_tree() -> void:
	Game.playing = false
