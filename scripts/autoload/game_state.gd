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
signal ring_revealed(world_pos: Vector3)
signal ring_found
signal event_toast(title: String, text: String)   # kurze Meldung oben (Keks, Robbie …)

const UPGRADES_PATH: String = "res://data/upgrades.json"
const FINDS_PATH: String = "res://data/finds.json"
const SAVE_PATH: String = "user://kruemelkrise_save.json"
const SAVE_VERSION: int = 2
const MAIN_SCENE: String = "res://scenes/main.tscn"
const MENU_SCENE: String = "res://ui/main_menu.tscn"
const PROPOSAL_SCENE: String = "res://scenes/proposal.tscn"
## Ring gilt als freigelegt, wenn sein Feld auf diesen Anteil leer gesaugt ist.
const CHUTE_KEEP: float = 0.7   # Müllrutsche/automatisch leeren: 30 % gehen verloren
const DEV_MONEY: float = 1.0e15
const RING_REVEAL_FILL: float = 0.35
## ... oder wenn die Spielfigur gezielt so viele Krümel genau aus diesem Feld saugt.
## So lohnt sich die Suche: Wer die richtige Stelle findet, hat den Ring in ca. 1 Minute.
const RING_PLAYER_REVEAL: int = 1500
## Der erste Fund kommt garantiert früh (zeigt ohne Text, dass es Funde gibt).
const FIRST_FIND_AT: float = 120.0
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
var bag_units: float = 0.0         # Wert-Einheiten im Beutel (Zonen-Krümel zählen 2ⁿ-fach)
var crumbs_collected: float = 0.0
var play_time: float = 0.0
var locale: String = "de"
## Zähler für Statistik und Erfolge (siehe get_stat()).
var stats: Dictionary = {}
var found_items: Dictionary = {}   # Fund-ID -> Anzahl
var unlocked_achievements: Dictionary = {}   # Erfolg-ID -> true
var ring_zone: int = 3             # Zone, in der der Ring liegt (3–5)
var ring_cell: int = -1            # Feld-Index im Zonenfeld, -1 = noch nicht ausgelost
var ring_state: String = "hidden"  # hidden / visible / found
var ring_position: Vector3 = Vector3.ZERO
var ring_player_taken: int = 0     # von der Spielfigur gezielt aus dem Ring-Feld gesaugt

# --- Abgeleitete Werte (werden in _recompute() gesetzt) ---
var tool_id: String = "W0"
var dev_mode: bool = false         # Dev-Modus aus dem Hauptmenü: speichert nichts
var dev_infinite_money: bool = false
var dev_tool_override: String = "" # Dev-Modus: gezeigtes Werkzeug ("" = nach Käufen)
var dev_speed: float = 1.0
var _silent_recompute: bool = false
var dev_free_cam: bool = false       # Dev-Modus: freie Kamera für Trailer-Aufnahmen
var dev_hide_hud: bool = false       # Dev-Modus: alle Anzeigen aus          # Dev-Modus: schneller laufen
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
var bin_reach_mult: float = 1.0     # Wurfarm: Mülleimer-Reichweite
var dog_rate: float = 0.0           # Leihhund Bello: frisst so viele Krümel pro Sekunde (kein Geld)
var dog_radius: float = 0.0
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
var gold_mult: float = 1.0          # Opas Lupe: Goldkrümel-Chance ×1,5
# Suchwerkzeuge (Ringsuche)
var flashlight_range: float = 0.0   # Ring blitzt auf, wenn man so nah an ihn heranzielt (m)
var detector_range: float = 0.0     # Metalldetektor piept, wenn der Ring so nah ist (m)
var detector_filter: bool = false   # Ringfilter: keine Fehlalarme mehr
var psychic_level: int = 0          # Hellseherin: schließt so viele Ring-Zonen aus
var has_sniffer: bool = false       # Spürhund Rex: Pfeil Richtung Ring
var xray_range: float = 0.0         # Röntgenbrille: Ring durch Krümel sichtbar (m)

# --- Boosts ---
var turbo_time_left: float = 0.0
var turbo_cooldown_left: float = 0.0
var espresso_time_left: float = 0.0
var espresso_cooldown_left: float = 0.0
var mother_timer: float = 0.0
var mother_time_left: float = 0.0
var cookie_time_left: float = 0.0   # Goldener Keks: doppeltes Geld
var income_per_min: float = 0.0     # geglättetes Einkommen (für Keks- und Robbie-Belohnungen, Statistik)
var player_sucking: bool = false    # Spielfigur saugt gerade (für Effekte)
## Saugrausch: wer ohne Pause saugt, bekommt alle 10 s +10 % Krümelwert (max. 3 Stufen).
const RUSH_STEP: float = 10.0
const RUSH_GAP: float = 2.5
const RUSH_MAX: int = 3
var rush_time: float = 0.0
var rush_level: int = 0
var _rush_idle: float = 99.0
var tool_tier: int = 0              # Stufe des besten Werkzeugs (8 = Laubsauger, 10 = Triebwerk, 11 = Schwarzes Loch)
var stuck_robbie_nearby: bool = false
var _income_window: float = 0.0
var _income_timer: float = 0.0

# --- Welt ---
var crumb_field: CrumbField = null  # großer Teppich, meldet sich selbst an
var fields: Dictionary = {}        # field_id -> CrumbField (Teppich + Zonen)
var playing: bool = false          # true, solange das Wohnzimmer läuft (nicht im Menü)
var aim_hint: String = ""          # Hinweis für das HUD, z. B. gesperrte Zone
var ring_nearby: bool = false      # Spieler steht am freigelegten Ring
var near_bins: int = 0            # Anzahl Mülleimer in Reichweite
var ui_open: bool = false         # Shop offen -> Spieler steuert nicht
var pending_field_state: Dictionary = {}   # field_id -> Array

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


## Zonen brauchen zusätzlich genug gesaugte Krümel (Sauberkeit).
func gate_reached(id: String) -> bool:
	var effect: Dictionary = upgrade_by_id[id].get("effect", {})
	return crumbs_collected >= float(effect.get("gate", 0))


func gate_of(id: String) -> float:
	var effect: Dictionary = upgrade_by_id[id].get("effect", {})
	return float(effect.get("gate", 0))


func can_buy(id: String) -> bool:
	return is_available(id) and is_implemented(id) and gate_reached(id) and money >= get_cost(id)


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
	tool_id = "W0"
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
	bin_reach_mult = 1.0
	dog_rate = 0.0
	dog_radius = 0.0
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
	gold_mult = 1.0
	flashlight_range = 0.0
	detector_range = 0.0
	detector_filter = false
	psychic_level = 0
	has_sniffer = false
	xray_range = 0.0

	var override_tier: int = -2
	if dev_tool_override != "":
		override_tier = -1
		if upgrade_by_id.has(dev_tool_override):
			override_tier = int(upgrade_by_id[dev_tool_override]["effect"].get("tier", -1))
	for u in upgrades:
		var id: String = String(u["id"])
		var lvl: int = get_level(id)
		var e: Dictionary = u["effect"]
		# Dev-Modus: Werkzeug direkt wählen (alle Werkzeuge bis zu dieser Stufe gelten als gekauft).
		if override_tier > -2 and String(e["type"]) == "tool":
			lvl = 1 if int(e["tier"]) <= override_tier else 0
		if lvl <= 0:
			continue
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
			"bin_reach":
				bin_reach_mult += float(e["value"]) * lvl
			"dog":
				dog_rate = float(e["rate"])
				dog_radius = float(e["radius"])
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
			"magnifier":
				gold_mult = 1.5
			"flashlight":
				flashlight_range += float(e["value"]) * lvl
			"detector":
				detector_range += float(e["range"])
			"ring_filter":
				detector_filter = true
				detector_range += float(e["range"]) * lvl
			"psychic":
				psychic_level = lvl
			"sniffer":
				has_sniffer = true
			"xray":
				xray_range = float(e["range"])

	# Werkzeug
	if vacuum_rate > 0.0:
		tool_mode = "vacuum"
		# Größerer Saugkopf erfasst mehr Fläche auf einmal: Radius-Bonus zählt auch für die Saugrate.
		vacuum_rate *= rate_mult * (1.0 + suction_pct) * (1.0 + radius_pct)
		# Größere Maschinen haben einen größeren Saugkopf.
		tool_radius = 0.5 * (1.0 + 0.12 * maxf(0.0, float(best_tier - 3)))
		if tool_id == "W10":
			tool_radius *= 4.0
	tool_radius *= (1.0 + radius_pct)
	tool_tier = maxi(best_tier, 0)

	# Beutel: Saugerbeutel ersetzt Hosentasche/Eimer, sobald ein Sauger da ist.
	if tool_mode == "vacuum":
		bag_base = maxi(bag_base, 200)
	bag_capacity = int(round(bag_base * (1.0 + bag_pct) * bag_mult))
	if bag > bag_capacity and not portal_bag:
		bag = bag_capacity

	crumb_value = value_mult * (1.0 + value_pct) * (1.0 + income_pct)
	move_speed_mult = 1.0 + move_pct
	helper_rate = (people + (robots * robot_mult + drones) * machine_mult) * all_helper_mult

	if _silent_recompute:
		return
	stats_changed.emit()
	bag_changed.emit(bag, bag_capacity)


## Spielfigur hat gerade mit dem Sauger etwas eingesaugt (für den Saugrausch).
func note_player_collect() -> void:
	_rush_idle = 0.0


func _update_rush(delta: float) -> void:
	_rush_idle += delta
	if tool_mode != "vacuum" or _rush_idle > RUSH_GAP:
		if rush_level > 0 or rush_time > 0.0:
			rush_time = 0.0
			rush_level = 0
		return
	rush_time += delta
	var lvl: int = mini(RUSH_MAX, int(rush_time / RUSH_STEP))
	if lvl > rush_level:
		_add_stat("rush_reached", 1)
	rush_level = lvl


## Einfache Merker im Spielstand (Tutorial-Schritt, gelesene Nachrichten).
func get_flag(key: String) -> int:
	return int(stats.get("flag_" + key, 0))


func set_flag(key: String, value: int = 1) -> void:
	stats["flag_" + key] = value


## Wie viele Upgrades man gerade kaufen kann (für den Shop-Hinweis im HUD).
func buyable_count() -> int:
	var n: int = 0
	for u in upgrades:
		var id: String = String(u["id"])
		if id == "B9" or not is_implemented(id):
			continue
		if can_buy(id):
			n += 1
	return n


## Anzeigename einer Zone (1–5).
func zone_display_name(zone: int) -> String:
	return tr("ZONE_NAME_%d" % zone)


## Kennzahlen für die Kaufvorschau im Shop.
func key_stats() -> Dictionary:
	return {
		"rate": vacuum_rate if tool_mode == "vacuum" else 0.0,
		"per_click": float(per_action) if tool_mode == "click" else 0.0,
		"radius": tool_radius,
		"bag": float(bag_capacity),
		"speed": move_speed_mult,
		"helpers": helper_rate,
		"value": crumb_value,
		"reach": bin_reach_mult,
		"dog": dog_rate,
	}


## Was ändert sich, wenn man `id` eine Stufe weiter kauft? [vorher, nachher] als Kennzahlen.
## Rechnet nur durch, ändert nichts am Spielstand und sendet keine Signale.
func preview_stats(id: String) -> Array:
	var before: Dictionary = key_stats()
	if not upgrade_by_id.has(id) or is_maxed(id):
		return [before, before]
	var keep_levels: Dictionary = levels.duplicate()
	var keep_bag: int = bag
	var keep_tool: String = tool_id
	levels[id] = get_level(id) + 1
	_silent_recompute = true
	_recompute()
	var after: Dictionary = key_stats()
	levels = keep_levels
	_recompute()
	_silent_recompute = false
	bag = keep_bag
	tool_id = keep_tool
	return [before, after]


## Aktueller Geldwert pro Krümel inkl. Event-Boni.
func current_crumb_value() -> float:
	var v: float = crumb_value * (1.0 + 0.1 * rush_level)
	if mother_time_left > 0.0:
		v *= 2.0
	if cookie_time_left > 0.0:
		v *= 2.0
	return v


func current_vacuum_rate() -> float:
	var r: float = vacuum_rate
	if turbo_time_left > 0.0:
		r *= 5.0
	return r


func current_move_mult() -> float:
	var m: float = move_speed_mult * dev_speed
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


## Wertfaktor eines Krümels aus Zone n.
static func zone_factor(zone: int) -> float:
	return pow(2.0, float(maxi(zone, 0)))


func is_zone_unlocked(zone: int) -> bool:
	return zone <= 0 or get_level("Z%d" % zone) > 0


## Fügt gesammelte Krümel hinzu. Mit Portal-Beutel wird sofort ausgezahlt.
func add_crumbs(amount: int, zone: int = 0) -> void:
	if amount <= 0:
		return
	crumbs_collected += amount
	crumbs_collected_changed.emit(crumbs_collected)
	_roll_gold(amount)
	_roll_finds(amount)
	var units: float = amount * zone_factor(zone)
	if portal_bag:
		_pay(units)
		return
	bag += amount
	bag_units += units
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
	var units: float = bag_units if bag_units > 0.0 else float(bag)
	# Fern vom Mülleimer (Rutsche oder automatisch) gibt es nur einen Teil.
	if near_bins <= 0:
		units *= CHUTE_KEEP
	bag = 0
	bag_units = 0.0
	var earned: float = _pay(units)
	bag_changed.emit(bag, bag_capacity)
	_add_stat("bag_emptied", 1)
	bag_emptied.emit(earned)


func _pay(units: float) -> float:
	var earned: float = units * current_crumb_value() * payout_bonus
	money += earned
	_income_window += earned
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
	var count: int = _random_hits(amount, minf(gold_chance * gold_mult, 1.0))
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
	if get_stat("finds") <= 0.0 and crumbs_collected >= FIRST_FIND_AT:
		_give_find(finds[0])   # 10-Cent-Münze
		return
	var chance: float = find_chance_per_crumb * (2.0 if has_flea_market else 1.0)
	var count: int = mini(_random_hits(amount, chance), 3)
	for i in count:
		var pick: float = randf() * _find_weight_total
		var chosen: Dictionary = finds[0]
		for f in finds:
			pick -= float(f["weight"])
			if pick <= 0.0:
				chosen = f
				break
		_give_find(chosen)


func _give_find(chosen: Dictionary) -> void:
	var id: String = String(chosen["id"])
	# Jeder Fund bringt Geld (Münzen direkt, Pfand und Trödel werden verkauft).
	var value: float = float(chosen["crumb_value"]) * current_crumb_value() * payout_bonus * bonus_find_mult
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
	if get_tree().paused or not playing:
		return
	play_time += delta

	turbo_time_left = maxf(0.0, turbo_time_left - delta)
	turbo_cooldown_left = maxf(0.0, turbo_cooldown_left - delta)
	espresso_time_left = maxf(0.0, espresso_time_left - delta)
	espresso_cooldown_left = maxf(0.0, espresso_cooldown_left - delta)
	cookie_time_left = maxf(0.0, cookie_time_left - delta)
	_update_rush(delta)

	# Einkommen pro Minute, alle 5 s geglättet
	_income_timer += delta
	if _income_timer >= 5.0:
		var per_min: float = _income_window * 60.0 / _income_timer
		income_per_min = per_min if income_per_min <= 0.0 else lerpf(income_per_min, per_min, 0.3)
		_income_window = 0.0
		_income_timer = 0.0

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
			var field: CrumbField = _pick_helper_field()
			if field != null:
				var taken: int = field.take_random(whole)
				if taken > 0:
					crumbs_collected += taken
					crumbs_collected_changed.emit(crumbs_collected)
					_pay(taken * zone_factor(field.zone))

	if dev_mode and dev_infinite_money and money < DEV_MONEY * 0.5:
		money = DEV_MONEY
		money_changed.emit(money)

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
	rush_time = 0.0
	rush_level = 0
	levels.clear()
	levels["W0"] = 1
	levels["B0"] = 1
	money = 0.0
	bag = 0
	bag_units = 0.0
	crumbs_collected = 0.0
	play_time = 0.0
	ring_zone = randi_range(3, 5)
	ring_cell = -1
	ring_player_taken = 0
	ring_state = "hidden"
	ring_position = Vector3.ZERO
	turbo_time_left = 0.0
	turbo_cooldown_left = 0.0
	espresso_time_left = 0.0
	espresso_cooldown_left = 0.0
	mother_timer = 0.0
	mother_time_left = 0.0
	pending_field_state = {}
	stats = {}
	found_items = {}
	unlocked_achievements = {}


func save_game() -> void:
	if dev_mode:
		return   # Dev-Modus fasst den echten Spielstand nicht an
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
		"bag_units": bag_units,
		"ring": {
			"zone": ring_zone,
			"cell": ring_cell,
			"state": ring_state,
			"player_taken": ring_player_taken,
			"pos": [ring_position.x, ring_position.y, ring_position.z],
		},
	}
	# Felder, die gerade nicht in der Szene sind, behalten ihren letzten Stand.
	var field_data: Dictionary = pending_field_state.duplicate()
	for id in fields:
		var f: CrumbField = fields[id]
		field_data[id] = Array(f.get_state())
	data["fields"] = field_data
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
	bag_units = float(data.get("bag_units", float(bag)))
	pending_field_state = data.get("fields", {})
	if data.has("field"):   # Spielstand-Version 1: nur der große Teppich
		pending_field_state["main"] = data["field"]
	var ring: Dictionary = data.get("ring", {})
	if not ring.is_empty():
		ring_zone = clampi(int(ring.get("zone", 3)), 3, 5)
		ring_cell = int(ring.get("cell", -1))
		ring_state = String(ring.get("state", "hidden"))
		ring_player_taken = int(ring.get("player_taken", 0))
		var p: Array = ring.get("pos", [0, 0, 0])
		if p.size() == 3:
			ring_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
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
	fields.clear()
	near_bins = 0
	ui_open = false
	get_tree().reload_current_scene()


## Neues Spiel aus dem Menü: Spielstand löschen, ohne eine Szene neu zu laden.
func new_game() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	var keep_locale: String = locale
	_reset_state()
	set_locale(keep_locale)
	_recompute()
	money_changed.emit(money)


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


## Wird vom Krümelfeld beim Start abgeholt.
func consume_field_state(field_id: String = "main") -> Array:
	var state: Array = pending_field_state.get(field_id, [])
	pending_field_state.erase(field_id)
	return state


# ---------------------------------------------------------------------------
# Felder und Zonen
# ---------------------------------------------------------------------------

func register_field(field: CrumbField) -> void:
	fields[field.field_id] = field
	if field.field_id == "main":
		crumb_field = field
	if field.zone == ring_zone and ring_cell < 0:
		ring_cell = randi() % field.counts.size()


func unregister_field(field: CrumbField) -> void:
	if fields.get(field.field_id) == field:
		# Stand merken, falls die Szene ohne Speichern gewechselt wird.
		pending_field_state[field.field_id] = Array(field.get_state())
		fields.erase(field.field_id)
	if crumb_field == field:
		crumb_field = null


## Wie sauber der Raum ist (0–100 %, über alle Felder).
func clean_percent() -> float:
	var total: float = 0.0
	for id in fields:
		var f: CrumbField = fields[id]
		total += float(f.initial_per_cell * f.counts.size())
	if total <= 0.0:
		return 0.0
	return (1.0 - float(total_remaining()) / total) * 100.0


func total_remaining() -> int:
	var total: int = 0
	for id in fields:
		var f: CrumbField = fields[id]
		total += f.remaining
	return total


## Helfer arbeiten auf allen offenen Feldern, gewichtet nach Restmenge.
func _pick_helper_field() -> CrumbField:
	var total: float = 0.0
	for id in fields:
		var f: CrumbField = fields[id]
		if f.is_unlocked():
			total += f.remaining
	if total <= 0.0:
		return null
	var pick: float = randf() * total
	for id in fields:
		var f: CrumbField = fields[id]
		if not f.is_unlocked():
			continue
		pick -= f.remaining
		if pick <= 0.0:
			return f
	return crumb_field


## Sammelt an einem Weltpunkt aus allen Feldern, die dort greifen.
## Gibt die Menge zurück und legt sie direkt in den Beutel.
func collect_at(world_pos: Vector3, radius: float, amount: int) -> int:
	var total: int = 0
	for id in fields:
		if total >= amount:
			break
		var f: CrumbField = fields[id]
		var taken: int = f.take_at(world_pos, radius, amount - total)
		if taken > 0:
			add_crumbs(taken, f.zone)
			total += taken
	return total


## Saugspuren: Krümel-Optik unter dem Saugkreis ausdünnen (nur Optik, Zahlen bleiben).
func comb_at(world_pos: Vector3, radius: float) -> void:
	for id in fields:
		(fields[id] as CrumbField).comb_at(world_pos, radius)


## Leihhund Bello frisst Krümel: zählt für die Sauberkeit (Zonen), bringt aber kein Geld.
func dog_eat(world_pos: Vector3, amount: int) -> int:
	var total: int = 0
	for id in fields:
		if total >= amount:
			break
		var f: CrumbField = fields[id]
		total += f.take_at(world_pos, dog_radius, amount - total)
	if total > 0:
		crumbs_collected += total
		_add_stat("dog_eaten", total)
		crumbs_collected_changed.emit(crumbs_collected)
	return total


## Name des Upgrades, das eine gesperrte Zone an diesem Punkt öffnen würde ("" = nichts gesperrt).
func locked_zone_at(world_pos: Vector3) -> String:
	for id in fields:
		var f: CrumbField = fields[id]
		if f.zone > 0 and not f.is_unlocked() and f.covers_point(world_pos):
			return "Z%d" % f.zone
	return ""


# ---------------------------------------------------------------------------
# Der Ring
# ---------------------------------------------------------------------------

## `by_player`: so viele Krümel hat die Spielfigur gerade gezielt aus dem Feld genommen
## (Helfer übergeben 0 – sie legen den Ring nur frei, wenn das Feld fast leer ist).
func check_ring(field: CrumbField, cell: int, by_player: int = 0) -> void:
	if ring_state != "hidden" or field.zone != ring_zone or cell != ring_cell:
		return
	ring_player_taken += by_player
	if field.cell_fill(cell) > RING_REVEAL_FILL and ring_player_taken < RING_PLAYER_REVEAL:
		return
	ring_state = "visible"
	ring_position = field.cell_world_position(cell)
	ring_revealed.emit(ring_position)
	save_game()


## Wo der Ring liegt (auch solange er noch unter Krümeln steckt). null-Feld = unbekannt.
func ring_field() -> CrumbField:
	for id in fields:
		var f: CrumbField = fields[id]
		if f.zone == ring_zone:
			return f
	return null


func ring_world_position() -> Vector3:
	if ring_state == "visible":
		return ring_position
	var f: CrumbField = ring_field()
	if f == null or ring_cell < 0:
		return Vector3.INF
	return f.cell_world_position(ring_cell)


## Zonen, die die Hellseherin ausgeschlossen hat (nie die Ring-Zone).
func psychic_excluded_zones() -> Array[int]:
	var others: Array[int] = []
	for z in [3, 4, 5]:
		if z != ring_zone:
			others.append(z)
	# Feste Reihenfolge je Spielstand, damit Stufe 1 nicht bei jedem Laden wechselt.
	if ring_cell % 2 == 1:
		others.reverse()
	return others.slice(0, mini(psychic_level, others.size()))


# ---------------------------------------------------------------------------
# Kleine Ereignisse: Goldener Keks, Robbie steckt fest
# ---------------------------------------------------------------------------

## Belohnung in Münzen für kleine Ereignisse: ein Stück vom aktuellen Einkommen, mindestens etwas.
func event_bonus(minutes: float) -> float:
	return maxf(income_per_min * minutes, 25.0 + crumb_value * 40.0)


## Goldener Keks eingesaugt: entweder 30 s doppeltes Geld oder sofort eine Geldspritze.
## Gibt den Text-Schlüssel der Belohnung zurück.
func collect_golden_cookie() -> Dictionary:
	_add_stat("golden_cookies", 1)
	if randf() < 0.5:
		cookie_time_left = 30.0
		boost_activated.emit("cookie")
		return {"key": "COOKIE_DOUBLE", "value": 0.0}
	var bonus: float = event_bonus(1.5)
	money += bonus
	_add_stat("total_earned", bonus)
	money_changed.emit(money)
	return {"key": "COOKIE_MONEY", "value": bonus}


func free_stuck_robbie() -> float:
	_add_stat("robbies_freed", 1)
	var bonus: float = event_bonus(0.75)
	money += bonus
	_add_stat("total_earned", bonus)
	money_changed.emit(money)
	return bonus


func collect_ring(change_scene: bool = true) -> void:
	if ring_state != "visible":
		return
	ring_state = "found"
	ring_nearby = false
	_add_stat("ring_found", 1)
	ring_found.emit()
	save_game()
	if change_scene:
		playing = false
		get_tree().change_scene_to_file(PROPOSAL_SCENE)


## Nach der Antrags-Szene zurück ins Wohnzimmer (Spielstand liegt schon auf der Platte).
func continue_after_proposal() -> void:
	get_tree().change_scene_to_file(MAIN_SCENE)


func go_to_menu() -> void:
	if playing:
		save_game()
	if dev_mode:
		_leave_dev_mode()
	playing = false
	ui_open = false
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)


# ---------------------------------------------------------------------------
# Dev-Modus (Testen: unendlich Geld, alles freischalten; speichert nichts)
# ---------------------------------------------------------------------------

## Startet ein frisches Wohnzimmer im Dev-Modus. Der echte Spielstand bleibt unberührt.
func start_dev_mode() -> void:
	var keep_locale: String = locale
	_reset_state()
	set_locale(keep_locale)
	dev_mode = true
	dev_infinite_money = true
	dev_tool_override = ""
	dev_speed = 1.0
	money = DEV_MONEY
	pending_field_state = {}
	_recompute()
	money_changed.emit(money)
	get_tree().change_scene_to_file(MAIN_SCENE)


## Zurück zum echten Spielstand.
func _leave_dev_mode() -> void:
	dev_mode = false
	dev_free_cam = false
	dev_hide_hud = false
	dev_infinite_money = false
	dev_tool_override = ""
	dev_speed = 1.0
	var keep_locale: String = locale
	_reset_state()
	pending_field_state = {}
	if not load_game():
		set_locale(keep_locale)
	_recompute()
	money_changed.emit(money)


## Kauft ein Upgrade ohne Kosten und ohne Sperren (eine Stufe).
func dev_buy(id: String) -> void:
	if not upgrade_by_id.has(id) or is_maxed(id):
		return
	levels[id] = get_level(id) + 1
	_recompute()
	upgrade_bought.emit(id, get_level(id))
	stats_changed.emit()


## Alle Upgrades (oder nur die Zonen) auf Maximum. Gibt die Anzahl geänderter Upgrades zurück.
func dev_unlock_all(zones_only: bool) -> int:
	var changed: int = 0
	for u in upgrades:
		var id: String = String(u["id"])
		if zones_only and not (id.begins_with("Z") and id.length() == 2):
			continue
		if not is_implemented(id) or is_maxed(id):
			continue
		levels[id] = get_max_level(id)
		changed += 1
	_recompute()
	for id in levels:
		upgrade_bought.emit(String(id), get_level(String(id)))
	stats_changed.emit()
	money_changed.emit(money)
	return changed


## Legt den Ring frei (öffnet dafür seine Zone). Gibt eine Statusmeldung zurück.
func dev_reveal_ring() -> String:
	if ring_state == "found":
		return "Ring wurde schon gefunden."
	if ring_state == "visible":
		return "Ring liegt schon frei."
	var zone_id: String = "Z%d" % ring_zone
	if upgrade_by_id.has(zone_id) and get_level(zone_id) <= 0:
		dev_buy(zone_id)
	var field: CrumbField = ring_field()
	if field == null:
		return "Ring-Zone nicht gefunden."
	if ring_cell < 0:
		ring_cell = randi() % field.counts.size()
	ring_state = "visible"
	ring_position = field.cell_world_position(ring_cell)
	ring_revealed.emit(ring_position)
	return "Ring liegt frei (Zone %d)." % ring_zone
