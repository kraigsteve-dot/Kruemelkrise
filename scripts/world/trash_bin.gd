extends Area3D
## Mülleimer: In der Nähe kann der Spieler mit E den Beutel ausleeren.
## Der erste Mülleimer rückt mit "Mülleimer rückt näher" (B3) an eine zweite Position.
## Der zweite Mülleimer erscheint erst mit "Mülleimer-Filiale" (B4).

## Upgrade, das diesen Mülleimer freischaltet (leer = immer da).
@export var required_upgrade: String = ""
## Upgrade, das den Mülleimer an `closer_position` verschiebt (leer = nie).
@export var move_upgrade: String = ""
@export var closer_position: Vector3 = Vector3.ZERO

var _player_inside: bool = false


func _ready() -> void:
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
