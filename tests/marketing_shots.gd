extends Node
## Store-Screenshots in 1920x1080 (nicht Teil des Spiels, nicht im Export).
## Aufruf: xvfb-run -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 res://tests/marketing_shots.tscn

const OUT: String = "user://marketing/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	get_window().size = Vector2i(1920, 1080)
	await _run()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + name + ".png")
	print("shot ", name)


func _run() -> void:
	Game.new_game()
	Game.set_locale("de")
	var menu: Node = load("res://ui/main_menu.tscn").instantiate()
	add_child(menu)
	await _frames(40)
	await _shot("01_titel")
	menu.queue_free()
	await _frames(2)

	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	var cam: Camera3D = Camera3D.new()
	cam.fov = 70.0
	main.add_child(cam)
	cam.current = true
	main.get_node("HUD").hide()

	# 1) Der riesige Teppich
	cam.position = Vector3(-7.5, 2.4, 6.5)
	cam.look_at(Vector3(2.0, 0.2, -6.0))
	await _frames(15)
	await _shot("02_riesiger_teppich")

	# 2) Halb sauber gesaugt: Bahnen im Teppich
	var field: CrumbField = Game.crumb_field
	for x in range(-8, 9):
		for z in range(-6, 7):
			if (x + 8) % 4 < 2:
				field.take_at(Vector3(x * 0.5 + 1.0, 0.02, z * 0.5), 0.3, 20000)
	cam.position = Vector3(3.0, 1.5, 4.5)
	cam.look_at(Vector3(1.0, 0.0, 0.0))
	await _frames(15)
	await _shot("03_sauber_gesaugt")

	# 3) Gameplay mit HUD, Fund-Karte
	main.get_node("HUD").show()
	var player: Node3D = main.get_node("Player")
	player.get_node("Head/Camera3D").current = true
	player.global_position = Vector3(-2.0, 0.05, 3.0)
	player.rotation.y = deg_to_rad(20)
	player.get_node("Head").rotation.x = deg_to_rad(-35)
	Game.money = 12345.0
	Game.levels["W4"] = 1
	Game._recompute()
	Game.upgrade_bought.emit("W4", 1)
	Game.found_items["remote"] = 1
	Game.item_found.emit("remote", 860.0)
	await _frames(10)
	await _shot("04_fund_fernbedienung")
	await _frames(240)

	# 4) Shop
	Game.money = 2.0e6
	main.get_node("Shop").open()
	await _frames(20)
	await _shot("05_shop")
	main.get_node("Shop").close()

	# 5) Sofa auf Wagenhebern, Zonen
	Game.crumbs_collected = 4.0e6
	Game.money = 1.0e15
	for z in range(1, 6):
		Game.buy("Z%d" % z)
	main.get_node("HUD").hide()
	cam.current = true
	cam.position = Vector3(-2.8, 1.5, -6.5)
	cam.look_at(Vector3(0.0, 0.4, -10.3))
	await _frames(90)
	await _shot("06_sofa_wagenheber")

	# 6) Schwiegermutter und Katze
	var life: Node = main.get_node("RoomLife")
	Game.has_mother_in_law = true
	Game.mother_time_left = 30.0
	life.call("_start_visit")
	life.set("_cat_target", Vector3(-7.0, 0, 8.4))
	await _frames(120)
	cam.position = Vector3(-5.0, 1.5, 6.0)
	cam.look_at(Vector3(-7.6, 0.9, 10.0))
	await _frames(10)
	await _shot("07_schwiegermutter")

	# 7) Der Ring glitzert
	Game.ring_revealed.emit(Vector3(1.5, 0.02, 1.0))
	cam.position = Vector3(1.5, 1.2, 3.0)
	cam.look_at(Vector3(1.5, 0.3, 1.0))
	await _frames(30)
	await _shot("08_ring")
	main.queue_free()
	await _frames(3)

	# 8) Antrag
	var proposal: Node3D = load("res://scenes/proposal.tscn").instantiate()
	add_child(proposal)
	await _frames(20)
	for i in 5:
		proposal.call("_next_step")
		proposal.set("_step_timer", -1000.0)
		await _frames(60 if i < 3 else 220)
	await _shot("09_antrag")
