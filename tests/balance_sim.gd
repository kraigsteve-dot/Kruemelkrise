extends Node
## Balancing-Simulation mit dem echten Spielcode (nicht Teil des Spiels, nicht im Export).
## Ein "Bot" spielt im Zeitraffer: sammeln, ausleeren, immer das günstigste Upgrade kaufen,
## Turbo/Espresso nutzen, mit Detektor gezielt nach dem Ring suchen.
## Aufruf: godot --headless res://tests/balance_sim.tscn -- <ring_zone 3|4|5> [seed]

const DT: float = 0.25                 # simulierte Sekunden pro Schritt
var MAX_TIME: float = 8.0 * 3600.0
var _full: bool = false   # "full": nach dem Ring weiterspielen, bis der Raum leer ist
const CLICKS_PER_SEC: float = 4.0       # realistisches Klicktempo
const UPTIME: float = 0.75             # Anteil der Zeit, in der wirklich gesammelt wird
const SEARCH_TIME_DETECTOR: float = 240.0   # so lange sucht man mit Detektor, bis man die Stelle hat
const SEARCH_TIME_SNIFFER: float = 90.0

var _t: float = 0.0
var _trip_left: float = 0.0
var _trip_chute: bool = false
var _events: Array[String] = []
var _last_buy: float = 0.0
var _longest_gap: float = 0.0
var _gap_at: float = 0.0
var _search_since: float = -1.0
var _targets: Dictionary = {}          # field_id -> aktuelle Zielzelle
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var zone: int = int(args[0]) if args.size() > 0 else 3
	_rng.seed = int(args[1]) if args.size() > 1 else 1
	_full = args.size() > 2 and args[2] == "full"
	if _full:
		MAX_TIME = 14.0 * 3600.0
	seed(_rng.seed)
	Game.new_game()
	Game.ring_zone = zone
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	main.get_node("Player").set_physics_process(false)
	main.get_node("HUD").queue_free()
	main.get_node("RingSearch").set_process(false)
	Game.playing = true
	await _run()
	get_tree().quit()


func _log(text: String) -> void:
	var line: String = "%6s  %s" % [_fmt(_t) if _t >= 1200.0 else "%d:%02d m" % [int(_t / 60.0), int(fmod(_t, 60.0))], text]
	_events.append(line)
	print(line)


func _fmt(sec: float) -> String:
	return "%d:%02d" % [int(sec / 3600.0), int(fmod(sec, 3600.0) / 60.0)]


func _run() -> void:
	var milestones: Dictionary = {}
	var report_next: float = 0.0
	var steps: int = 0
	var empty_at: float = -1.0
	while _t < MAX_TIME and (Game.ring_state != "found" or _full):
		if Game.total_remaining() <= 0 and empty_at < 0.0:
			empty_at = _t
			_log("RAUM LEER")
		if empty_at > 0.0 and _t - empty_at > 3600.0:
			break
		_t += DT
		steps += 1
		if steps % 2000 == 0:
			await get_tree().process_frame   # Engine kurz arbeiten lassen (Speicher, Tweens)
		Game._process(DT)   # Helfer, Boost-Zeiten, Schwiegermutter
		if Game.dog_rate > 0.0:   # Leihhund: frisst irgendwo in der Nähe, zählt nur für Zonen
			var dog_field: CrumbField = Game._pick_helper_field()
			if dog_field != null:
				var eaten: int = dog_field.take_random(int(Game.dog_rate * DT))
				Game.crumbs_collected += eaten
		_buy_upgrades()
		if Game.has_turbo and Game.turbo_cooldown_left <= 0.0 and Game.tool_mode == "vacuum":
			Game.activate_turbo()
		if Game.has_espresso and Game.espresso_cooldown_left <= 0.0:
			Game.activate_espresso()

		if _trip_left > 0.0:
			_trip_left -= DT
			if _trip_left <= 0.0:
				Game.near_bins = 0 if _trip_chute else 1
				Game.empty_bag()
				Game.near_bins = 0
			continue

		if Game.ring_state == "visible":
			_log("RING aufgehoben  (Geld %s)" % NumberFormat.format(Game.money))
			Game.collect_ring(false)
			if not _full:
				break

		# Sammeln
		var amount: float
		if Game.tool_mode == "vacuum":
			amount = Game.current_vacuum_rate() * DT * UPTIME
		else:
			amount = CLICKS_PER_SEC * Game.per_action * DT * UPTIME
		var whole: int = int(amount) + (1 if _rng.randf() < fmod(amount, 1.0) else 0)
		whole = mini(whole, Game.bag_space())
		if whole > 0:
			_collect(whole)

		if Game.is_bag_full() and not Game.portal_bag:
			if Game.auto_empty:
				Game.empty_bag()
			elif Game.has_chute:
				_trip_left = 1.5
				_trip_chute = true
			else:
				_trip_chute = false
				var dist: float = 26.0   # Hin- und Rückweg zum Mülleimer in der Ecke (großer Raum)
				if Game.bin_closer:
					dist *= 0.7
				if Game.has_second_bin:
					dist *= 0.6
				_trip_left = dist / (3.0 * Game.current_move_mult()) + 1.0

		for key in ["W1", "W3", "W4b", "W6", "W7", "W8", "W9", "W10", "K6", "K7", "K8", "Z1", "Z2", "Z3", "Z4", "Z5", "F3", "F6"]:
			if Game.get_level(key) > 0 and not milestones.has(key):
				milestones[key] = _t
				_log("%-4s %s" % [key, Game.upgrade_name(key)])
		if Game.get_stat("finds") > 0 and not milestones.has("find"):
			milestones["find"] = _t
			_log("Erster Fund")
		if _t >= report_next:
			report_next += 1800.0
			_log("— Stand: %s Münzen, %s Krümel gesammelt, %s/s Sauger, %s/s Helfer, %s übrig" % [
				NumberFormat.format(Game.money), NumberFormat.format(Game.crumbs_collected),
				NumberFormat.format(Game.current_vacuum_rate()), NumberFormat.format(Game.helper_rate),
				NumberFormat.format(Game.total_remaining())])

	print("")
	var missing: Array[String] = []
	for u in Game.upgrades:
		var id: String = String(u["id"])
		if Game.is_implemented(id) and not Game.is_maxed(id):
			missing.append("%s(%s)" % [id, NumberFormat.format(Game.get_cost(id))])
	print("Verdient gesamt: %s, Geld: %s, nicht gekauft: %s" % [NumberFormat.format(Game.get_stat("total_earned")), NumberFormat.format(Game.money), ", ".join(PackedStringArray(missing))])
	print("ERGEBNIS Ring-Zone %d: Ring nach %s, längste Kaufpause %s (bei %s), Upgrades gekauft: %d" % [
		Game.ring_zone, _fmt(_t), _fmt(_longest_gap), _fmt(_gap_at), int(Game.get_stat("upgrades_bought"))])


## Spielfigur: sammelt in der wertvollsten offenen Zone, sonst auf dem Teppich.
## Mit Detektor/Spürhund findet sie nach einer Suchzeit die Ringstelle und saugt gezielt dort.
func _collect(amount: int) -> void:
	var ring_field: CrumbField = Game.ring_field()
	if Game.ring_state == "hidden" and ring_field != null and ring_field.is_unlocked() and Game.detector_range > 0.0:
		if _search_since < 0.0:
			_search_since = _t
			_log("Suche beginnt (Detektor)")
		var need: float = SEARCH_TIME_SNIFFER if Game.has_sniffer else SEARCH_TIME_DETECTOR
		if _t - _search_since >= need:
			var got: int = ring_field.take_at(ring_field.cell_world_position(Game.ring_cell), 0.05, amount)
			if got > 0:
				Game.add_crumbs(got, ring_field.zone)
				return
	var best: CrumbField = null
	for id in Game.fields:
		var f: CrumbField = Game.fields[id]
		if f.is_unlocked() and f.remaining > 0 and (best == null or f.zone > best.zone):
			best = f
	if best == null:
		return
	var cell: int = int(_targets.get(best.field_id, -1))
	if cell < 0 or best.counts[cell] <= 0:
		var tries: int = 0
		cell = _rng.randi() % best.counts.size()
		while best.counts[cell] <= 0 and tries < 200:
			cell = _rng.randi() % best.counts.size()
			tries += 1
		_targets[best.field_id] = cell
	var taken: int = best.take_at(best.cell_world_position(cell), 0.05, amount)
	if taken > 0:
		Game.add_crumbs(taken, best.zone)


func _buy_upgrades() -> void:
	var bought: bool = true
	while bought:
		bought = false
		var cheapest: String = ""
		var cost: float = INF
		for u in Game.upgrades:
			var id: String = String(u["id"])
			if Game.is_available(id) and Game.is_implemented(id) and Game.gate_reached(id) and Game.get_cost(id) < cost:
				cost = Game.get_cost(id)
				cheapest = id
		if cheapest != "" and Game.money >= cost:
			Game.buy(cheapest)
			if _t < 1200.0:
				_log("  kauft %s (%s)" % [Game.upgrade_name(cheapest), NumberFormat.format(cost)])
			bought = true
			var gap: float = _t - _last_buy
			if gap > _longest_gap:
				_longest_gap = gap
				_gap_at = _last_buy
			_last_buy = _t
