class_name GoalPanel
extends PanelContainer
## Zielanzeige oben rechts: nächstes Werkzeug mit Fortschrittsbalken,
## nächste Zone mit Sauberkeits-Schwelle und wie sauber der Raum schon ist.
## So weiß man immer, worauf man hinarbeitet (ohne Text-Tutorial).

const TOOL_CHAIN: Array[String] = ["W1", "W2", "W3", "W4", "W4b", "W5", "W6", "W7", "W8", "W9", "W10"]
const ZONE_CHAIN: Array[String] = ["Z1", "Z2", "Z3", "Z4", "Z5"]

var _title: Label
var _goal: Label
var _bar: ProgressBar
var _zone: Label
var _clean: Label
var _timer: float = 0.0
var _total_crumbs: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.07, 0.05, 0.55)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(10)
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(320, 0)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_title = _label(14, Color(1.0, 0.75, 0.4))
	box.add_child(_title)
	_goal = _label(20, Color(1, 0.97, 0.9))
	box.add_child(_goal)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 10)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.75, 0.3)
	fill.set_corner_radius_all(4)
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.15)
	bg.set_corner_radius_all(4)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.add_theme_stylebox_override("background", bg)
	box.add_child(_bar)
	_zone = _label(14, Color(0.8, 0.9, 1.0))
	_zone.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_zone)
	_clean = _label(14, Color(0.75, 1.0, 0.75))
	box.add_child(_clean)
	_refresh()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.25
		_refresh()


func _refresh() -> void:
	# Nächstes Werkzeug
	var next_tool: String = ""
	for id in TOOL_CHAIN:
		if Game.get_level(id) <= 0:
			next_tool = id
			break
	if next_tool == "":
		_title.text = tr("GOAL_DONE_TITLE")
		_goal.text = tr("GOAL_DONE")
		_bar.visible = false
	else:
		var cost: float = Game.get_cost(next_tool)
		_title.text = tr("GOAL_TITLE")
		_goal.text = Game.upgrade_name(next_tool)
		_bar.visible = true
		_bar.max_value = 1.0
		_bar.value = clampf(Game.money / maxf(cost, 1.0), 0.0, 1.0)
		_title.text = tr("GOAL_TITLE") + "  ·  " + tr("GOAL_COST") % [NumberFormat.format(Game.money), NumberFormat.format(cost)]

	# Nächste Zone
	var next_zone: String = ""
	for id in ZONE_CHAIN:
		if Game.get_level(id) <= 0:
			next_zone = id
			break
	if next_zone == "":
		_zone.text = tr("GOAL_RING") if Game.ring_state == "hidden" else ""
	else:
		var gate: float = Game.gate_of(next_zone)
		var pct: int = int(clampf(Game.crumbs_collected / maxf(gate, 1.0), 0.0, 1.0) * 100.0)
		_zone.text = tr("GOAL_ZONE") % [Game.zone_display_name(int(next_zone.substr(1))), NumberFormat.format(gate), pct]

	# Sauberkeit
	# Jedes Mal neu zählen: Die Zonenfelder melden sich erst nach dem HUD an.
	_total_crumbs = 0.0
	for id in Game.fields:
		var f: CrumbField = Game.fields[id]
		_total_crumbs += float(f.initial_per_cell * f.counts.size())
	if _total_crumbs > 0.0:
		var clean: float = (1.0 - float(Game.total_remaining()) / _total_crumbs) * 100.0
		var clean_text: String = "%.1f" % clean if clean < 10.0 else "%d" % int(clean)
		if NumberFormat.is_german():
			clean_text = clean_text.replace(".", ",")
		_clean.text = tr("GOAL_CLEAN") % clean_text


func _label(size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
