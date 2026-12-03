extends Node
## Einstellungen (Autoload "Settings"): Lautstärken, Maus, Sichtfeld, Vollbild, Tastenbelegung.
## Liegt getrennt vom Spielstand in user://settings.cfg, damit "Neues Spiel"
## die Einstellungen nicht löscht.

signal changed

const PATH: String = "user://settings.cfg"

var music_volume: float = 0.6       # 0–1
var sfx_volume: float = 0.8         # 0–1
var mouse_sensitivity: float = 1.0  # Faktor 0,3–3
var fullscreen: bool = false
var crumb_detail: int = 1           # 0 = niedrig, 1 = mittel, 2 = hoch
var fov: float = 75.0               # Sichtfeld in Grad
var invert_y: bool = false
var bindings: Dictionary = {}       # Aktion -> "key:<physical_keycode>" oder "mouse:<button>" (nur geänderte)

## Aktionen, die man in den Optionen neu belegen kann (Reihenfolge = Anzeige).
const REBINDABLE: Array[String] = ["move_forward", "move_back", "move_left", "move_right", "collect", "interact", "toggle_shop", "turbo", "espresso"]

const CRUMB_DETAIL_FACTORS: Array[float] = [1.0, 2.5, 5.0]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	_apply_bindings()
	apply()


func apply() -> void:
	_set_bus("Music", music_volume)
	_set_bus("SFX", sfx_volume)
	if not DisplayServer.get_name().begins_with("headless"):
		var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
	changed.emit()


func set_value(key: String, value: Variant) -> void:
	match key:
		"music_volume":
			music_volume = clampf(float(value), 0.0, 1.0)
		"sfx_volume":
			sfx_volume = clampf(float(value), 0.0, 1.0)
		"mouse_sensitivity":
			mouse_sensitivity = clampf(float(value), 0.3, 3.0)
		"fullscreen":
			fullscreen = bool(value)
		"crumb_detail":
			crumb_detail = clampi(int(round(float(value))), 0, 2)
		"fov":
			fov = clampf(float(value), 60.0, 100.0)
		"invert_y":
			invert_y = bool(value)
	apply()
	save()


## Faktor für sichtbare Krümel pro Feld (Teppich: 24 / 60 / 120).
func crumb_detail_factor() -> float:
	return CRUMB_DETAIL_FACTORS[crumb_detail]


func save() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("input", "mouse", mouse_sensitivity)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "crumb_detail", crumb_detail)
	cfg.set_value("video", "fov", fov)
	cfg.set_value("input", "invert_y", invert_y)
	for action in bindings:
		cfg.set_value("keys", action, bindings[action])
	cfg.save(PATH)


func _load() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	music_volume = clampf(float(cfg.get_value("audio", "music", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	mouse_sensitivity = clampf(float(cfg.get_value("input", "mouse", mouse_sensitivity)), 0.3, 3.0)
	fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))
	crumb_detail = clampi(int(cfg.get_value("video", "crumb_detail", crumb_detail)), 0, 2)
	fov = clampf(float(cfg.get_value("video", "fov", fov)), 60.0, 100.0)
	invert_y = bool(cfg.get_value("input", "invert_y", invert_y))
	if cfg.has_section("keys"):
		for action in cfg.get_section_keys("keys"):
			if REBINDABLE.has(action):
				bindings[action] = String(cfg.get_value("keys", action))


func _set_bus(bus_name: String, volume: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, volume <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.001)))


# ---------------------------------------------------------------------------
# Tastenbelegung
# ---------------------------------------------------------------------------

## Belegt die erste Taste einer Aktion neu (weitere, z. B. Pfeiltasten, bleiben).
func rebind(action: String, event: InputEvent) -> void:
	var code: String = event_to_code(event)
	if code == "" or not REBINDABLE.has(action):
		return
	bindings[action] = code
	_apply_binding(action, code)
	save()
	changed.emit()


func reset_bindings() -> void:
	bindings.clear()
	InputMap.load_from_project_settings()
	save()
	changed.emit()


func _apply_bindings() -> void:
	for action in bindings:
		_apply_binding(action, String(bindings[action]))


func _apply_binding(action: String, code: String) -> void:
	var event: InputEvent = code_to_event(code)
	if event == null or not InputMap.has_action(action):
		return
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)
	for i in range(1, events.size()):
		InputMap.action_add_event(action, events[i])


static func event_to_code(event: InputEvent) -> String:
	if event is InputEventKey:
		var k: InputEventKey = event
		var code: int = k.physical_keycode if k.physical_keycode != 0 else k.keycode
		return "key:%d" % code
	if event is InputEventMouseButton:
		return "mouse:%d" % (event as InputEventMouseButton).button_index
	return ""


static func code_to_event(code: String) -> InputEvent:
	var parts: PackedStringArray = code.split(":")
	if parts.size() != 2:
		return null
	if parts[0] == "key":
		var k: InputEventKey = InputEventKey.new()
		k.physical_keycode = int(parts[1]) as Key
		return k
	if parts[0] == "mouse":
		var m: InputEventMouseButton = InputEventMouseButton.new()
		m.button_index = int(parts[1]) as MouseButton
		return m
	return null


## Anzeigename der ersten Taste einer Aktion (z. B. "W", "Linke Maustaste").
static func action_label(action: String) -> String:
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	if events.is_empty():
		return "–"
	var e: InputEvent = events[0]
	if e is InputEventKey:
		var k: InputEventKey = e
		var code: int = k.physical_keycode if k.physical_keycode != 0 else k.keycode
		return OS.get_keycode_string(code)
	if e is InputEventMouseButton:
		match (e as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				return TranslationServer.translate("KEY_MOUSE_LEFT")
			MOUSE_BUTTON_RIGHT:
				return TranslationServer.translate("KEY_MOUSE_RIGHT")
			MOUSE_BUTTON_MIDDLE:
				return TranslationServer.translate("KEY_MOUSE_MIDDLE")
		return "Mouse %d" % (e as InputEventMouseButton).button_index
	return "?"
