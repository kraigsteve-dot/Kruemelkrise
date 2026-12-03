extends Node3D
## Goldener Keks: Alle paar Minuten rollt ein glänzender Keks über den Teppich.
## Wer ihn innerhalb von 15 Sekunden einsaugt (darauf zielen und sammeln), bekommt
## 30 s doppeltes Geld oder eine Geldspritze. Kein Fundstück, nichts mit dem Ring.

const FIRST_DELAY: Vector2 = Vector2(120.0, 240.0)
const DELAY: Vector2 = Vector2(180.0, 360.0)
const LIFETIME: float = 15.0
const ROLL_SPEED: float = 0.7
const AREA: Vector2 = Vector2(8.0, 6.0)   # halbe Teppichgröße mit etwas Rand

var _timer: float = 0.0
var _alive: float = 0.0
var _cookie: Node3D
var _light: OmniLight3D
var _dir: Vector3 = Vector3.ZERO
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("golden_cookie")
	_rng.randomize()
	_timer = _rng.randf_range(FIRST_DELAY.x, FIRST_DELAY.y)
	_cookie = _build_cookie()
	add_child(_cookie)
	_cookie.hide()


func is_active() -> bool:
	return _cookie.visible


## Für Tests: sofort einen Keks rollen lassen.
func spawn_now(at: Vector3 = Vector3.INF) -> void:
	var pos: Vector3 = at
	if pos == Vector3.INF:
		pos = Vector3(_rng.randf_range(-AREA.x, AREA.x), 0.0, _rng.randf_range(-AREA.y, AREA.y))
	_cookie.position = Vector3(pos.x, 0.09, pos.z)
	_dir = Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU)
	_alive = LIFETIME
	_cookie.scale = Vector3.ZERO
	_cookie.show()
	_cookie.create_tween().tween_property(_cookie, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play(Sfx.SPARKLE, -10.0, 1.2)


func _process(delta: float) -> void:
	if not Game.playing or get_tree().paused:
		return
	if not _cookie.visible:
		_timer -= delta
		if _timer <= 0.0:
			_timer = _rng.randf_range(DELAY.x, DELAY.y)
			spawn_now()
		return

	_alive -= delta
	# Rollen, an den Teppichrändern abprallen
	var next: Vector3 = _cookie.position + _dir * ROLL_SPEED * delta
	if absf(next.x) > AREA.x:
		_dir.x = -_dir.x
	if absf(next.z) > AREA.y:
		_dir.z = -_dir.z
	_cookie.position += _dir * ROLL_SPEED * delta
	_cookie.rotation.y = atan2(_dir.x, _dir.z)
	var spinner: Node3D = _cookie.get_child(0)
	spinner.rotation.x += delta * ROLL_SPEED / 0.09
	_light.light_energy = 1.2 + 0.5 * sin(Time.get_ticks_msec() * 0.01)
	if _alive < 3.0:
		_cookie.visible = fmod(_alive, 0.3) > 0.12 or _alive <= 0.0   # blinkt kurz vor dem Verschwinden
	if _alive <= 0.0:
		_cookie.hide()
		return
	_check_collect()


func _check_collect() -> void:
	if not Game.player_sucking:
		return
	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var ray: RayCast3D = player.get_node_or_null("Head/Camera3D/RayCast3D")
	if ray == null or not ray.is_colliding():
		return
	var hit: Vector3 = ray.get_collision_point()
	var reach: float = 0.5 + Game.tool_radius
	if Vector2(hit.x - _cookie.position.x, hit.z - _cookie.position.z).length() <= reach:
		collect()


func collect() -> void:
	_cookie.hide()
	var reward: Dictionary = Game.collect_golden_cookie()
	Sfx.play(Sfx.SPARKLE, -4.0, 1.5)
	Sfx.play(Sfx.COINS, -6.0, 1.2)
	var text: String = tr(String(reward["key"]))
	if float(reward["value"]) > 0.0:
		text = text % NumberFormat.format(float(reward["value"]))
	Game.event_toast.emit(tr("COOKIE_TITLE"), text)


func _build_cookie() -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "GoldenCookie"
	var spinner: Node3D = Node3D.new()
	root.add_child(spinner)
	var dough: StandardMaterial3D = StandardMaterial3D.new()
	dough.albedo_color = Color(0.95, 0.72, 0.3)
	dough.metallic = 0.6
	dough.roughness = 0.35
	dough.emission_enabled = true
	dough.emission = Color(0.6, 0.42, 0.08)
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = 0.09
	disc.bottom_radius = 0.09
	disc.height = 0.03
	disc.radial_segments = 14
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = disc
	mi.material_override = dough
	mi.rotation.z = deg_to_rad(90)   # steht hochkant wie ein rollendes Rad
	spinner.add_child(mi)
	var chip: StandardMaterial3D = StandardMaterial3D.new()
	chip.albedo_color = Color(0.25, 0.13, 0.06)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	for i in 7:
		var c: SphereMesh = SphereMesh.new()
		c.radius = 0.012
		c.height = 0.02
		c.radial_segments = 5
		c.rings = 2
		var cm: MeshInstance3D = MeshInstance3D.new()
		cm.mesh = c
		cm.material_override = chip
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(0.0, 0.065)
		var side: float = 1.0 if i % 2 == 0 else -1.0
		cm.position = Vector3(side * 0.016, cos(a) * r, sin(a) * r)
		spinner.add_child(cm)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.85, 0.4)
	_light.omni_range = 1.5
	_light.light_energy = 1.4
	_light.position = Vector3(0, 0.15, 0)
	root.add_child(_light)
	return root
