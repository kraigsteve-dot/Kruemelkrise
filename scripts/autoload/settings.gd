extends Node
## Einstellungen (Autoload "Settings"): Lautstärken, Maus, Vollbild.
## Liegt getrennt vom Spielstand in user://settings.cfg, damit "Neues Spiel"
## die Einstellungen nicht löscht.

signal changed

const PATH: String = "user://settings.cfg"

var music_volume: float = 0.6       # 0–1
var sfx_volume: float = 0.8         # 0–1
var mouse_sensitivity: float = 1.0  # Faktor 0,3–3
var fullscreen: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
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
	apply()
	save()


func save() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("input", "mouse", mouse_sensitivity)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.save(PATH)


func _load() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	music_volume = clampf(float(cfg.get_value("audio", "music", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	mouse_sensitivity = clampf(float(cfg.get_value("input", "mouse", mouse_sensitivity)), 0.3, 3.0)
	fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))


func _set_bus(bus_name: String, volume: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, volume <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.001)))
