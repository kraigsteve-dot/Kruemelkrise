extends Node3D
## Zeigt die gekauften Saugroboter (Upgrade H2) als fahrende Robbies auf dem Teppich.
## Rein optisch: Das Einsammeln der Helfer-Krümel rechnet "Game" aus.
## Robbies fahren geradeaus und drehen an den Teppichrändern zufällig ab.

const ROBBIE_SCENE: PackedScene = preload("res://scenes/items/robbie.tscn")

@export var area_size: Vector2 = Vector2(17.4, 13.4)
@export var max_visible: int = 12
@export var speed: float = 0.35

var _robbies: Array[Node3D] = []
var _directions: Array[float] = []


func _ready() -> void:
	Game.stats_changed.connect(_sync_count)
	_sync_count()


func _sync_count() -> void:
	var wanted: int = mini(Game.get_level("H2"), max_visible)
	while _robbies.size() < wanted:
		var robbie: Node3D = ROBBIE_SCENE.instantiate()
		add_child(robbie)
		robbie.position = Vector3(randf_range(-area_size.x, area_size.x) * 0.4, 0.0, randf_range(-area_size.y, area_size.y) * 0.4)
		var dir: float = randf() * TAU
		robbie.rotation.y = dir
		_robbies.append(robbie)
		_directions.append(dir)
	while _robbies.size() > wanted:
		_robbies.pop_back().queue_free()
		_directions.pop_back()


func _process(delta: float) -> void:
	var half: Vector2 = area_size * 0.5
	var mapping: float = 1.5 if Game.get_level("H3") > 0 else 1.0
	for i in _robbies.size():
		var robbie: Node3D = _robbies[i]
		var dir: float = _directions[i]
		var forward: Vector3 = Vector3(-sin(dir), 0.0, -cos(dir))
		var next: Vector3 = robbie.position + forward * speed * mapping * delta
		if absf(next.x) > half.x or absf(next.z) > half.y:
			# Am Rand: umdrehen und etwas zufällig abweichen.
			dir += PI + randf_range(-0.8, 0.8)
			_directions[i] = dir
			robbie.rotation.y = dir
			continue
		robbie.position = next
		for spinner in robbie.find_children("*", "Node3D", true, false):
			if spinner.is_in_group("spin"):
				spinner.rotate_y(10.0 * delta)
