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
	# Frischer Spielstand für den Test
	Game.new_game()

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

	# Shop: Kategorien, Karten, Kaufen per Knopf
	var shop_early: Node = main.get_node("Shop")
	var money_backup: float = Game.money
	Game.money = 500.0
	shop_early.open()
	await _frames(5)
	_check(shop_early.get("_category") == "Werkzeug", "Shop startet nicht bei den Werkzeugen")
	var buy_buttons: Dictionary = shop_early.get("_buy_buttons")
	var first_id: String = ""
	for bid in buy_buttons:
		if Game.can_buy(bid):
			first_id = bid
			break
	_check(first_id != "", "Shop zeigt keine kaufbaren Karten")
	if first_id != "":
		var order_before: Array = (shop_early.get("_cards") as Dictionary).keys()
		var level_before: int = Game.get_level(first_id)
		var first_button: Button = buy_buttons[first_id]
		_check(_click_blocker(shop_early, first_button) == null, "Klicks im Shop werden geschluckt")
		first_button.pressed.emit()
		await _frames(3)
		_check(Game.get_level(first_id) == level_before + 1, "Kaufen im Shop klappt nicht")
		var stats_before: Dictionary = Game.key_stats()
		var tool_before: String = Game.tool_id
		shop_early.call("_show_preview", "B2")
		_check(Game.key_stats() == stats_before and Game.tool_id == tool_before, "Kaufvorschau verändert den Spielstand")
		_check(String(shop_early.get("_preview").text).length() > 5, "Kaufvorschau bleibt leer")
		var order_after: Array = (shop_early.get("_cards") as Dictionary).keys()
		_check(order_before == order_after, "Karten im Shop springen nach dem Kauf herum")
	for c in shop_early.CATEGORIES:
		shop_early.set("_category", c["key"])
		shop_early.call("_rebuild_all")
		await _frames(2)
	shop_early.close()
	Game.money = money_backup

	# Jeder Fund bringt Geld (auch Trödel, ohne Upgrade)
	var chance_before: float = Game.find_chance_per_crumb
	Game.find_chance_per_crumb = 1.0
	var finds_money: float = Game.money
	for i in 10:
		Game.add_crumbs(1)
	Game.find_chance_per_crumb = chance_before
	_check(Game.money > finds_money, "Funde bringen kein Geld")
	await _frames(5)
	var card: FindCard = main.get_node("HUD").get("_find_card")
	_check(card != null and card.is_showing(), "Fund-Karte erscheint nicht")
	Game.bag = 0
	Game.bag_units = 0.0

	# Zielanzeige: frisches Spiel = 0 % sauber
	var goal_panels: Array = main.get_node("HUD").find_children("*", "GoalPanel", true, false)
	_check(goal_panels.size() == 1, "Zielanzeige fehlt")
	if goal_panels.size() == 1:
		goal_panels[0].call("_refresh")
		var clean_text: String = goal_panels[0].get("_clean").text
		_check(not clean_text.contains("-"), "Sauberkeit negativ: " + clean_text)

	# Zonen: anfangs gesperrt
	_check(Game.fields.size() == 6, "Erwartet 6 Krümelfelder, gefunden: %d" % Game.fields.size())
	var sofa_field: CrumbField = Game.fields.get("z1_sofa")
	_check(sofa_field != null, "Zonenfeld unter dem Sofa fehlt")
	if sofa_field != null:
		var probe: Vector3 = sofa_field.global_position + Vector3(0, 0.1, 0.3)
		_check(sofa_field.take_at(probe, 0.5, 100) == 0, "Gesperrte Zone lässt sich aussaugen")
		_check(Game.locked_zone_at(probe) == "Z1", "Sperr-Hinweis fehlt: " + Game.locked_zone_at(probe))
	_check(not Game.can_buy("Z1") or Game.crumbs_collected >= 400000, "Zone ignoriert die Sauberkeits-Schwelle")
	Game.crumbs_collected = 4.0e6   # alle Zonen-Schwellen erreicht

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

	# Zonen offen: Krümel dort zählen mehr
	for z in range(1, 6):
		_check(Game.is_zone_unlocked(z), "Zone %d nicht offen" % z)
	_check(is_equal_approx(Game.zone_factor(3), 8.0), "Zonenfaktor falsch")
	if sofa_field != null:
		var got: int = Game.collect_at(sofa_field.global_position + Vector3(0, 0.1, 0.3), 0.5, 50)
		_check(got > 0, "Offene Zone lässt sich nicht aussaugen")
	var shelf: CrumbField = Game.fields.get("z4_shelf")
	if shelf != null:
		_check(shelf.take_at(shelf.global_position + Vector3(0, -2.0, 0), 0.5, 50) == 0, "Regal-Zone greift vom Boden aus")

	# Ring freisaugen und aufheben
	var ring_field: CrumbField = null
	for id in Game.fields:
		var f: CrumbField = Game.fields[id]
		if f.zone == Game.ring_zone:
			ring_field = f
	_check(ring_field != null and Game.ring_cell >= 0, "Ring wurde nicht ausgelost")
	if ring_field != null:
		Game.check_ring(ring_field, Game.ring_cell, 0)
		_check(Game.ring_state == "hidden", "Ring erscheint ohne Saugen")
		Game.check_ring(ring_field, Game.ring_cell, Game.RING_PLAYER_REVEAL)
		_check(Game.ring_state == "visible", "Gezieltes Saugen legt den Ring nicht frei")
		Game.ring_state = "hidden"
		var pos: Vector3 = ring_field.cell_world_position(Game.ring_cell)
		for i in 20:
			ring_field.take_at(pos, 0.05, 100000)
		_check(Game.ring_state == "visible", "Ring nicht freigelegt: " + Game.ring_state)
		await _frames(5)
		_check(get_tree().get_first_node_in_group("ring") != null, "Ring liegt nicht im Zimmer")
		Game.collect_ring(false)
		_check(Game.ring_state == "found", "Ring nicht aufgehoben")
		_check(Game.get_stat("ring_found") >= 1.0, "Ring-Zähler fehlt")

	# Suchwerkzeuge (Ring wieder verstecken, alle Werkzeuge sind gekauft)
	Game.ring_state = "hidden"
	_check(Game.flashlight_range > 0.0 and Game.detector_range >= 3.0, "Taschenlampe/Detektor ohne Wirkung")
	_check(Game.detector_filter and Game.has_sniffer and Game.xray_range > 0.0, "Ringfilter/Spürhund/Röntgen fehlen")
	_check(Game.psychic_excluded_zones().size() == 2, "Hellseherin schließt nicht 2 Zonen aus")
	_check(not Game.psychic_excluded_zones().has(Game.ring_zone), "Hellseherin schließt die Ring-Zone aus")
	_check(Game.ring_world_position() != Vector3.INF, "Ringposition unbekannt")
	var player: Node3D = get_tree().get_first_node_in_group("player")
	player.global_position = Game.ring_world_position() + Vector3(1.0, 0.0, 0.0)
	await _frames(30)
	var search: Node = main.get_node("RingSearch")
	_check(search.get("_ghost").visible, "Röntgenbrille zeigt den Ring nicht")
	_check(search.get("_arrow").visible, "Spürhund-Pfeil fehlt")
	Game.ring_state = "found"

	# Sichtbare Krümel verschwinden dort, wo man saugt
	var mainfield: CrumbField = Game.crumb_field
	var full_cell: int = 0
	for i in mainfield.counts.size():
		if mainfield.counts[i] == mainfield.initial_per_cell:
			full_cell = i
			break
	var vis_before: int = mainfield.get("_visible_per_cell")[full_cell]
	mainfield.take_at(mainfield.cell_world_position(full_cell), 0.01, 1)
	_check(mainfield.get("_visible_per_cell")[full_cell] == vis_before - 1, "Sichtbare Krümel reagieren nicht")

	# Leben im Raum: Katze kommt, Schwiegermutter erscheint beim Besuch
	var life: Node = main.get_node("RoomLife")
	life.set("_cat_timer", 0.0)
	await _frames(5)
	_check(life.get("_cat_state") == "walk_in", "Katze kommt nicht herein")
	Game.has_mother_in_law = true
	Game.mother_time_left = 5.0
	await _frames(5)
	_check(life.get("_mother").visible, "Schwiegermutter erscheint nicht")
	Game.mother_time_left = 0.0
	await _frames(5)
	_check(not life.get("_mother").visible, "Schwiegermutter geht nicht wieder")
	Game.near_bins = 1
	main.get_node("TrashBin").set("_player_inside", true)
	Game.bag = 10
	Game.empty_bag()
	await _frames(5)
	main.get_node("TrashBin").set("_player_inside", false)
	Game.near_bins = 0

	# Goldener Keks
	var cookie: Node = main.get_node("GoldenCookie")
	cookie.spawn_now(Vector3(0, 0, 0))
	await _frames(2)
	_check(cookie.is_active(), "Goldener Keks erscheint nicht")
	var money_before_cookie: float = Game.money
	cookie.collect()
	_check(not cookie.is_active(), "Goldener Keks verschwindet nicht")
	_check(Game.cookie_time_left > 0.0 or Game.money > money_before_cookie, "Goldener Keks belohnt nicht")
	_check(Game.get_stat("golden_cookies") >= 1.0, "Keks-Zähler fehlt")

	# Robbie steckt fest und wird befreit
	var swarm: Node = main.get_node("Robbies")
	if Game.get_level("H2") <= 0:
		Game.levels["H2"] = 1
		Game._recompute()
		Game.stats_changed.emit()
		await _frames(2)
	swarm.call("send_robbie_to_sofa")
	var robbie_start: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - robbie_start < 20000:
		await get_tree().process_frame
		if swarm.call("is_robbie_stuck"):
			break
	_check(swarm.call("is_robbie_stuck"), "Robbie kommt nicht am Sofa an")
	swarm.call("free_robbie")
	_check(not swarm.call("is_robbie_stuck") and Game.get_stat("robbies_freed") >= 1.0, "Robbie lässt sich nicht befreien")

	# Große Sauger: Effekte laufen ohne Fehler
	Game.player_sucking = true
	await _frames(5)
	Game.player_sucking = false

	# Einstellungen: Sichtfeld und Tastenbelegung
	Settings.set_value("fov", 90.0)
	await _frames(2)
	var cam: Camera3D = main.get_node("Player/Head/Camera3D")
	_check(is_equal_approx(cam.fov, 90.0), "Sichtfeld wird nicht übernommen")
	var key_event: InputEventKey = InputEventKey.new()
	key_event.physical_keycode = KEY_F
	Settings.rebind("interact", key_event)
	_check(Settings.action_label("interact") == "F", "Tastenbelegung greift nicht: " + Settings.action_label("interact"))
	Settings.reset_bindings()
	_check(Settings.action_label("interact") == "E", "Standardbelegung kommt nicht zurück")
	Settings.set_value("fov", 75.0)

	# Pausenmenü
	var pause: Node = main.get_node("PauseMenu")
	pause.open()
	await _frames(3)
	_check(get_tree().paused, "Pause hält das Spiel nicht an")
	pause.call("_show_options")
	await _frames(3)
	pause.call("_show_stats")
	await _frames(3)
	_check(pause.get("_stats_rows").get_child_count() >= 8, "Statistik im Pausenmenü fehlt")
	pause.close()
	_check(not get_tree().paused, "Pause lässt sich nicht beenden")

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

	# Einstellungen und Musik
	_check(AudioServer.get_bus_index("Music") >= 0 and AudioServer.get_bus_index("SFX") >= 0, "Audio-Busse fehlen")
	Settings.set_value("music_volume", 0.5)
	_check(is_equal_approx(Settings.music_volume, 0.5), "Einstellung wird nicht übernommen")
	Sfx.play_music("game")
	_check(Sfx.current_music() == "game", "Musik startet nicht")

	# Partner-Figuren: Vielfalt
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	var genders: Dictionary = {}
	var skins: Dictionary = {}
	var hairs: Dictionary = {}
	for i in 60:
		var t: Dictionary = Partner.random_traits(rng)
		genders[t["female"]] = true
		skins[t["skin"]] = true
		hairs[t["hair"]] = true
		var p: Partner = Partner.new(t)
		add_child(p)
		p.walk(0.1)
		p.cheer()
		p.queue_free()
	_check(genders.size() == 2, "Partner: nicht beide Geschlechter")
	_check(skins.size() >= 5, "Partner: zu wenig Hauttöne")
	_check(hairs.size() >= 5, "Partner: zu wenig Haarfarben")

	# HUD-Extras: Zonen-Hinweis nennt die Zone, Shop-Hinweis, Einnahmen, Pause-Menü mit Funden/Erfolgen
	var zone_hint: String = tr("HUD_ZONE_LOCKED_GATE") % [Game.zone_display_name(5), "2,8"]
	_check(zone_hint.contains(tr("ZONE_NAME_5")), "Zonen-Hinweis ohne Zonennamen")
	_check(Game.buyable_count() >= 0, "Kaufbar-Zähler fehlt")
	var pmenu: Node = main.get_node_or_null("PauseMenu")
	if pmenu != null:
		pmenu.call("open")
		await _frames(2)
		pmenu.call("_show_collection", 1)
		await _frames(3)
		var coll: CollectionPanel = pmenu.get("_collection")
		_check(coll.visible and (coll.get("_tabs") as TabContainer).current_tab == 1, "Erfolge im Pause-Menü öffnen nicht")
		pmenu.call("close")
		await _frames(2)
	else:
		_check(false, "Pause-Menü nicht gefunden")

	# Neue Systeme: Sauger-Sounds, Saugrausch, Vitrine, Tutorial, Handy, Feedback, freie Kamera
	for tier_key in Sfx.VACUUM_SOUNDS:
		_check(ResourceLoader.exists("res://assets/audio/%s.ogg" % String(Sfx.VACUUM_SOUNDS[tier_key][0])), "Sauger-Sound fehlt")
	var value_before_rush: float = Game.current_crumb_value()
	Game.rush_level = 2
	_check(Game.current_crumb_value() > value_before_rush, "Saugrausch erhöht den Krümelwert nicht")
	Game.rush_level = 0
	Game.rush_time = 0.0
	var vitrine: Node = get_tree().get_first_node_in_group("find_shelf")
	_check(vitrine != null, "Fund-Vitrine fehlt")
	if vitrine != null:
		var first_find: String = String(Game.finds[0]["id"])
		var had_find: int = int(Game.found_items.get(first_find, 0))
		Game.found_items[first_find] = maxi(1, had_find)
		Game.item_found.emit(first_find, 1.0)
		await _frames(2)
		_check(vitrine.call("shown_count") >= 1, "Fund steht nicht in der Vitrine")
	var tut: Tutorial = main.find_children("*", "Tutorial", true, false)[0] if not main.find_children("*", "Tutorial", true, false).is_empty() else null
	_check(tut != null, "Tutorial fehlt")
	var phone: PhoneMessages = main.find_children("*", "PhoneMessages", true, false)[0] if not main.find_children("*", "PhoneMessages", true, false).is_empty() else null
	_check(phone != null, "Handy-Nachrichten fehlen")
	if phone != null:
		Game.set_flag("msg_broom", 0)
		Game.levels["W1"] = maxi(1, Game.get_level("W1"))
		phone.call("_check")
		_check(Game.get_flag("msg_broom") == 1, "Handy-Nachricht wird nicht ausgelöst")
	var fb_text: String = FeedbackBox.write_entry("Rauchtest")
	_check(fb_text.contains("Rauchtest") and FileAccess.file_exists(FeedbackBox.FILE_PATH), "Feedback wird nicht gespeichert")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FeedbackBox.FILE_PATH))
	var player_node: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	var pos_before: Vector3 = player_node.global_position
	Game.dev_free_cam = true
	await _frames(3)
	_check((player_node.get_node("CollisionShape3D") as CollisionShape3D).disabled, "Freie Kamera schaltet Kollision nicht ab")
	Game.dev_free_cam = false
	await _frames(2)
	player_node.global_position = pos_before

	# Saugspuren: Optik dünnt aus, Krümelzahl bleibt
	var main_field: CrumbField = Game.crumb_field
	var remaining_before: int = main_field.remaining
	main_field.comb_at(main_field.to_global(Vector3(1.0, 0, 1.0)), 0.6)
	var combed: PackedByteArray = main_field.get("_combed")
	_check(combed.count(1) > 0 and main_field.remaining == remaining_before, "Saugspuren funktionieren nicht")

	# Leihhund Bello und Wurfarm
	var dog: Node3D = get_tree().get_first_node_in_group("dog") as Node3D
	_check(dog != null and dog.visible == (Game.dog_rate > 0.0), "Hund fehlt oder ist ohne Upgrade sichtbar")
	Game.levels["H4"] = 1
	Game.levels["B5"] = 2
	Game._recompute()
	Game.stats_changed.emit()
	await _frames(2)
	_check(dog.visible and Game.dog_rate > 0.0, "Hund erscheint nicht")
	var before_dog: float = Game.crumbs_collected
	var money_dog: float = Game.money
	dog.global_position = Vector3(0, 0, 2)
	Game.dog_radius = 1.0
	var eaten: int = Game.dog_eat(Vector3(0, 0, 2), 200)
	_check(eaten > 0 and Game.crumbs_collected > before_dog and is_equal_approx(Game.money, money_dog), "Hund frisst nicht richtig (zählt, aber kein Geld)")
	_check(is_equal_approx(Game.bin_reach_mult, 2.0), "Wurfarm wirkt nicht")
	Game.levels.erase("H4")
	Game.levels.erase("B5")
	Game._recompute()
	Game.stats_changed.emit()

	# Dev-Modus: speichert nichts, Werkzeug wählbar, Zonen und Ring per Knopf
	var had_save: bool = Game.has_save()
	if had_save:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.SAVE_PATH))
	Game.dev_mode = true
	Game.save_game()
	_check(not Game.has_save(), "Dev-Modus überschreibt den Spielstand")
	Game.dev_tool_override = "W5"
	Game._recompute()
	_check(Game.tool_id == "W5" and Game.tool_mode == "vacuum", "Dev-Werkzeugwahl greift nicht")
	Game.dev_tool_override = "W0"
	Game._recompute()
	_check(Game.tool_id == "W0" and Game.tool_mode == "click", "Dev: bloße Hände nicht wählbar")
	Game.dev_tool_override = ""
	Game._recompute()
	Game.dev_unlock_all(true)
	_check(Game.is_zone_unlocked(5), "Dev: Zonen öffnen nicht")
	var dev_panel: DevPanel = DevPanel.new()
	main.add_child(dev_panel)
	await _frames(3)
	dev_panel.toggle()
	_check(dev_panel.is_open() and Game.ui_open, "Dev-Panel öffnet nicht")
	dev_panel.call("_cat")
	dev_panel.call("_step_tool", 1)
	dev_panel.toggle()
	_check(not Game.ui_open, "Dev-Panel schließt nicht")
	dev_panel.queue_free()
	Game.dev_tool_override = ""
	Game.dev_mode = false
	Game._recompute()
	var gallery: Node = load("res://scenes/dev/asset_gallery.tscn").instantiate()
	add_child(gallery)
	await _frames(3)
	var entries: Array = gallery.get("_entries")
	_check(entries.size() > 60, "Asset-Galerie findet zu wenig Modelle (%d)" % entries.size())
	for k in 4:
		gallery.call("_show", k * 20)
		await _frames(2)
		_check(gallery.get("_current") != null, "Asset-Galerie: Modell %d lädt nicht" % (k * 20))
	gallery.call("_next_sound")
	gallery.queue_free()
	Game.ui_open = false
	await _frames(3)

	# Hauptszene schließen, Antrags-Szene komplett durchklicken
	main.queue_free()
	await _frames(5)
	var proposal: Node = load("res://scenes/proposal.tscn").instantiate()
	add_child(proposal)
	await _frames(5)
	for i in 15:
		proposal.call("_next_step")
		await _frames(8)
	_check(proposal.get("_finished") == true, "Antrags-Szene endet nicht in der Statistik")
	proposal.queue_free()
	await _frames(5)

	# Hauptmenü
	var menu: Node = load("res://ui/main_menu.tscn").instantiate()
	add_child(menu)
	await _frames(10)
	# Echter Mausklick auf "Optionen" (fängt Ebenen ab, die Klicks schlucken)
	var opt_button: Button = null
	for node in menu.find_children("*", "Button", true, false):
		var btn: Button = node
		if btn.text == "MENU_OPTIONS" and btn.is_visible_in_tree():
			opt_button = btn
	_check(opt_button != null, "Optionen-Knopf fehlt")
	if opt_button != null:
		var blocker: Control = _click_blocker(menu, opt_button)
		_check(blocker == null, "Mausklick im Hauptmenü wird geschluckt von: %s" % (blocker.get_path() if blocker else ""))
	menu.call("_show_options")
	await _frames(5)
	menu.call("_show_collection")
	await _frames(5)
	var coll: CollectionPanel = menu.get("_collection")
	coll.call("_show_find", "remote", 1)
	await _frames(5)
	_check(coll.visible, "Erfolge & Funde öffnet nicht")
	menu.queue_free()

	await _frames(30)
	if _failures == 0:
		print("SMOKE TEST OK")
	else:
		print("SMOKE TEST: %d Fehler" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)



## Liegt über dem Knopf ein Control, das Klicks abfängt? (Headless kann man nicht echt klicken.)
func _click_blocker(root: Node, button: Control) -> Control:
	var pos: Vector2 = button.get_global_rect().get_center()
	for node in root.find_children("*", "Control", true, false):
		var c: Control = node
		if c == button or c.is_ancestor_of(button) or button.is_ancestor_of(c):
			continue
		if not c.is_visible_in_tree() or c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			continue
		if c.get_global_rect().has_point(pos) and c.is_greater_than(button):
			return c
	return null
