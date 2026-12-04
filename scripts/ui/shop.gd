extends CanvasLayer
## Krümel-Shop (Tab). Baut sich komplett aus den Upgrade-Daten auf.
## Aufbau: links Kategorien (mit Zähler, wie viel gerade kaufbar ist),
## rechts Karten der gewählten Kategorie – immer in fester Reihenfolge, nichts springt herum.
## Fertige Upgrades bleiben stehen (Fertig ✓), gesperrte sind ausgegraut.
## Ganz oben: Geld und das große Ziel (Schwarzes Loch).

const GOAL_ID: String = "W10"
const HIDDEN_IDS: Array[String] = ["W0", "B0"]
const CARD_COLUMNS: int = 3
## Kategorien: Schlüssel -> Upgrade-Pfade.
const CATEGORIES: Array[Dictionary] = [
	{"key": "Werkzeug", "paths": ["Werkzeug"]},
	{"key": "Saugkraft", "paths": ["Saugkraft"]},
	{"key": "Beutel", "paths": ["Beutel"]},
	{"key": "Helfer", "paths": ["Helfer"]},
	{"key": "Krümelwert", "paths": ["Krümelwert"]},
	{"key": "Zone", "paths": ["Zone"]},
	{"key": "Suche", "paths": ["Suche"]},
	{"key": "Extras", "paths": ["Bonus", "Boost"]},
]

const COL_CARD: Color = Color(0.3, 0.21, 0.15)
const COL_CARD_READY: Color = Color(0.36, 0.27, 0.15)
const COL_BUY: Color = Color(0.3, 0.62, 0.32)
const COL_BUY_HOVER: Color = Color(0.38, 0.74, 0.4)
const COL_LOCKED: Color = Color(0.32, 0.27, 0.24)

var _root: Control
var _money: Label
var _goal: Label
var _tabs_box: VBoxContainer
var _grid: GridContainer
var _scroll: ScrollContainer
var _empty: Label
var _tab_buttons: Dictionary = {}    # key -> Button
var _buy_buttons: Dictionary = {}    # id -> Button
var _cards: Dictionary = {}          # id -> PanelContainer
var _category: String = "Werkzeug"
var _refresh_timer: float = 0.0
var _preview: Label


func _ready() -> void:
	layer = 10
	_build()
	_root.visible = false
	Game.upgrade_bought.connect(func(_id: String, _lvl: int) -> void:
		if _root.visible:
			_rebuild_cards(true))
	Game.locale_changed.connect(func() -> void:
		if _root.visible:
			_rebuild_all())


func _input(event: InputEvent) -> void:
	# _input statt _unhandled_input: Tab würde sonst vom Fokus-Wechsel der UI geschluckt.
	if event.is_action_pressed("toggle_shop"):
		if get_tree().paused:
			return
		toggle()
		get_viewport().set_input_as_handled()
	elif _root.visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _root.visible


func toggle() -> void:
	if _root.visible:
		close()
	else:
		open()


func open() -> void:
	Game.ui_open = true
	_root.visible = true
	add_to_group("shop_open")
	Sfx.play(Sfx.SHOP_OPEN, -6.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Der Shop merkt sich die zuletzt gewählte Kategorie.
	_rebuild_all()


func close() -> void:
	Game.ui_open = false
	_root.visible = false
	remove_from_group("shop_open")
	Sfx.play(Sfx.SHOP_CLOSE, -6.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if not _root.visible:
		return
	_refresh_timer -= delta
	if _refresh_timer > 0.0:
		return
	_refresh_timer = 0.2
	_money.text = tr("HUD_MONEY") % NumberFormat.format(Game.money)
	_update_tab_labels()
	for id in _buy_buttons:
		_style_buy_button(id)


# ---------------------------------------------------------------------------
# Daten
# ---------------------------------------------------------------------------

## Upgrades, die im Shop auftauchen: verfügbar, umgesetzt, nicht fertig.
func _visible_ids(paths: Array) -> Array[String]:
	var ids: Array[String] = []
	for u in Game.upgrades:
		var id: String = String(u["id"])
		if HIDDEN_IDS.has(id) or not Game.is_available(id) or not Game.is_implemented(id) or Game.is_maxed(id):
			continue
		if paths.is_empty() or paths.has(String(u["path"])):
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool: return Game.get_cost(a) < Game.get_cost(b))
	return ids


## Alle Upgrades einer Kategorie in fester Reihenfolge (wie in upgrades.json).
func _ids_for(category: String) -> Array[String]:
	var paths: Array = []
	for c in CATEGORIES:
		if c["key"] == category:
			paths = c["paths"]
	var ids: Array[String] = []
	for u in Game.upgrades:
		var id: String = String(u["id"])
		if HIDDEN_IDS.has(id) or not Game.is_implemented(id):
			continue
		if paths.has(String(u["path"])):
			ids.append(id)
	return ids


func _count_ready(paths: Array) -> int:
	var n: int = 0
	for id in _visible_ids(paths):
		if Game.can_buy(id):
			n += 1
	return n


# ---------------------------------------------------------------------------
# Aufbau
# ---------------------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var panel: PanelContainer = UiStyle.panel()
	panel.anchor_left = 0.06
	panel.anchor_right = 0.94
	panel.anchor_top = 0.06
	panel.anchor_bottom = 0.94
	_root.add_child(panel)
	var outer: VBoxContainer = VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	panel.add_child(outer)

	# Kopfzeile: Titel, Geld, Schließen
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	outer.add_child(header)
	var title: Label = UiStyle.label("SHOP_TITLE", 32, UiStyle.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	header.add_child(title)
	_money = UiStyle.label("", 28, Color(1.0, 0.88, 0.45))
	_money.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(_money)
	var close_b: Button = UiStyle.button("SHOP_CLOSE", close)
	close_b.custom_minimum_size = Vector2(200, 44)
	header.add_child(close_b)

	_goal = UiStyle.label("", 16, Color(0.7, 0.65, 0.6))
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	outer.add_child(_goal)

	# Hauptteil: Kategorien links, Karten rechts
	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	outer.add_child(body)
	_tabs_box = VBoxContainer.new()
	_tabs_box.custom_minimum_size = Vector2(230, 0)
	_tabs_box.add_theme_constant_override("separation", 6)
	body.add_child(_tabs_box)
	for c in CATEGORIES:
		var key: String = c["key"]
		var b: Button = Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(230, 46)
		b.add_theme_font_size_override("font_size", 19)
		b.pressed.connect(func() -> void:
			Sfx.click()
			_category = key
			if _preview != null:
				_preview.text = tr("SHOP_PREVIEW_HINT")
			_rebuild_all())
		_tabs_box.add_child(b)
		_tab_buttons[key] = b

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_scroll)
	var scroll_box: VBoxContainer = VBoxContainer.new()
	scroll_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(scroll_box)
	_grid = GridContainer.new()
	_grid.columns = CARD_COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	scroll_box.add_child(_grid)
	_empty = UiStyle.label("", 20, Color(0.8, 0.74, 0.66))
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll_box.add_child(_empty)

	# Kaufvorschau: was sich mit der Karte unter der Maus ändert
	var preview_panel: PanelContainer = PanelContainer.new()
	var psb: StyleBoxFlat = StyleBoxFlat.new()
	psb.bg_color = Color(0.18, 0.13, 0.1)
	psb.set_corner_radius_all(10)
	psb.set_content_margin_all(10)
	preview_panel.add_theme_stylebox_override("panel", psb)
	outer.add_child(preview_panel)
	_preview = UiStyle.label("SHOP_PREVIEW_HINT", 18, Color(0.75, 0.95, 0.65))
	_preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_panel.add_child(_preview)


func _rebuild_all() -> void:
	_money.text = tr("HUD_MONEY") % NumberFormat.format(Game.money)
	if Game.get_level(GOAL_ID) > 0:
		_goal.text = ""
	else:
		_goal.text = "%s: %s – %s" % [tr("SHOP_GOAL"), Game.upgrade_name(GOAL_ID), NumberFormat.format(Game.get_cost(GOAL_ID))]
	_update_tab_labels()
	_rebuild_cards()


func _update_tab_labels() -> void:
	for c in CATEGORIES:
		var key: String = c["key"]
		var b: Button = _tab_buttons[key]
		var ready: int = _count_ready(c["paths"])
		var name_text: String = tr("SHOP_TAB_" + key.to_upper().replace("Ü", "UE"))
		b.text = "  %s%s" % [name_text, ("   (%d)" % ready) if ready > 0 else ""]
		var active: bool = key == _category
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.set_corner_radius_all(10)
		sb.set_content_margin_all(8)
		sb.bg_color = UiStyle.ACCENT if active else (Color(0.4, 0.3, 0.2) if ready > 0 else Color(0.27, 0.2, 0.15))
		var hover: StyleBoxFlat = sb.duplicate()
		hover.bg_color = UiStyle.ACCENT if active else Color(0.5, 0.36, 0.22)
		for state in ["normal", "focus"]:
			b.add_theme_stylebox_override(state, sb)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("pressed", hover)
		b.add_theme_color_override("font_color", Color.WHITE if active else (UiStyle.CREAM if ready > 0 else Color(0.7, 0.64, 0.58)))
		b.add_theme_color_override("font_hover_color", Color.WHITE)


func _rebuild_cards(keep_scroll: bool = false) -> void:
	var scroll_pos: int = _scroll.scroll_vertical if keep_scroll and _scroll != null else 0
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_buy_buttons.clear()
	_cards.clear()
	var ids: Array[String] = _ids_for(_category)
	_empty.visible = ids.is_empty()
	_empty.text = tr("SHOP_EMPTY")
	for id in ids:
		var card: PanelContainer = _make_card(id)
		_grid.add_child(card)
		_cards[id] = card
	_update_tab_labels()
	if keep_scroll and _scroll != null:
		await get_tree().process_frame
		_scroll.scroll_vertical = scroll_pos


func _make_card(id: String) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 210)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = COL_CARD_READY if Game.can_buy(id) else COL_CARD
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(14)
	sb.border_color = Color(1.0, 0.8, 0.35, 0.8) if Game.can_buy(id) else Color(0, 0, 0, 0)
	sb.set_border_width_all(2)
	card.add_theme_stylebox_override("panel", sb)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	card.mouse_entered.connect(_show_preview.bind(id))

	var path_label: Label = UiStyle.label("PATH_" + String(Game.upgrade_by_id[id]["path"]), 13, Color(1.0, 0.7, 0.4))
	path_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(path_label)

	var name_label: Label = UiStyle.label(Game.upgrade_name(id), 21, Color.WHITE)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(name_label)

	var max_level: int = Game.get_max_level(id)
	if max_level > 1:
		box.add_child(_level_pips(Game.get_level(id), max_level))
		var effect: String = _effect_text(id)
		if effect != "":
			var eff: Label = UiStyle.label(effect, 15, Color(0.75, 0.95, 0.65))
			eff.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			eff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(eff)

	var desc: Label = UiStyle.label(Game.upgrade_desc(id), 16, UiStyle.CREAM)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(desc)

	var gag: Label = UiStyle.label(Game.upgrade_gag(id), 13, Color(0.72, 0.66, 0.6))
	gag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	gag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gag.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(gag)

	if not Game.gate_reached(id):
		var gate: Label = UiStyle.label(tr("SHOP_GATE") % NumberFormat.format(Game.gate_of(id)), 13, Color(1.0, 0.65, 0.4))
		gate.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		gate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(gate)

	if Game.is_maxed(id):
		card.modulate = Color(1, 1, 1, 0.6)
		var done: Label = UiStyle.label("SHOP_MAXED", 18, Color(0.6, 0.9, 0.55))
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		box.add_child(done)
		return card

	if not Game.is_available(id):
		card.modulate = Color(1, 1, 1, 0.5)
		var req: String = String(Game.upgrade_by_id[id].get("requires", ""))
		var need: Label = UiStyle.label(tr("SHOP_NEEDS") % Game.upgrade_name(req) if req != "" else "", 14, Color(0.85, 0.8, 0.75))
		need.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		need.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(need)
		var price: Label = UiStyle.label(NumberFormat.format(Game.get_cost(id)), 19, Color(0.9, 0.85, 0.75))
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		box.add_child(price)
		return card

	var buy: Button = Button.new()
	buy.custom_minimum_size = Vector2(0, 42)
	buy.add_theme_font_size_override("font_size", 19)
	buy.pressed.connect(_on_buy_pressed.bind(id))
	buy.mouse_entered.connect(_show_preview.bind(id))
	box.add_child(buy)
	_buy_buttons[id] = buy
	_style_buy_button(id)
	return card


## Wirkung bei Upgrades mit Stufen: was man jetzt hat und was die nächste Stufe bringt.
func _effect_text(id: String) -> String:
	var e: Dictionary = Game.upgrade_by_id[id]["effect"]
	var lvl: int = Game.get_level(id)
	var t: String = String(e["type"])
	var per: float = float(e.get("value", e.get("rate", 0.0)))
	var fmt: Callable
	if t in ["suction_rate_pct", "suction_radius_pct", "move_speed_pct", "speed_pct", "bag_pct", "bonus_pct", "value_pct", "payout_pct", "income_pct", "bin_reach"]:
		fmt = func(n: int) -> String: return "+%s %%" % String.num(per * n * 100.0, 1).trim_suffix(".0")
	elif t == "helper":
		fmt = func(n: int) -> String: return "%s/s" % NumberFormat.format(per * n)
	else:
		return ""
	if Game.is_maxed(id):
		return tr("SHOP_EFFECT_MAX") % fmt.call(lvl)
	return tr("SHOP_EFFECT") % [fmt.call(lvl), fmt.call(lvl + 1)]


func _level_pips(level: int, max_level: int) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	var shown: int = mini(max_level, 15)
	var pip_w: float = 14.0 if shown <= 10 else 9.0
	for i in shown:
		var pip: ColorRect = ColorRect.new()
		pip.custom_minimum_size = Vector2(pip_w, 10)
		var filled: bool = float(i) < float(level) * float(shown) / float(max_level)
		pip.color = Color(1.0, 0.75, 0.3) if filled else Color(1, 1, 1, 0.15)
		row.add_child(pip)
	var text: Label = UiStyle.label("  " + tr("SHOP_LEVEL") % [level, max_level], 15, Color(1.0, 0.85, 0.5))
	row.add_child(text)
	return row


func _style_buy_button(id: String) -> void:
	var b: Button = _buy_buttons.get(id)
	if b == null or not is_instance_valid(b):
		return
	var can: bool = Game.can_buy(id)
	b.disabled = not can
	b.text = "%s  ·  %s" % [tr("SHOP_BUY"), NumberFormat.format(Game.get_cost(id))]
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(6)
	sb.bg_color = COL_BUY if can else COL_LOCKED
	var hover: StyleBoxFlat = sb.duplicate()
	hover.bg_color = COL_BUY_HOVER if can else COL_LOCKED
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("focus", sb)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("disabled", sb)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.65, 0.6, 0.55))
	# Karte hervorheben, sobald man sie sich leisten kann
	var card: PanelContainer = _cards.get(id)
	if card != null and is_instance_valid(card):
		var csb: StyleBoxFlat = card.get_theme_stylebox("panel") as StyleBoxFlat
		if csb != null:
			csb.bg_color = COL_CARD_READY if can else COL_CARD
			csb.border_color = Color(1.0, 0.8, 0.35, 0.8) if can else Color(0, 0, 0, 0)


func _on_buy_pressed(id: String) -> void:
	Game.buy(id)
	_show_preview(id)


## Unten im Shop: "Saugrate 39/s → 55/s · Beutel 700 → 875" für die Karte unter der Maus.
func _show_preview(id: String) -> void:
	if _preview == null:
		return
	var name: String = Game.upgrade_name(id)
	if Game.is_maxed(id):
		_preview.text = "%s: %s" % [name, tr("SHOP_MAXED")]
		return
	var r: Array = Game.preview_stats(id)
	var a: Dictionary = r[0]
	var b: Dictionary = r[1]
	var parts: Array[String] = []
	for key in ["rate", "per_click", "radius", "bag", "speed", "helpers", "value", "reach", "dog"]:
		var va: float = float(a[key])
		var vb: float = float(b[key])
		if is_equal_approx(va, vb):
			continue
		parts.append("%s %s → %s" % [tr("SHOP_STAT_" + key.to_upper()), _stat_value(key, va), _stat_value(key, vb)])
	if parts.is_empty():
		_preview.text = "%s: %s" % [name, Game.upgrade_desc(id)]
	else:
		_preview.text = "%s:  %s" % [name, "   ·   ".join(parts)]


func _stat_value(key: String, v: float) -> String:
	match key:
		"rate", "helpers", "dog":
			return "%s/s" % _small(v, 1)
		"radius":
			return "%s m" % _small(v, 2)
		"speed", "reach":
			return "%d %%" % int(round(v * 100.0))
		"value":
			return "×%s" % _small(v, 2)
		_:
			return NumberFormat.format(v)


## Kleine Zahlen mit Nachkommastellen (sonst würde 1,6 als 1 angezeigt).
func _small(v: float, decimals: int) -> String:
	if v >= 100.0:
		return NumberFormat.format(v)
	var text: String = String.num(v, decimals)
	return text.replace(".", ",") if NumberFormat.is_german() else text
