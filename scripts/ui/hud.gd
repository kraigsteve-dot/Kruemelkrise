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


func _ready() -> void:
	Game.event_toast.connect(func(title: String, text: String) -> void:
		_queue_toast(title, text, Color(1.0, 0.85, 0.4)))
	_find_card = FindCard.new()
	add_child(_find_card)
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

	# Verbleibende Krümel
	if not Game.fields.is_empty():
		_crumbs.text = tr("HUD_CRUMBS_LEFT") % NumberFormat.format(Game.total_remaining())

	# Kein Text-Tutorial: Nur ein pulsierendes "Klick!", bis der erste Krümel gesammelt ist.
	_click_hint.visible = Game.crumbs_collected <= 0.0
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
	_boost.text = "   ·   ".join(PackedStringArray(parts))
