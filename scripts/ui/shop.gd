extends CanvasLayer
## Krümel-Shop (Tab). Baut sich komplett aus den Upgrade-Daten auf.
## Zeigt alle Upgrades, deren Voraussetzung erfüllt ist, sortiert nach Preis.
## Ganz oben steht ausgegraut das große Ziel: das Schwarze Loch.

const GOAL_ID: String = "W10"
const HIDDEN_IDS: Array[String] = ["W0", "B0"]

@onready var _root: Control = %Root
@onready var _money: Label = %ShopMoneyLabel
@onready var _goal: Label = %GoalLabel
@onready var _list: VBoxContainer = %UpgradeList
@onready var _lang_button: Button = %LanguageButton
@onready var _close_button: Button = %CloseButton
@onready var _reset_button: Button = %ResetButton

var _buttons: Dictionary = {}   # id -> Button
var _refresh_timer: float = 0.0
var _reset_armed: bool = false


func _ready() -> void:
	_root.visible = false
	_lang_button.pressed.connect(_on_language_pressed)
	_close_button.pressed.connect(close)
	_reset_button.pressed.connect(_on_reset_pressed)
	Game.upgrade_bought.connect(func(_id: String, _lvl: int) -> void: _rebuild())
	Game.locale_changed.connect(_rebuild)


func _input(event: InputEvent) -> void:
	# _input statt _unhandled_input: Tab würde sonst vom Fokus-Wechsel der UI geschluckt.
	if event.is_action_pressed("toggle_shop"):
		toggle()
		get_viewport().set_input_as_handled()
	elif _root.visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if _root.visible:
		close()
	else:
		open()


func open() -> void:
	Game.ui_open = true
	_root.visible = true
	Sfx.click()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_reset_armed = false
	_rebuild()


func close() -> void:
	Game.ui_open = false
	_root.visible = false
	Sfx.click()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if not _root.visible:
		return
	_refresh_timer -= delta
	if _refresh_timer > 0.0:
		return
	_refresh_timer = 0.2
	_money.text = tr("HUD_MONEY") % NumberFormat.format(Game.money)
	for id in _buttons:
		var button: Button = _buttons[id]
		button.disabled = not Game.can_buy(id)


func _rebuild() -> void:
	if not is_node_ready():
		return
	for child in _list.get_children():
		child.queue_free()
	_buttons.clear()

	_lang_button.text = tr("SHOP_LANGUAGE")
	_close_button.text = tr("SHOP_CLOSE")
	_reset_button.text = tr("SHOP_RESET_CONFIRM") if _reset_armed else tr("SHOP_RESET")
	_money.text = tr("HUD_MONEY") % NumberFormat.format(Game.money)

	if Game.get_level(GOAL_ID) > 0:
		_goal.text = ""
	else:
		_goal.text = "%s: %s – %s" % [tr("SHOP_GOAL"), Game.upgrade_name(GOAL_ID), NumberFormat.format(Game.get_cost(GOAL_ID))]

	var ids: Array[String] = []
	for u in Game.upgrades:
		var id: String = String(u["id"])
		if HIDDEN_IDS.has(id) or not Game.is_available(id):
			continue
		ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool: return Game.get_cost(a) < Game.get_cost(b))

	if ids.is_empty():
		var empty: Label = Label.new()
		empty.text = tr("SHOP_EMPTY")
		_list.add_child(empty)
		return

	for id in ids:
		_list.add_child(_make_row(id))


func _make_row(id: String) -> Control:
	var panel: PanelContainer = PanelContainer.new()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	var title: Label = Label.new()
	var level_text: String = ""
	if Game.get_max_level(id) > 1:
		level_text = "  ·  " + tr("SHOP_LEVEL") % [Game.get_level(id), Game.get_max_level(id)]
	title.text = "%s   [%s]%s" % [Game.upgrade_name(id), tr("PATH_" + String(Game.upgrade_by_id[id]["path"])), level_text]
	title.add_theme_font_size_override("font_size", 18)
	info.add_child(title)

	var desc: Label = Label.new()
	desc.text = Game.upgrade_desc(id)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(desc)

	var gag: Label = Label.new()
	gag.text = Game.upgrade_gag(id)
	gag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gag.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	gag.add_theme_font_size_override("font_size", 13)
	info.add_child(gag)

	var buy_box: VBoxContainer = VBoxContainer.new()
	buy_box.custom_minimum_size = Vector2(150, 0)
	buy_box.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(buy_box)

	var cost: Label = Label.new()
	cost.text = NumberFormat.format(Game.get_cost(id))
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost.add_theme_font_size_override("font_size", 18)
	buy_box.add_child(cost)

	if Game.is_implemented(id) and not Game.gate_reached(id):
		var gate: Label = Label.new()
		gate.text = tr("SHOP_GATE") % NumberFormat.format(Game.gate_of(id))
		gate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gate.add_theme_font_size_override("font_size", 12)
		gate.add_theme_color_override("font_color", Color(1.0, 0.7, 0.4))
		buy_box.add_child(gate)

	var button: Button = Button.new()
	if Game.is_implemented(id):
		button.text = tr("SHOP_BUY")
		button.disabled = not Game.can_buy(id)
		button.pressed.connect(_on_buy_pressed.bind(id))
		_buttons[id] = button
	else:
		button.text = tr("SHOP_SOON")
		button.disabled = true
	buy_box.add_child(button)
	return panel


func _on_buy_pressed(id: String) -> void:
	Game.buy(id)


func _on_language_pressed() -> void:
	Sfx.click()
	Game.toggle_locale()


func _on_reset_pressed() -> void:
	if _reset_armed:
		close()
		Game.reset_game()
	else:
		_reset_armed = true
		_reset_button.text = tr("SHOP_RESET_CONFIRM")
