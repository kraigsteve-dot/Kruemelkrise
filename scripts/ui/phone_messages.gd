extends CanvasLayer
class_name PhoneMessages
## Nachrichten vom Partner aufs Handy: Bei Meilensteinen ploppt unten links eine kurze
## Nachricht auf. Erzählt nebenbei eine kleine Geschichte bis zum Antrag. Der Partner weiß
## nichts vom Ring – die Nachrichten verraten also nie, wo er liegt.
## Jede Nachricht kommt nur einmal (Game-Flag "msg_<id>").

const SHOW_TIME: float = 7.0

## [id, Bedingung]. Bedingungen werten Game-Werte aus, siehe _condition().
const MESSAGES: Array = [
	["start", "time:25"],
	["broom", "upgrade:W1"],
	["handheld", "upgrade:W3"],
	["grandma", "upgrade:W4"],
	["sofa", "upgrade:Z1"],
	["mother", "upgrade:X3"],
	["dog", "upgrade:H4"],
	["clean25", "clean:25"],
	["leafblower", "upgrade:W7"],
	["radiator", "upgrade:Z3"],
	["clean50", "clean:50"],
	["jet", "upgrade:W9"],
	["blackhole", "upgrade:W10"],
	["clean80", "clean:80"],
]

var _panel: PanelContainer
var _sender: Label
var _text: Label
var _queue: Array[String] = []
var _time_left: float = 0.0
var _check_timer: float = 0.0
var _tween: Tween


func _ready() -> void:
	layer = 6
	_panel = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.1, 0.12, 0.92)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(14)
	sb.border_color = Color(0.45, 0.8, 0.55)
	sb.set_border_width_all(2)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_left = 24
	_panel.offset_bottom = -60
	_panel.custom_minimum_size = Vector2(360, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_panel.add_child(box)
	_sender = UiStyle.label("PHONE_SENDER", 16, Color(0.55, 0.9, 0.6))
	_sender.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(_sender)
	_text = UiStyle.label("", 19, Color(0.95, 0.95, 0.95))
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(360, 0)
	box.add_child(_text)
	_panel.visible = false
	Game.upgrade_bought.connect(func(_id: String, _lvl: int) -> void: _check())


func _process(delta: float) -> void:
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = 1.0
		_check()
	if _time_left > 0.0:
		_time_left -= delta
		if _time_left <= 0.0:
			_hide()
	elif not _queue.is_empty() and not Game.ui_open:
		_show(_queue.pop_front())


func _check() -> void:
	if Game.dev_mode and Game.dev_infinite_money and Game.play_time < 2.0:
		return
	for m in MESSAGES:
		var id: String = String(m[0])
		if Game.get_flag("msg_" + id) > 0 or _queue.has(id):
			continue
		if _condition(String(m[1])):
			Game.set_flag("msg_" + id)
			_queue.append(id)


func _condition(cond: String) -> bool:
	var parts: PackedStringArray = cond.split(":")
	match parts[0]:
		"time":
			return Game.play_time >= float(parts[1])
		"upgrade":
			return Game.get_level(parts[1]) > 0
		"clean":
			return Game.clean_percent() >= float(parts[1])
	return false


func _show(id: String) -> void:
	_text.text = tr("PHONE_" + id.to_upper())
	_panel.visible = true
	_panel.modulate.a = 0.0
	_panel.position.x = -40.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_panel, "modulate:a", 1.0, 0.25)
	_tween.tween_property(_panel, "position:x", 24.0, 0.25)
	_time_left = SHOW_TIME
	Sfx.play(Sfx.PHONE, -10.0)


func _hide() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_panel, "modulate:a", 0.0, 0.4)
	_tween.tween_callback(func() -> void: _panel.visible = false)


## Für Tests: wie viele Nachrichten warten.
func queued() -> int:
	return _queue.size()
