extends Node3D
## Fund-Vitrine im Wohnzimmer: drei Wandbretter neben dem Fernseher.
## Jeder gefundene Gegenstand steht danach als kleines Modell auf einem Fach –
## man sieht den Fortschritt im Raum, ohne dass Funde vorher im Teppich zu sehen sind.

const FIND_SCENE_PATH: String = "res://scenes/items/finds/%s.tscn"
const SLOTS_PER_SHELF: int = 7
const SHELF_HEIGHTS: Array[float] = [1.0, 1.45, 1.9]
const SLOT_WIDTH: float = 0.58
const ITEM_SIZE: float = 0.34

var _slots: Dictionary = {}   # Fund-ID -> Node3D (Platz auf dem Brett)


func _ready() -> void:
	add_to_group("find_shelf")
	_build_shelves()
	Game.item_found.connect(func(_id: String, _value: float) -> void: _refresh())
	_refresh()


func _build_shelves() -> void:
	var wood: StandardMaterial3D = StandardMaterial3D.new()
	wood.albedo_color = Color(0.55, 0.36, 0.22)
	wood.roughness = 0.8
	var plate: StandardMaterial3D = StandardMaterial3D.new()
	plate.albedo_color = Color(0.9, 0.82, 0.62)
	var width: float = SLOT_WIDTH * SLOTS_PER_SHELF
	for row in SHELF_HEIGHTS.size():
		var board: MeshInstance3D = MeshInstance3D.new()
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3(width + 0.1, 0.04, 0.32)
		board.mesh = mesh
		board.material_override = wood
		board.position = Vector3(0, SHELF_HEIGHTS[row], 0)
		add_child(board)
		for k in SLOTS_PER_SHELF:
			var slot: Node3D = Node3D.new()
			slot.position = Vector3(-width * 0.5 + SLOT_WIDTH * (k + 0.5), SHELF_HEIGHTS[row] + 0.02, 0.02)
			add_child(slot)
			var index: int = row * SLOTS_PER_SHELF + k
			if index < Game.finds.size():
				_slots[String(Game.finds[index]["id"])] = slot
	# Schild "Fundstücke"
	var sign_mesh: MeshInstance3D = MeshInstance3D.new()
	var sm: BoxMesh = BoxMesh.new()
	sm.size = Vector3(1.0, 0.18, 0.02)
	sign_mesh.mesh = sm
	sign_mesh.material_override = plate
	sign_mesh.position = Vector3(0, SHELF_HEIGHTS[-1] + 0.45, -0.12)
	add_child(sign_mesh)
	var text: Label3D = Label3D.new()
	text.text = tr("SHELF_TITLE")
	text.font_size = 48
	text.pixel_size = 0.003
	text.modulate = Color(0.3, 0.2, 0.1)
	text.outline_size = 0
	text.position = sign_mesh.position + Vector3(0, 0, 0.015)
	add_child(text)


func _refresh() -> void:
	for id in _slots:
		var slot: Node3D = _slots[id]
		var found: bool = int(Game.found_items.get(id, 0)) > 0
		if found and slot.get_child_count() == 0:
			_place(id, slot)
		elif not found and slot.get_child_count() > 0:
			for c in slot.get_children():
				c.queue_free()


func _place(id: String, slot: Node3D) -> void:
	var path: String = FIND_SCENE_PATH % id
	if not ResourceLoader.exists(path):
		return
	var item: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	if item == null:
		return
	slot.add_child(item)
	# Auf Fachgröße bringen und auf das Brett stellen
	var box: AABB = _bounds(item)
	var biggest: float = maxf(box.size.x, maxf(box.size.y, box.size.z))
	var s: float = ITEM_SIZE / maxf(biggest, 0.01)
	item.scale = Vector3.ONE * s
	item.position = Vector3(-box.get_center().x * s, -box.position.y * s, -box.get_center().z * s)
	item.rotation.y = randf_range(-0.4, 0.4)


func _bounds(node: Node3D) -> AABB:
	var box: AABB = AABB()
	var first: bool = true
	for m in node.find_children("*", "VisualInstance3D", true, false):
		var vi: VisualInstance3D = m
		var rel: Transform3D = node.global_transform.affine_inverse() * vi.global_transform
		var b: AABB = rel * vi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box if not first else AABB(Vector3(-0.1, 0, -0.1), Vector3(0.2, 0.2, 0.2))


## Für Tests: wie viele Funde gerade auf den Brettern stehen.
func shown_count() -> int:
	var n: int = 0
	for id in _slots:
		if (_slots[id] as Node3D).get_child_count() > 0:
			n += 1
	return n
