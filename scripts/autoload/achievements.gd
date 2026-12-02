extends Node
## Erfolge (Autoload "Achievements").
## Datengetrieben aus res://data/achievements.json. Prüft regelmäßig die Zähler
## von "Game" und meldet neu freigeschaltete Erfolge. Gespeichert wird über Game.

signal unlocked(id: String)

const DATA_PATH: String = "res://data/achievements.json"
const CHECK_INTERVAL: float = 0.5

var achievements: Array = []
var _timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var file: FileAccess = FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("Erfolge konnten nicht geladen werden: %s" % DATA_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		var data: Dictionary = parsed
		achievements = data.get("achievements", [])
	# Bereits erreichte Erfolge still nachtragen (z. B. nach einem Update).
	_check(false)


func _process(delta: float) -> void:
	_timer += delta
	if _timer < CHECK_INTERVAL:
		return
	_timer = 0.0
	_check(true)


func _check(announce: bool) -> void:
	for a in achievements:
		var id: String = String(a["id"])
		if Game.unlocked_achievements.has(id):
			continue
		var value: float = Game.get_stat(String(a["stat"]), a.get("key"))
		if value >= float(a["threshold"]):
			Game.unlocked_achievements[id] = true
			if announce:
				unlocked.emit(id)


func is_unlocked(id: String) -> bool:
	return Game.unlocked_achievements.has(id)


func unlocked_count() -> int:
	return Game.unlocked_achievements.size()


func total_count() -> int:
	return achievements.size()


func display_name(id: String) -> String:
	return tr("ACH_%s_NAME" % id)


func description(id: String) -> String:
	return tr("ACH_%s_DESC" % id)
