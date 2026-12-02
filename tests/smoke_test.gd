extends Node
## Automatischer Rauchtest (läuft in GitHub Actions, siehe .github/workflows/godot.yml).
## Lädt die Hauptszene, kauft alle Upgrades, löst Funde, Boosts, Shop, Sprache und
## Speichern aus und prüft das Zahlenformat. Jeder Skriptfehler landet im Log.
## Am Ende steht "SMOKE TEST OK" im Log.

var _failures: int = 0


func _ready() -> void:
	await _run()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("SMOKE TEST FEHLER: " + message)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _run() -> void:
	# Hauptszene starten
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(5)
	_check(Game.crumb_field != null, "Krümelfeld hat sich nicht bei Game angemeldet")

	# Alle Modelle laden
	for folder in ["res://scenes/items/finds", "res://scenes/items/tools"]:
		for file in DirAccess.get_files_at(folder):
			if not file.ends_with(".tscn"):
				continue
			var scene: PackedScene = load(folder + "/" + file)
			_check(scene != null, "Modell lädt nicht: " + file)
			if scene != null:
				var node: Node = scene.instantiate()
				add_child(node)
				node.queue_free()

	# Sammeln und Ausleeren
	var before: float = Game.money
	Game.add_crumbs(10)
	_check(Game.bag == 10, "Beutel zählt nicht richtig")
	Game.near_bins = 1
	Game.empty_bag()
	Game.near_bins = 0
	_check(Game.money > before, "Ausleeren bringt kein Geld")

	# Alle umgesetzten Upgrades kaufen (mehrere Runden wegen Voraussetzungen und Stufen)
	Game.money = 1.0e18
	var bought: int = 0
	for r in 40:
		for u in Game.upgrades:
			var id: String = String(u["id"])
			while Game.can_buy(id):
				Game.buy(id)
				bought += 1
		await _frames(1)
	_check(bought > 40, "Zu wenige Upgrades gekauft: %d" % bought)
	_check(Game.tool_id == "W10", "Schwarzes Loch nicht erreicht, Werkzeug: " + Game.tool_id)
	await _frames(10)

	# Funde und Boosts auslösen
	for f in Game.finds:
		Game.item_found.emit(String(f["id"]), 1.0)
	Game.add_crumbs(5000)
	_check(Game.activate_turbo(), "Turbo lässt sich nicht aktivieren")
	_check(Game.activate_espresso(), "Espresso lässt sich nicht aktivieren")
	await _frames(30)

	# Shop öffnen und schließen
	var shop: Node = main.get_node("Shop")
	shop.open()
	await _frames(5)
	shop.close()

	# Zahlenformat in beiden Sprachen
	Game.set_locale("de")
	_check(NumberFormat.format(1234) == "1.234", "DE 1234 -> " + NumberFormat.format(1234))
	_check(NumberFormat.format(1.0e12) == "1,00 Bio.", "DE 1e12 -> " + NumberFormat.format(1.0e12))
	Game.set_locale("en")
	_check(NumberFormat.format(1234) == "1,234", "EN 1234 -> " + NumberFormat.format(1234))
	_check(NumberFormat.format(1.0e12) == "1.00 T", "EN 1e12 -> " + NumberFormat.format(1.0e12))
	_check(tr("GAME_TITLE") == "CRUMBLE CRISIS", "Übersetzung fehlt: " + tr("GAME_TITLE"))
	Game.set_locale("de")
	_check(tr("GAME_TITLE") == "KRÜMELKRISE", "Übersetzung fehlt: " + tr("GAME_TITLE"))

	# Erfolge
	await _frames(40)
	_check(Achievements.unlocked_count() > 10, "Zu wenige Erfolge: %d" % Achievements.unlocked_count())

	# Speichern und Laden
	var money_before: float = Game.money
	Game.save_game()
	_check(Game.load_game(), "Spielstand lässt sich nicht laden")
	_check(is_equal_approx(Game.money, money_before), "Geld nach dem Laden anders")

	await _frames(30)
	if _failures == 0:
		print("SMOKE TEST OK")
	else:
		print("SMOKE TEST: %d Fehler" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)
