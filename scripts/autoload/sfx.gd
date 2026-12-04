extends Node
## Soundeffekte (Autoload "Sfx").
## Hört auf die Signale von "Game" und spielt passende Sounds.
## Alle Sounds sind selbst erzeugt (assets/audio/, siehe assets/CREDITS.md).

const PICKUPS: Array[AudioStream] = [
	preload("res://assets/audio/pickup_1.ogg"),
	preload("res://assets/audio/pickup_2.ogg"),
	preload("res://assets/audio/pickup_3.ogg"),
]
const SWEEP: AudioStream = preload("res://assets/audio/sweep.ogg")
const COINS: AudioStream = preload("res://assets/audio/coins.ogg")
const BUY: AudioStream = preload("res://assets/audio/kenney/buy.ogg")   # Kenney Interface Sounds (CC0)
const ACHIEVEMENT: AudioStream = preload("res://assets/audio/kenney/achievement.ogg")
const SHOP_OPEN: AudioStream = preload("res://assets/audio/kenney/shop_open.ogg")
const SHOP_CLOSE: AudioStream = preload("res://assets/audio/kenney/shop_close.ogg")
const BAG_FULL: AudioStream = preload("res://assets/audio/bag_full.ogg")
const TURBO: AudioStream = preload("res://assets/audio/turbo.ogg")
const ESPRESSO: AudioStream = preload("res://assets/audio/espresso.ogg")
const DOORBELL: AudioStream = preload("res://assets/audio/doorbell.ogg")
const UI_CLICK: AudioStream = preload("res://assets/audio/kenney/ui_click.ogg")
const SPARKLE: AudioStream = preload("res://assets/audio/sparkle.ogg")
const BEEP: AudioStream = preload("res://assets/audio/beep.ogg")
const PLOPP: AudioStream = preload("res://assets/audio/plopp.ogg")
const MEOW: AudioStream = preload("res://assets/audio/meow.ogg")
const PHONE: AudioStream = preload("res://assets/audio/phone.ogg")

const MUSIC_FADE: float = 1.2
const MUSIC_DB: float = -6.0

const POOL_SIZE: int = 8
const VACUUM_VOLUME_DB: float = -8.0
const SILENT_DB: float = -60.0

## Eigener Klang je Werkzeug (Stufe -> [Datei, Lautstärke-Ausgleich in dB, Grundtonhöhe]).
## Erzeugt mit tools/assetgen/vacuum_sounds.py.
const VACUUM_SOUNDS: Dictionary = {
	3: ["vac_handheld", 0.0, 1.0],
	4: ["vac_upright", 1.0, 1.0],
	5: ["vac_upright", 1.0, 0.9],
	6: ["vac_cyclone", 0.5, 1.0],
	7: ["vac_cyclone", 0.5, 0.88],
	8: ["vac_leafblower", 1.5, 1.0],
	9: ["vac_leafblower", 1.5, 0.85],
	10: ["vac_jet", -1.0, 1.0],
	11: ["vac_blackhole", -2.0, 1.0],
}
var _vacuum_streams: Dictionary = {}
var _vacuum_gain_db: float = 0.0
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _vacuum: AudioStreamPlayer
var _vacuum_level: float = 0.0   # 0 = aus, 1 = voll an (für weiches Ein-/Ausblenden)
var _pickup_cooldown: float = 0.0
var _vacuum_base_pitch: float = 1.0
var _music: AudioStreamPlayer
var _music_name: String = ""
var _music_tween: Tween
var _tracks: Dictionary = {
	"menu": preload("res://assets/audio/music_menu.ogg"),
	"game": preload("res://assets/audio/music_game.ogg"),
	"proposal": preload("res://assets/audio/music_proposal.ogg"),
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		_pool.append(player)

	for entry in VACUUM_SOUNDS.values():
		var file: String = String(entry[0])
		if not _vacuum_streams.has(file):
			var st: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % file)
			st.loop = true
			_vacuum_streams[file] = st
	_vacuum = AudioStreamPlayer.new()
	_vacuum.volume_db = SILENT_DB
	_vacuum.bus = &"SFX"
	add_child(_vacuum)

	for key in _tracks:
		var track: AudioStreamOggVorbis = _tracks[key]
		track.loop = true
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	_music.volume_db = SILENT_DB
	add_child(_music)
	Game.ring_revealed.connect(func(_pos: Vector3) -> void: play(SPARKLE, -2.0))

	Game.player_collected.connect(_on_player_collected)
	Game.bag_emptied.connect(func(_earned: float) -> void:
		play(PLOPP, -7.0, randf_range(0.95, 1.05))
		play(COINS, -6.0))
	Game.bag_filled.connect(func() -> void: play(BAG_FULL, -4.0))
	Game.upgrade_bought.connect(func(_id: String, _lvl: int) -> void: play(BUY, -5.0))
	Game.boost_activated.connect(_on_boost_activated)
	Game.item_found.connect(func(_id: String, _value: float) -> void: play(COINS, -8.0, 1.4))
	Game.gold_found.connect(func(_count: int, _value: float) -> void: play(COINS, -6.0, 1.8))
	Achievements.unlocked.connect(func(_id: String) -> void: play(ACHIEVEMENT, -4.0))
	Game.stats_changed.connect(_update_vacuum_stream)
	_update_vacuum_stream()


## Spielt einen Sound über einen freien Player aus dem Pool.
func play(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var player: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


## Wechselt die Hintergrundmusik weich ("menu", "game", "proposal", "" = Stille).
func play_music(track: String) -> void:
	if track == _music_name:
		return
	_music_name = track
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween()
	if _music.playing:
		_music_tween.tween_property(_music, "volume_db", SILENT_DB, MUSIC_FADE * 0.5)
	if track == "" or not _tracks.has(track):
		_music_tween.tween_callback(_music.stop)
		return
	_music_tween.tween_callback(func() -> void:
		_music.stream = _tracks[track]
		_music.volume_db = SILENT_DB
		_music.play())
	_music_tween.tween_property(_music, "volume_db", MUSIC_DB, MUSIC_FADE)


func current_music() -> String:
	return _music_name


## Kurzer Klick für Menüs.
func click() -> void:
	play(UI_CLICK, -6.0)


func _on_player_collected(_amount: int) -> void:
	if Game.tool_mode != "click" or _pickup_cooldown > 0.0:
		return
	_pickup_cooldown = 0.05
	if Game.tool_id == "W0":
		play(PICKUPS[randi() % PICKUPS.size()], -6.0, randf_range(0.9, 1.15))
	else:
		play(SWEEP, -4.0, randf_range(0.92, 1.08))


func _on_boost_activated(boost: String) -> void:
	match boost:
		"turbo":
			play(TURBO, -2.0)
		"espresso":
			play(ESPRESSO, -2.0)
		"mother_in_law":
			play(DOORBELL, 0.0)


func _tool_tier() -> int:
	var u: Dictionary = Game.upgrade_by_id.get(Game.tool_id, {})
	if u.is_empty():
		return 0
	return int(u["effect"].get("tier", 0))


## Jeder Sauger hat seinen eigenen Klang (Röcheln, Zyklon, Zweitakter, Triebwerk, Schwarzes Loch).
func _update_vacuum_stream() -> void:
	if _vacuum == null:
		return
	var tier: int = clampi(_tool_tier(), 3, 11)
	var entry: Array = VACUUM_SOUNDS.get(tier, VACUUM_SOUNDS[3])
	var stream: AudioStream = _vacuum_streams[String(entry[0])]
	if _vacuum.stream != stream:
		_vacuum.stream = stream
		if _vacuum.playing:
			_vacuum.play()
	_vacuum_gain_db = float(entry[1])
	_vacuum_base_pitch = float(entry[2])
	_vacuum.pitch_scale = _vacuum_base_pitch


func _process(delta: float) -> void:
	_pickup_cooldown = maxf(0.0, _pickup_cooldown - delta)

	var sucking: bool = (
		Game.tool_mode == "vacuum"
		and Game.playing
		and not get_tree().paused
		and not Game.ui_open
		and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		and Input.is_action_pressed("collect")
		and Game.bag_space() > 0
	)
	var target: float = 1.0 if sucking else 0.0
	_vacuum_level = move_toward(_vacuum_level, target, delta * (6.0 if sucking else 3.0))

	if _vacuum_level > 0.001:
		if not _vacuum.playing:
			_vacuum.play()
		var boost_db: float = 3.0 if Game.turbo_time_left > 0.0 else 0.0
		# Je voller der Beutel, desto angestrengter klingt der Sauger (leicht höher, etwas lauter).
		var fill: float = 0.0 if Game.portal_bag or Game.bag_capacity <= 0 else float(Game.bag) / float(Game.bag_capacity)
		_vacuum.pitch_scale = _vacuum_base_pitch * (1.0 + 0.08 * fill)
		_vacuum.volume_db = lerpf(SILENT_DB, VACUUM_VOLUME_DB + _vacuum_gain_db + boost_db + 2.0 * fill, _vacuum_level)
	elif _vacuum.playing:
		_vacuum.stop()
