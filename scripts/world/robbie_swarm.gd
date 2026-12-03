extends Node3D
## Zeigt die gekauften Saugroboter (Upgrade H2) als fahrende Robbies auf dem Teppich.
## Rein optisch: Das Einsammeln der Helfer-Krümel rechnet "Game" aus.
## Robbies fahren geradeaus und drehen an den Teppichrändern zufällig ab.
## Ab und zu fährt einer unters Sofa, bleibt stecken und piept traurig. Mit E befreien = kleiner Bonus.

const ROBBIE_SCENE: PackedScene = preload("res://scenes/items/robbie.tscn")

@export var area_size: Vector2 = Vector2(17.4, 13.4)
@export var max_visible: int = 12
@export var speed: float = 0.35

const STUCK_DELAY: Vector2 = Vector2(150.0, 300.0)
const FREE_DISTANCE: float = 1.6

var _robbies: Array[Node3D] = []
var _directions: Array[float] = []
var _stuck_index: int = -1          # Robbie, der gerade zum Sofa fährt oder feststeckt
var _stuck_arrived: bool = false
var _stuck_timer: float = 0.0
var _beep_timer: float = 0.0
var _stuck_light: OmniLight3D


func _ready() -> void:
	add_to_group("robbie_swarm")
	Game.stats_changed.connect(_sync_count)
	_sync_count()
	_stuck_timer = randf_range(STUCK_DELAY.x, STUCK_DELAY.y)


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
	if _stuck_index >= _robbies.size():
		_stuck_index = -1


func _process(delta: float) -> void:
	var half: Vector2 = area_size * 0.5
	var mapping: float = 1.5 if Game.get_level("H3") > 0 else 1.0
	_update_stuck(delta)
	for i in _robbies.size():
		if i == _stuck_index:
			continue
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


# ---------------------------------------------------------------------------
# Robbie steckt unterm Sofa fest
# ---------------------------------------------------------------------------

## Für Tests: sofort einen Robbie losschicken.
func send_robbie_to_sofa() -> void:
	if _robbies.is_empty():
		return
	_stuck_index = randi() % _robbies.size()
	_stuck_arrived = false


func is_robbie_stuck() -> bool:
	return _stuck_index >= 0 and _stuck_arrived


func _update_stuck(delta: float) -> void:
	if _robbies.is_empty() or not Game.playing:
		Game.stuck_robbie_nearby = false
		return
	if _stuck_index < 0:
		_stuck_timer -= delta
		if _stuck_timer <= 0.0:
			_stuck_timer = randf_range(STUCK_DELAY.x, STUCK_DELAY.y)
			send_robbie_to_sofa()
		Game.stuck_robbie_nearby = false
		return
	var robbie: Node3D = _robbies[_stuck_index]
	var target: Vector3 = to_local(Vector3(0.6, 0.02, -9.75))   # vor dem Sofa, halb drunter
	if not _stuck_arrived:
		var to: Vector3 = target - robbie.position
		to.y = 0.0
		if to.length() < 0.05:
			_stuck_arrived = true
			_beep_timer = 0.0
			_attach_light(robbie)
		else:
			robbie.position += to.normalized() * minf(1.6 * delta, to.length())
			robbie.rotation.y = atan2(-to.x, -to.z)
		Game.stuck_robbie_nearby = false
		return
	# Steckt fest: wackelt, blinkt rot, piept alle 3 s traurig
	robbie.rotation.y += sin(Time.get_ticks_msec() * 0.02) * 0.02
	if _stuck_light != null:
		_stuck_light.visible = fmod(Time.get_ticks_msec() * 0.001, 0.8) < 0.4
	_beep_timer -= delta
	if _beep_timer <= 0.0:
		_beep_timer = 3.0
		Sfx.play(Sfx.BEEP, -18.0, 0.55)
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player != null:
		var p: Vector3 = player.global_position
		var r: Vector3 = robbie.global_position
		Game.stuck_robbie_nearby = Vector2(p.x - r.x, p.z - r.z).length() <= FREE_DISTANCE
	else:
		Game.stuck_robbie_nearby = false


## Spieler drückt E am feststeckenden Robbie.
func free_robbie() -> void:
	if not is_robbie_stuck():
		return
	var robbie: Node3D = _robbies[_stuck_index]
	robbie.position = Vector3(robbie.position.x, robbie.position.y, -area_size.y * 0.4)
	_directions[_stuck_index] = 0.0
	robbie.rotation.y = 0.0
	if _stuck_light != null:
		_stuck_light.queue_free()
		_stuck_light = null
	_stuck_index = -1
	_stuck_arrived = false
	Game.stuck_robbie_nearby = false
	var bonus: float = Game.free_stuck_robbie()
	Sfx.play(Sfx.BUY, -6.0, 1.3)
	Game.event_toast.emit(tr("ROBBIE_FREED_TITLE"), tr("ROBBIE_FREED") % NumberFormat.format(bonus))


func _attach_light(robbie: Node3D) -> void:
	_stuck_light = OmniLight3D.new()
	_stuck_light.light_color = Color(1.0, 0.15, 0.1)
	_stuck_light.omni_range = 0.8
	_stuck_light.light_energy = 2.0
	_stuck_light.position = Vector3(0, 0.2, 0)
	robbie.add_child(_stuck_light)
