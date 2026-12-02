extends Node3D
## Der Verlobungsring, sobald er freigesaugt ist: dreht sich, glitzert,
## schickt einen Lichtstrahl zur Decke (falls er oben auf dem Regal liegt)
## und meldet dem Spiel, wenn die Spielfigur nah genug zum Aufheben ist.

const PICKUP_DISTANCE: float = 1.3

var _spin: Node3D
var _light: OmniLight3D
var _time: float = 0.0


func _ready() -> void:
	add_to_group("ring")
	_spin = build_ring_model()
	add_child(_spin)

	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.92, 0.6)
	_light.omni_range = 1.4
	_light.light_energy = 1.6
	add_child(_light)

	# Lichtsäule: sieht man auch, wenn der Ring außer Sichtweite liegt.
	var beam_mesh: CylinderMesh = CylinderMesh.new()
	beam_mesh.top_radius = 0.06
	beam_mesh.bottom_radius = 0.06
	beam_mesh.height = 3.0
	beam_mesh.radial_segments = 8
	var beam_mat: StandardMaterial3D = StandardMaterial3D.new()
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.albedo_color = Color(1.0, 0.95, 0.6, 0.25)
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var beam: MeshInstance3D = MeshInstance3D.new()
	beam.mesh = beam_mesh
	beam.material_override = beam_mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = Vector3(0, 1.5, 0)
	add_child(beam)


func _exit_tree() -> void:
	Game.ring_nearby = false


func _process(delta: float) -> void:
	_time += delta
	_spin.rotation.y += delta * 1.8
	_spin.position.y = 0.03 * sin(_time * 2.5)
	_light.light_energy = 1.3 + 0.6 * sin(_time * 7.0)

	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null or Game.ring_state != "visible":
		Game.ring_nearby = false
		return
	var flat: Vector2 = Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z)
	Game.ring_nearby = flat.length() <= PICKUP_DISTANCE


## Ringmodell aus Grundformen (auch für die Antrags-Szene).
static func build_ring_model() -> Node3D:
	var root: Node3D = Node3D.new()
	var gold: StandardMaterial3D = StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.78, 0.25)
	gold.metallic = 1.0
	gold.roughness = 0.25
	gold.emission_enabled = true
	gold.emission = Color(0.4, 0.28, 0.05)

	var band: TorusMesh = TorusMesh.new()
	band.inner_radius = 0.045
	band.outer_radius = 0.06
	band.rings = 16
	band.ring_segments = 6
	var band_mi: MeshInstance3D = MeshInstance3D.new()
	band_mi.mesh = band
	band_mi.material_override = gold
	band_mi.rotation = Vector3(deg_to_rad(90), 0, 0)   # steht aufrecht
	root.add_child(band_mi)

	var gem_mat: StandardMaterial3D = StandardMaterial3D.new()
	gem_mat.albedo_color = Color(0.75, 0.95, 1.0)
	gem_mat.metallic = 0.3
	gem_mat.roughness = 0.05
	gem_mat.emission_enabled = true
	gem_mat.emission = Color(0.5, 0.75, 0.9)
	var gem: SphereMesh = SphereMesh.new()   # grob = Diamant-Facetten
	gem.radius = 0.022
	gem.height = 0.04
	gem.radial_segments = 6
	gem.rings = 2
	var gem_mi: MeshInstance3D = MeshInstance3D.new()
	gem_mi.mesh = gem
	gem_mi.material_override = gem_mat
	gem_mi.position = Vector3(0, 0.072, 0)
	root.add_child(gem_mi)
	return root
