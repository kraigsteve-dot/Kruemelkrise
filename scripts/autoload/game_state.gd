extends Node
## Globaler Spielzustand (Autoload "Game").
## Hält Geld, Beutel, Upgrade-Stufen und alle daraus berechneten Werte,
## kümmert sich um Helfer, Boosts sowie Speichern und Laden.
## Upgrades sind datengetrieben: res://data/upgrades.json

signal money_changed(money: float)
signal bag_changed(amount: int, capacity: int)
signal upgrade_bought(id: String, level: int)
signal stats_changed
signal paid_out(amount: float)
signal crumbs_collected_changed(collected: float)
signal player_collected(amount: int)
signal bag_filled
signal bag_emptied(earned: float)
signal boost_activated(boost: String)
signal item_found(id: String, value: float)
signal gold_found(count: int, value: float)
signal locale_changed
signal game_saved

const UPGRADES_PATH: String = "res://data/upgrades.json"
const FINDS_PATH: String = "res://data/finds.json"
const SAVE_PATH: String = "user://kruemelkrise_save.json"
const SAVE_VERSION: int = 1
const AUTOSAVE_INTERVAL: float = 30.0
const SUPPORTED_LOCALES: Array[String] = ["de", "en"]

# --- Daten ---
var upgrades: Array = []          # Array von Dictionaries aus der JSON-Datei
var upgrade_by_id: Dictionary = {}
var finds: Array = []              # Bonusfunde aus finds.json
var find_chance_per_crumb: float = 0.0
var _find_weight_total: float = 0.0

# --- Spielstand ---
var levels: Dictionary = {}       # id -> Stufe (int)
var money: float = 0.0
var bag: int = 0
var crumbs_collected: float = 0.0
var play_time: float = 0.0
var locale: String = "de"
## Zähler für Statistik und Erfolge (siehe get_stat()).
var stats: Dictionary = {}
var found_items: Dictionary = {}   # Fund-ID -> Anzahl
var unlocked_achievements: Dictionary = {}   # Erfolg-ID -> true

# --- Abgeleitete Werte (werden in _recompute() gesetzt) ---
var tool_id: String = "W0"
var tool_mode: String = "click"   # "click" oder "vacuum"
var per_action: int = 1
var tool_radius: float = 0.25
var vacuum_rate: float = 0.0      # Krümel pro Sekunde
var bag_base: int = 20
var bag_capacity: int = 20
var portal_bag: bool = false
var auto_empty: bool = false
var has_chute: bool = false
var has_second_bin: bool = false
var bin_closer: bool = false
var crumb_value: float = 1.0
var payout_bonus: float = 1.0
var move_speed_mult: float = 1.0
var helper_rate: float = 0.0
var has_turbo: bool = false
var has_espresso: bool = false
var has_mother_in_law: bool = false
var bonus_find_mult: float = 1.0
var has_flea_market: bool = false
var gold_chance: float = 0.0

# --- Boosts ---
var turbo_time_left: float = 0.0
var turbo_cooldown_left: float = 0.0
var espresso_time_left: float = 0.0
var espresso_cooldown_left: float = 0.0
var mother_timer: float = 0.0
var mother_time_left: float = 0.0

# --- Welt ---
var crumb_field: CrumbField = null  # meldet sich selbst an
var near_bins: int = 0            # Anzahl Mülleimer in Reichweite
var ui_open: bool = false         # Shop offen -> Spieler steuert nicht
var pending_field_state: Array = []

var _helper_accum: float = 0.0
var _autosave_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_upgrades()
	_load_finds()
	_reset_state()
	if not load_game():
		_apply_default_locale()
	_recompute()


# ---------------------------------------------------------------------------
# Upgrades
# ---------------------------------------------------------------------------

func _load_upgrades() -> void:
	var file: FileAccess = FileAccess.open(UPGRADES_PATH, FileAccess.READ)
	if file == null:
		push_error("Upgrades konnten nicht geladen werden: %s" % UPGRADES_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("upgrades.json ist kein gültiges JSON-Objekt.")
		return
	var data: Dictionary = parsed
	upgrades = data.get("upgrades", [])
	upgrade_by_id.clear()
	for u in upgrades:
		upgrade_by_id[String(u["id"])] = u


func _load_finds() -> void:
	var file: FileAccess = FileAccess.open(FINDS_PATH, FileAccess.READ)
	if file == null:
		push_error("Bonusfunde konnten nicht geladen werden: %s" % FINDS_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("finds.json ist kein gültiges JSON-Objekt.")
		return
	var data: Dictionary = parsed
	finds = data.get("finds", [])
	find_chance_per_crumb = float(data.get("find_chance_per_crumb", 0.0))
	_find_weight_total = 0.0
	for f in finds:
		_find_weight_total += float(f["weight"])


func get_level(id: String) -> int:
	return int(levels.get(id, 0))


func get_max_level(id: String) -> int:
	return int(upgrade_by_id[id]["max_level"])


func get_cost(id: String) -> float:
	var u: Dictionary = upgrade_by_id[id]
	var base: float = float(u["base_cost"])
	var factor: float = float(u["cost_factor"])
	return base * pow(factor, get_level(id))


func is_implemented(id: String) -> bool:
	return bool(upgrade_by_id[id].get("implemented", true))


func is_maxed(id: String) -> bool:
	return get_level(id) >= get_max_level(id)


## Voraussetzung erfüllt und noch nicht ausgebaut.
func is_available(id: String) -> bool:
	if not upgrade_by_id.has(id) or is_maxed(id):
		return false
	var req: Variant = upgrade_by_id[id].get("requires")
	if req != null and String(req) != "" and get_level(String(req)) <= 0:
		return false
	return true


func can_buy(id: String) -> bool:
	return is_available(id) and is_implemented(id) and money >= get_cost(id)


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	money -= get_cost(id)
	levels[id] = get_level(id) + 1
	_add_stat("upgrades_bought", 1)
	_recompute()
	money_changed.emit(money)
	upgrade_bought.emit(id, get_level(id))
	return true


func upgrade_name(id: String) -> String:
	return tr("UPG_%s_NAME" % id)


func upgrade_desc(id: String) -> String:
	return tr("UPG_%s_DESC" % id)


func upgrade_gag(id: String) -> String:
	return tr("UPG_%s_GAG" % id)


# ---------------------------------------------------------------------------
# Abgeleitete Werte
# ---------------------------------------------------------------------------

func _recompute() -> void:
	var best_tier: int = -1
	var best_click_tier: int = -1
	tool_mode = "click"
	per_action = 1
	tool_radius = 0.25
	vacuum_rate = 0.0
	var rate_mult: float = 1.0
	var suction_pct: float = 0.0
	var radius_pct: float = 0.0
	bag_base = 20
	var bag_pct: float = 0.0
	var bag_mult: float = 1.0
	portal_bag = false
	auto_empty = false
	has_chute = false
	has_second_bin = false
	bin_closer = false
	var value_mult: float = 1.0
	var value_pct: float = 0.0
	var income_pct: float = 0.0
	payout_bonus = 1.0
	var move_pct: float = 0.0
	var people: float = 0.0
	var robots: float = 0.0
	var drones: float = 0.0
	var robot_mult: float = 1.0
	var all_helper_mult: float = 1.0
	var machine_mult: float = 1.0
	has_turbo = false
	has_espresso = false
	has_mother_in_law = false
	bonus_find_mult = 1.0
	has_flea_market = false
	gold_chance = 0.0

	for u in upgrades:
		var id: String = String(u["id"])
		var lvl: int = get_level(id)
		if lvl <= 0:
			continue
		var e: Dictionary = u["effect"]
		match String(e["type"]):
			"tool":
				var tier: int = int(e["tier"])
				if tier > best_tier:
					best_tier = tier
					tool_id = id
				if String(e["mode"]) == "click" and tier > best_click_tier:
					best_click_tier = tier
					per_action = int(e["per_action"])
					tool_radius = float(e["radius"])
				if e.has("rate"):
					vacuum_rate = float(e["rate"])
				if e.has("rate_mult"):
					rate_mult *= float(e["rate_mult"])
			"suction_rate_pct":
				suction_pct += float(e["value"]) * lvl
			"suction_radius_pct":
				radius_pct += float(e["value"]) * lvl
			"move_speed_pct", "speed_pct":
				move_pct += float(e["value"]) * lvl
			"turbo":
				has_turbo = true
			"bag_base":
				bag_base = maxi(bag_base, int(e["value"]))
			"bag_pct":
				bag_pct += float(e["value"]) * lvl
			"bag_mult":
				bag_mult *= float(e["value"])
			"bin_closer":
				bin_closer = true
			"second_bin":
				has_second_bin = true
			"chute":
				has_chute = true
			"auto_empty":
				auto_empty = true
			"portal_bag":
				portal_bag = true
			"helper":
				var amount: float = float(e["rate"]) * lvl
				match String(e["group"]):
					"people":
						people += amount
					"robots":
						robots += amount
					"drones":
						drones += amount
			"helper_mult":
				match String(e["group"]):
					"robots":
						robot_mult *= float(e["value"])
					"all":
						all_helper_mult *= float(e["value"])
					"machines":
						machine_mult *= float(e["value"])
			"value_mult":
				value_mult *= float(e["value"])
			"value_pct":
				value_pct += float(e["value"]) * lvl
			"income_pct":
				income_pct += float(e["value"]) * lvl
			"payout_pct":
				payout_bonus += float(e["value"]) * lvl
			"espresso":
				has_espresso = true
			"mother_in_law":
				has_mother_in_law = true
			"bonus_pct":
				bonus_find_mult += float(e["value"]) * lvl
			"flea_market":
				has_flea_market = true
			"gold_chance":
				gold_chance += float(e["value"]) * lvl

	# Werkzeug
	if vacuum_rate > 0.0:
		tool_mode = "vacuum"
		vacuum_rate *= rate_mult * (1.0 + suction_pct)
		# Größere Maschinen haben einen größeren Saugkopf.
		tool_radius = 0.5 * (1.0 + 0.06 * maxf(0.0, float(best_tier - 3)))
		if tool_id == "W10":
			tool_radius *= 4.0
	tool_radius *= (1.0 + radius_pct)

	# Beutel: Saugerbeutel ersetzt Hosentasche/Eimer, sobald ein Sauger da ist.
	if tool_mode == "vacuum":
		bag_base = maxi(bag_base, 200)
	bag_capacity = int(round(bag_base * (1.0 + bag_pct) * bag_mult))
	if bag > bag_capacity and not portal_bag:
		bag = bag_capacity

	crumb_value = value_mult * (1.0 + value_pct) * (1.0 + income_pct)
	move_speed_mult = 1.0 + move_pct
	helper_rate = (people + (robots * robot_mult + drones) * machine_mult) * all_helper_mult

	stats_changed.emit()
	bag_changed.emit(bag, bag_capacity)


## Aktueller Geldwert pro Krümel inkl. Event-Boni.
func current_crumb_value() -> float:
	var v: float = crumb_value
	if mother_time_left > 0.0:
		v *= 2.0
	return v


func current_vacuum_rate() -> float:
	var r: float = vacuum_rate
	if turbo_time_left > 0.0:
		r *= 5.0
	return r


func current_move_mult() -> float:
	var m: float = move_speed_mult
	if espresso_time_left > 0.0:
		m *= 1.5
	return m


func bag_name_key() -> String:
	if tool_mode == "vacuum":
		return "BAG_NAME_BAG"
	if get_level("B1") > 0:
		return "BAG_NAME_BUCKET"
	return "BAG_NAME_POCKET"


# ---------------------------------------------------------------------------
# Sammeln und Auszahlen
# ---------------------------------------------------------------------------

func bag_space() -> int:
	if portal_bag:
		return 1_000_000_000
	return maxi(0, bag_capacity - bag)


func is_bag_full() -> bool:
	return not portal_bag and bag >= bag_capacity


## Fügt gesammelte Krümel hinzu. Mit Portal-Beutel wird sofort ausgezahlt.
func add_crumbs(amount: int) -> void:
	if amount <= 0:
		return
	crumbs_collected += amount
	crumbs_collected_changed.emit(crumbs_collected)
	_roll_gold(amount)
	_roll_finds(amount)
	if portal_bag:
		_pay(amount)
		return
	bag += amount
	bag_changed.emit(bag, bag_capacity)
	if is_bag_full():
		if auto_empty:
			empty_bag()
		else:
			_add_stat("bag_filled", 1)
			bag_filled.emit()


func can_empty_here() -> bool:
	return bag > 0 and (near_bins > 0 or has_chute or auto_empty)


func empty_bag() -> void:
	if bag <= 0:
		return
	var amount: int = bag
	bag = 0
	var earned: float = _pay(amount)
	bag_changed.emit(bag, bag_capacity)
	_add_stat("bag_emptied", 1)
	bag_emptied.emit(earned)


func _pay(crumbs: int) -> float:
	var earned: float = crumbs * current_crumb_value() * payout_bonus
	money += earned
	_add_stat("total_earned", earned)
	money_changed.emit(money)
	paid_out.emit(earned)
	return earned


## Zufällige Anzahl Treffer bei `n` Versuchen mit Wahrscheinlichkeit `p` (Erwartungswert n*p).
func _random_hits(n: int, p: float) -> int:
	var expected: float = n * p
	var hits: int = int(floor(expected))
	if randf() < expected - hits:
		hits += 1
	return hits


## Glückssocke: Goldkrümel bringen das 25-Fache (24 extra, einer steckt schon im Beutel).
func _roll_gold(amount: int) -> void:
	if gold_chance <= 0.0:
		return
	var count: int = _random_hits(amount, gold_chance)
	if count <= 0:
		return
	var bonus: float = count * 24.0 * current_crumb_value() * payout_bonus
	money += bonus
	_add_stat("gold_crumbs", count)
	_add_stat("total_earned", bonus)
	money_changed.emit(money)
	gold_found.emit(count, bonus)


## Bonusfunde beim Sammeln. Münzen und Pfand zahlen immer, Müll nur mit Flohmarktstand.
func _roll_finds(amount: int) -> void:
	if finds.is_empty() or find_chance_per_crumb <= 0.0:
		return
	var count: int = mini(_random_hits(amount, find_chance_per_crumb), 3)
	for i in count:
		var pick: float = randf() * _find_weight_total
		var chosen: Dictionary = finds[0]
		for f in finds:
			pick -= float(f["weight"])
			if pick <= 0.0:
				chosen = f
				break
		var id: String = String(chosen["id"])
		var kind: String = String(chosen["kind"])
		var value: float = 0.0
		if kind != "junk" or has_flea_market:
			value = float(chosen["crumb_value"]) * current_crumb_value() * payout_bonus
			if kind == "coin" or kind == "deposit":
				value *= bonus_find_mult
		found_items[id] = int(found_items.get(id, 0)) + 1
		_add_stat("finds", 1)
		if value > 0.0:
			money += value
			_add_stat("total_earned", value)
			money_changed.emit(money)
		item_found.emit(id, value)


func _add_stat(stat: String, amount: float) -> void:
	stats[stat] = float(stats.get(stat, 0.0)) + amount


## Einheitlicher Zugriff auf alle Zähler (für Erfolge und Statistik).
func get_stat(stat: String, key: Variant = null) -> float:
	match stat:
		"crumbs":
			return crumbs_collected
		"play_time":
			return play_time
		"upgrade":
			return float(get_level(String(key)))
		"find":
			return float(found_items.get(String(key), 0))
	return float(stats.get(stat, 0.0))


## Wird vom Spieler bei jedem Handklick aufgerufen.
func register_click() -> void:
	_add_stat("clicks", 1)


# ---------------------------------------------------------------------------
# Boosts
# ---------------------------------------------------------------------------

func turbo_cooldown_total() -> float:
	return maxf(10.0, 60.0 - 5.0 * get_level("S4"))


func activate_turbo() -> bool:
	if not has_turbo or turbo_cooldown_left > 0.0 or tool_mode != "vacuum":
		return false
	turbo_time_left = 5.0
	turbo_cooldown_left = turbo_cooldown_total()
	_add_stat("turbo_used", 1)
	boost_activated.emit("turbo")
	return true


func activate_espresso() -> bool:
	if not has_espresso or espresso_cooldown_left > 0.0:
		return false
	espresso_time_left = 30.0 + 10.0 * (get_level("X1") - 1)
	espresso_cooldown_left = 180.0
	_add_stat("espresso_used", 1)
	boost_activated.emit("espresso")
	return true


# ---------------------------------------------------------------------------
# Laufender Betrieb
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	play_time += delta

	turbo_time_left = maxf(0.0, turbo_time_left - delta)
	turbo_cooldown_left = maxf(0.0, turbo_cooldown_left - delta)
	espresso_time_left = maxf(0.0, espresso_time_left - delta)
	espresso_cooldown_left = maxf(0.0, espresso_cooldown_left - delta)

	if has_mother_in_law:
		if mother_time_left > 0.0:
			mother_time_left = maxf(0.0, mother_time_left - delta)
		else:
			mother_timer += delta
			if mother_timer >= 600.0:
				mother_timer = 0.0
				mother_time_left = 60.0
				_add_stat("mother_events", 1)
				boost_activated.emit("mother_in_law")

	# Helfer sammeln direkt vom Teppich und liefern sofort ab (kein Beutel).
	if helper_rate > 0.0 and crumb_field != null:
		_helper_accum += helper_rate * delta
		var whole: int = int(_helper_accum)
		if whole > 0:
			_helper_accum -= whole
			var taken: int = crumb_field.take_random(whole)
			if taken > 0:
				crumbs_collected += taken
				crumbs_collected_changed.emit(crumbs_collected)
				_pay(taken)

	_autosave_timer += delta
	if _autosave_timer >= AUTOSAVE_INTERVAL:
		_autosave_timer = 0.0
		save_game()


func _unhandled_input(event: InputEvent) -> void:
	# Test-Hilfe nur in Debug-Builds: F8 gibt Geld.
	if OS.is_debug_build() and event.is_action_pressed("debug_money"):
		money = maxf(money * 10.0, money + 1000.0)
		money_changed.emit(money)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


# ---------------------------------------------------------------------------
# Sprache
# ---------------------------------------------------------------------------

func _apply_default_locale() -> void:
	var os_lang: String = OS.get_locale_language()
	set_locale("de" if os_lang == "de" else "en")


func set_locale(new_locale: String) -> void:
	if not SUPPORTED_LOCALES.has(new_locale):
		new_locale = "en"
	locale = new_locale
	TranslationServer.set_locale(locale)
	locale_changed.emit()


func toggle_locale() -> void:
	set_locale("en" if locale == "de" else "de")


# ---------------------------------------------------------------------------
# Speichern / Laden
# ---------------------------------------------------------------------------

func _reset_state() -> void:
	levels.clear()
	levels["W0"] = 1
	levels["B0"] = 1
	money = 0.0
	bag = 0
	crumbs_collected = 0.0
	play_time = 0.0
	turbo_time_left = 0.0
	turbo_cooldown_left = 0.0
	espresso_time_left = 0.0
	espresso_cooldown_left = 0.0
	mother_timer = 0.0
	mother_time_left = 0.0
	pending_field_state = []
	stats = {}
	found_items = {}
	unlocked_achievements = {}


func save_game() -> void:
	var data: Dictionary = {
		"version": SAVE_VERSION,
		"money": money,
		"bag": bag,
		"levels": levels,
		"crumbs_collected": crumbs_collected,
		"play_time": play_time,
		"locale": locale,
		"stats": stats,
		"found_items": found_items,
		"achievements": unlocked_achievements,
	}
	if crumb_field != null:
		data["field"] = Array(crumb_field.get_state())
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Spielstand konnte nicht gespeichert werden.")
		return
	file.store_string(JSON.stringify(data))
	game_saved.emit()


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Spielstand ist beschädigt und wird ignoriert.")
		return false
	var data: Dictionary = parsed
	_reset_state()
	money = float(data.get("money", 0.0))
	bag = int(data.get("bag", 0))
	crumbs_collected = float(data.get("crumbs_collected", 0.0))
	play_time = float(data.get("play_time", 0.0))
	var saved_levels: Dictionary = data.get("levels", {})
	for key in saved_levels:
		var id: String = String(key)
		if upgrade_by_id.has(id):
			levels[id] = int(saved_levels[key])
	pending_field_state = data.get("field", [])
	stats = data.get("stats", {})
	found_items = data.get("found_items", {})
	unlocked_achievements = data.get("achievements", {})
	set_locale(String(data.get("locale", "de")))
	return true


## Löscht den Spielstand und startet die Szene neu.
func reset_game() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	_reset_state()
	_recompute()
	money_changed.emit(money)
	crumb_field = null
	near_bins = 0
	ui_open = false
	get_tree().reload_current_scene()


## Wird vom Krümelfeld beim Start abgeholt.
func consume_field_state() -> Array:
	var state: Array = pending_field_state
	pending_field_state = []
	return state
