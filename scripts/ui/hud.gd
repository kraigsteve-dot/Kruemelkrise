extends CanvasLayer
## HUD: Geld, Beutel, Werkzeug, verbleibende Krümel, Fadenkreuz, Hinweise und Boosts.

@onready var _money: Label = %MoneyLabel
@onready var _bag_label: Label = %BagLabel
@onready var _bag_bar: ProgressBar = %BagBar
@onready var _tool: Label = %ToolLabel
@onready var _crumbs: Label = %CrumbsLabel
@onready var _event: Label = %EventLabel
@onready var _click_hint: Label = %ClickHint
@onready var _prompt: Label = %PromptLabel
@onready var _popup: Label = %PopupLabel
@onready var _boost: Label = %BoostLabel
@onready var _toast: Label = %ToastLabel
@onready var _toast_gag: Label = %ToastGag

const TOAST_DURATION: float = 3.0
var _toast_queue: Array = []      # Einträge: [Titel, Gag, Farbe]
var _toast_time_left: float = 0.0

var _popup_tween: Tween
var _hint_pulse: float = 0.0


var _find_card: FindCard
var _income: Label
var _shop_badge: Label
var _bin_arrow: Polygon2D
var _controls: Label
var _slow_timer: float = 0.0
var _blink: float = 0.0
const CONTROLS_VISIBLE_FOR: float = 300.0   # Steuerungszeile nur in den ersten 5 Minuten


func _ready() -> void:
	Game.event_toast.connect(func(title: String, text: String) -> void:
		_queue_toast(title, text, Color(1.0, 0.85, 0.4)))
	_find_card = FindCard.new()
	add_child(_find_card)
	_setup_extras()
	var goal: GoalPanel = GoalPanel.new()
	goal.anchor_left = 1.0
	goal.anchor_right = 1.0
	goal.offset_left = -344.0
	goal.offset_right = -20.0
	goal.offset_top = 70.0
	add_child(goal)
	Game.ring_revealed.connect(func(_pos: Vector3) -> void:
		_queue_toast(tr("HUD_RING_SPARKLE"), tr("HUD_RING_SPARKLE_GAG"), Color(1.0, 0.9, 0.45)))
	Game.money_changed.connect(_on_money_changed)
	Game.bag_changed.connect(_on_bag_changed)
	Game.stats_changed.connect(_refresh_all)
	Game.locale_changed.connect(_refresh_all)
	Game.bag_emptied.connect(_on_paid_out)
	Game.player_collected.connect(_on_player_collected)
	Game.item_found.connect(_on_item_found)
	Game.gold_found.connect(_on_gold_found)
	Achievements.unlocked.connect(_on_achievement_unlocked)
	_popup.modulate.a = 0.0
	_toast.text = ""
	_toast_gag.text = ""
	_refresh_all()


## Zusätzliche HUD-Teile, die im Code entstehen: Einnahmen, Shop-Hinweis, Pfeil zum Mülleimer,
## Erfolge unten rechts, kräftigeres Fadenkreuz.
func _setup_extras() -> void:
	_crumbs.visible = false   # "Raum sauber %" im Zielpanel sagt dasselbe
	var stats: VBoxContainer = _money.get_parent() as VBoxContainer
	_income = UiStyle.label("", 18, Color(0.7, 0.95, 0.6))
	_income.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_income.add_theme_constant_override("outline_size", 6)
	_income.add_theme_color_override("font_outline_color", Color.BLACK)
	stats.add_child(_income)
	stats.move_child(_income, _money.get_index() + 1)
	_shop_badge = UiStyle.label("", 18, Color(1.0, 0.85, 0.4))
	_shop_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_shop_badge.add_theme_constant_override("outline_size", 6)
	_shop_badge.add_theme_color_override("font_outline_color", Color.BLACK)
	stats.add_child(_shop_badge)

	# Erfolge und Ereignis-Meldungen: klein unten rechts statt mitten im Blickfeld
	var toast_box: VBoxContainer = VBoxContainer.new()
	toast_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	toast_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	toast_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toast_box.offset_right = -24
	toast_box.offset_bottom = -48
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_box)
	for l in [_toast, _toast_gag]:
		var label: Label = l
		label.get_parent().remove_child(label)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		toast_box.add_child(label)
	_toast.add_theme_font_size_override("font_size", 18)
	_toast_gag.add_theme_font_size_override("font_size", 14)

	_controls = get_node_or_null("Margin/Layout/ControlsLabel") as Label

	# Fadenkreuz: kräftiger Punkt mit Rand
	var cross: Label = get_node_or_null("Crosshair") as Label
	if cross != null:
		cross.text = "•"
		cross.add_theme_font_size_override("font_size", 34)
		cross.add_theme_constant_override("outline_size", 8)
		cross.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))

	# Pfeil zum Mülleimer, wenn der Beutel voll ist und der Eimer nicht im Bild ist
	_bin_arrow = Polygon2D.new()
	var shape: PackedVector2Array = PackedVector2Array([Vector2(40, 0), Vector2(-22, -28), Vector2(-10, 0), Vector2(-22, 28)])
	_bin_arrow.polygon = shape
	_bin_arrow.color = Color(1.0, 0.62, 0.15, 1.0)
	var outline: Line2D = Line2D.new()
	outline.points = shape
	outline.closed = true
	outline.width = 4.0
	outline.default_color = Color(0.15, 0.08, 0.02, 0.9)
	_bin_arrow.add_child(outline)
	_bin_arrow.visible = false
	add_child(_bin_arrow)


func _update_extras(delta: float) -> void:
	_blink += delta
	# Voller Beutel: Leiste blinkt orange
	if Game.is_bag_full() and not Game.portal_bag:
		_bag_bar.modulate = Color(1.0, 0.55 + 0.25 * sin(_blink * 6.0), 0.2)
	else:
		_bag_bar.modulate = Color.WHITE
	if _controls != null:
		_controls.visible = Game.play_time < CONTROLS_VISIBLE_FOR
	_update_bin_arrow()

	_slow_timer -= delta
	if _slow_timer > 0.0:
		return
	_slow_timer = 0.5
	_income.text = tr("HUD_INCOME") % NumberFormat.format(Game.income_per_min) if Game.income_per_min >= 1.0 else ""
	var ready: int = Game.buyable_count()
	if ready > 0:
		_shop_badge.text = tr("HUD_SHOP_READY") % [Settings.action_label("toggle_shop"), ready]
	else:
		_shop_badge.text = ""


func _process_badge_pulse() -> void:
	if _shop_badge.text != "":
		_shop_badge.modulate.a = 0.65 + 0.35 * sin(_blink * 4.0)


func _update_bin_arrow() -> void:
	_bin_arrow.visible = false
	if not Game.is_bag_full() or Game.portal_bag or Game.near_bins > 0 or Game.ui_open:
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	var best: Node3D = null
	var best_d: float = INF
	for b in get_tree().get_nodes_in_group("trash_bin"):
		var bin: Node3D = b
		if not bin.visible:
			continue   # Zweiter Mülleimer erst mit Upgrade
		var d: float = bin.global_position.distance_to(cam.global_position)
		if d < best_d:
			best_d = d
			best = bin
	if best == null:
		return
	var target: Vector3 = best.global_position + Vector3(0, 0.6, 0)
	var rect: Rect2 = get_viewport().get_visible_rect()
	var center: Vector2 = rect.size * 0.5
	var behind: bool = cam.is_position_behind(target)
	var screen: Vector2 = cam.unproject_position(target)
	if not behind and rect.grow(-40).has_point(screen):
		return   # Eimer ist im Bild
	var dir: Vector2 = screen - center
	if behind:
		dir = -dir
	if dir.length() < 1.0:
		dir = Vector2.DOWN
	dir = dir.normalized()
	var margin: Vector2 = center - Vector2(70, 70)
	var scale_to_edge: float = minf(margin.x / maxf(absf(dir.x), 0.001), margin.y / maxf(absf(dir.y), 0.001))
	_bin_arrow.position = center + dir * scale_to_edge
	_bin_arrow.rotation = dir.angle()
	_bin_arrow.scale = Vector2.ONE * (1.0 + 0.12 * sin(_blink * 6.0))
	_bin_arrow.visible = true


func _refresh_all() -> void:
	_on_money_changed(Game.money)
	_on_bag_changed(Game.bag, Game.bag_capacity)
	_tool.text = tr("HUD_TOOL") % Game.upgrade_name(Game.tool_id)


func _on_money_changed(money: float) -> void:
	_money.text = tr("HUD_MONEY") % NumberFormat.format(money)


func _on_bag_changed(amount: int, capacity: int) -> void:
	var bag_name: String = tr(Game.bag_name_key())
	if Game.portal_bag:
		_bag_label.text = tr("HUD_BAG_INFINITE") % bag_name
		_bag_bar.max_value = 1.0
		_bag_bar.value = 0.0
		return
	_bag_label.text = tr("HUD_BAG") % [bag_name, NumberFormat.format(amount), NumberFormat.format(capacity)]
	_bag_bar.max_value = maxf(1.0, float(capacity))
	_bag_bar.value = float(amount)


func _on_paid_out(amount: float) -> void:
	_show_popup(tr("HUD_PAYOUT") % NumberFormat.format(amount), Color(1.0, 0.85, 0.35))


func _on_player_collected(amount: int) -> void:
	if Game.tool_mode == "click":
		_show_popup("+%d" % amount, Color(1.0, 1.0, 1.0))


func _on_item_found(id: String, value: float) -> void:
	_find_card.show_find(id, value, int(Game.found_items.get(id, 0)) <= 1)


func _on_gold_found(_count: int, value: float) -> void:
	_show_popup(tr("HUD_GOLD") % NumberFormat.format(value), Color(1.0, 0.82, 0.2))


func _on_achievement_unlocked(id: String) -> void:
	_queue_toast(tr("HUD_ACHIEVEMENT") % Achievements.display_name(id), Achievements.description(id), Color(0.75, 1.0, 0.7))


func _queue_toast(title: String, gag: String, color: Color) -> void:
	# Bei viel Betrieb nicht endlos stapeln.
	if _toast_queue.size() >= 5:
		_toast_queue.pop_front()
	_toast_queue.append([title, gag, color])


func _update_toasts(delta: float) -> void:
	if _toast_time_left > 0.0:
		_toast_time_left -= delta
		var alpha: float = clampf(_toast_time_left / 0.5, 0.0, 1.0)
		_toast.modulate.a = alpha
		_toast_gag.modulate.a = alpha
		return
	if _toast_queue.is_empty():
		_toast.text = ""
		_toast_gag.text = ""
		return
	var entry: Array = _toast_queue.pop_front()
	_toast.text = String(entry[0])
	_toast_gag.text = String(entry[1])
	var color: Color = entry[2]
	_toast.add_theme_color_override("font_color", color)
	_toast_time_left = TOAST_DURATION


func _show_popup(text: String, color: Color) -> void:
	_popup.text = text
	_popup.modulate = Color(color.r, color.g, color.b, 1.0)
	if _popup_tween != null and _popup_tween.is_valid():
		_popup_tween.kill()
	_popup_tween = create_tween()
	_popup_tween.tween_interval(0.4)
	_popup_tween.tween_property(_popup, "modulate:a", 0.0, 0.6)


func _process(delta: float) -> void:
	_update_toasts(delta)
	_update_extras(delta)
	_process_badge_pulse()

	# Verbleibende Krümel
	if not Game.fields.is_empty():
		_crumbs.text = tr("HUD_CRUMBS_LEFT") % NumberFormat.format(Game.total_remaining())

	# Kein Text-Tutorial: Nur ein pulsierendes "Klick!", bis der erste Krümel gesammelt ist.
	_click_hint.visible = false   # ersetzt durch das Tutorial (scripts/ui/tutorial.gd)
	if _click_hint.visible:
		_hint_pulse += delta * 4.0
		_click_hint.modulate.a = 0.55 + 0.45 * sin(_hint_pulse)

	# Hinweis unter dem Fadenkreuz
	if Game.ring_nearby:
		_prompt.text = tr("HUD_RING_PROMPT")
	elif Game.stuck_robbie_nearby:
		_prompt.text = tr("HUD_ROBBIE_PROMPT")
	elif Game.is_bag_full():
		_prompt.text = tr("HUD_BAG_FULL")
		if Game.can_empty_here():
			_prompt.text += "  " + tr("HUD_BIN_PROMPT")
	elif Game.bag > 0 and Game.near_bins > 0:
		_prompt.text = tr("HUD_BIN_PROMPT")
	elif Game.aim_hint != "":
		_prompt.text = Game.aim_hint
	else:
		_prompt.text = ""

	# Schwiegermutter-Event
	var events: Array[String] = []
	if Game.mother_time_left > 0.0:
		events.append(tr("HUD_MOTHER_IN_LAW"))
	if Game.cookie_time_left > 0.0:
		events.append(tr("HUD_COOKIE") % int(ceil(Game.cookie_time_left)))
	_event.text = "\n".join(PackedStringArray(events))

	# Boosts
	var parts: Array[String] = []
	if Game.has_turbo:
		if Game.turbo_time_left > 0.0:
			parts.append(tr("HUD_TURBO_ACTIVE"))
		elif Game.turbo_cooldown_left > 0.0:
			parts.append(tr("HUD_TURBO_COOLDOWN") % int(ceil(Game.turbo_cooldown_left)))
		else:
			parts.append(tr("HUD_TURBO_READY"))
	if Game.has_espresso:
		if Game.espresso_time_left > 0.0:
			parts.append(tr("HUD_ESPRESSO_ACTIVE"))
		elif Game.espresso_cooldown_left > 0.0:
			parts.append(tr("HUD_ESPRESSO_COOLDOWN") % int(ceil(Game.espresso_cooldown_left)))
		else:
			parts.append(tr("HUD_ESPRESSO_READY"))
	if Game.rush_level > 0:
		parts.append(tr("HUD_RUSH") % ("%.1f" % (1.0 + 0.1 * Game.rush_level)).replace(".", "," if NumberFormat.is_german() else "."))
	elif Game.tool_mode == "vacuum" and Game.rush_time > 3.0:
		parts.append(tr("HUD_RUSH_BUILDING") % int(ceil(Game.RUSH_STEP - Game.rush_time)))
	_boost.text = "   ·   ".join(PackedStringArray(parts))
