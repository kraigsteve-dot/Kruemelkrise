extends CanvasLayer
class_name Tutorial
## Kurzes Tutorial in den ersten Minuten: drei Hinweise nacheinander.
## 1. Linksklick sammelt Krümel  2. Beutel voll -> Mülleimer + E  3. Tab öffnet den Shop.
## Der Fortschritt steht im Spielstand (Game-Flag "tutorial"), läuft also nur einmal.

const STEP_COLLECT: int = 0
const STEP_EMPTY: int = 1
const STEP_SHOP: int = 2
const STEP_DONE: int = 3

var _panel: PanelContainer
var _label: Label
var _step: int = 0
var _pulse: float = 0.0
var _done_timer: float = -1.0


func _ready() -> void:
	layer = 5
	_step = Game.get_flag("tutorial")
	_panel = UiStyle.panel()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.offset_top = 110
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_label = UiStyle.label("", 22, Color(1.0, 0.92, 0.7))
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_panel.add_child(_label)
	Game.bag_emptied.connect(_on_bag_emptied)
	Game.upgrade_bought.connect(func(_id: String, _lvl: int) -> void: _advance_to(STEP_DONE))
	_refresh()


func _process(delta: float) -> void:
	if _step >= STEP_DONE:
		return
	_pulse += delta
	_panel.modulate.a = 0.82 + 0.18 * sin(_pulse * 3.0)
	match _step:
		STEP_COLLECT:
			if Game.crumbs_collected >= 15.0 or Game.is_bag_full():
				_advance_to(STEP_EMPTY)
		STEP_EMPTY:
			pass
		STEP_SHOP:
			if Game.ui_open and get_tree().get_first_node_in_group("shop_open") != null:
				_advance_to(STEP_DONE)
	# Pausenmenü/Shop offen: Hinweis ausblenden
	_panel.visible = not Game.ui_open
	_refresh_text()


func _on_bag_emptied(_amount: float) -> void:
	if _step <= STEP_EMPTY:
		_advance_to(STEP_SHOP)


func _advance_to(step: int) -> void:
	if step <= _step:
		return
	_step = step
	Game.set_flag("tutorial", _step)
	_refresh()


func _refresh() -> void:
	_panel.visible = _step < STEP_DONE
	_refresh_text()


func _refresh_text() -> void:
	match _step:
		STEP_COLLECT:
			_label.text = tr("TUT_COLLECT") % Settings.action_label("collect")
		STEP_EMPTY:
			if Game.is_bag_full():
				_label.text = tr("TUT_EMPTY_FULL") % Settings.action_label("interact")
			else:
				_label.text = tr("TUT_EMPTY") % Settings.action_label("interact")
		STEP_SHOP:
			_label.text = tr("TUT_SHOP") % Settings.action_label("toggle_shop")
		_:
			_label.text = ""


## Für Tests: aktueller Schritt.
func step() -> int:
	return _step
