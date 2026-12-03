extends Node
## Hilfsskript für Vorschaubilder (nicht Teil des Spiels, nicht im Export).
## Aufruf: xvfb-run godot --rendering-driver opengl3 res://tests/screenshots.tscn
## Bilder landen in user://shots/.

const OUT: String = "user://shots/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	get_window().size = Vector2i(1280, 720)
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
	var menu: Node = load("res://ui/main_menu.tscn").instantiate()
	add_child(menu)
	await _frames(30)
	await _shot("01_menu")
	for id in ["remote", "sock", "coin_big", "lego", "key"]:
		Game.found_items[id] = 2
	menu.call("_show_collection")
	await _frames(5)
	menu.get("_collection").call("_show_find", "remote", 2)
	await _frames(20)
	await _shot("01c_collection")
	for fid in ["bottle", "can", "toy_car", "lego"]:
		Game.found_items[fid] = 1
		menu.get("_collection").call("refresh")
		menu.get("_collection").call("_show_find", fid, 1)
		await _frames(25)
		await _shot("01c_find_" + fid)
	menu.queue_free()
	await _frames(2)

	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(5)
	var cam: Camera3D = Camera3D.new()
	main.add_child(cam)
	cam.position = Vector3(0, 1.6, 0.0)
	cam.look_at(Vector3(0, 0.0, -2.0))
	cam.current = true
	main.get_node("HUD").hide()
	await _frames(10)
	await _shot("01b_carpet_detail")
	cam.position = Vector3(-6.0, 1.6, 6.0)
	cam.look_at(Vector3(4.0, 1.0, -8.0))
	await _frames(10)
	await _shot("01d_room_a")
	cam.position = Vector3(4.0, 1.6, -6.0)
	cam.look_at(Vector3(-2.0, 1.0, 10.0))
	await _frames(10)
	await _shot("01e_room_b")
	cam.position = Vector3(0, 1.7, 5.0)
	cam.look_at(Vector3(0, 0.8, 10.5))
	await _frames(10)
	await _shot("01f_tv_corner")
	cam.position = Vector3(8.0, 1.7, -6.5)
	cam.look_at(Vector3(11.0, 0.8, -10.5))
	await _frames(10)
	await _shot("01g_office")
	cam.position = Vector3(0, 2.5, -4.0)
	cam.look_at(Vector3(0, 0.3, -10.2))
	cam.current = true
	main.get_node("HUD").hide()
	await _frames(10)
	await _shot("02_sofa_locked")
	main.get_node("HUD").show()
	Game.found_items["remote"] = 1
	Game.item_found.emit("remote", 1234.0)
	await _frames(8)
	await _shot("02b_find_card")
	Game.money = 2500.0
	main.get_node("Shop").open()
	await _frames(15)
	await _shot("02c_shop")
	main.get_node("Shop").set("_category", "Werkzeug")
	main.get_node("Shop").call("_rebuild_all")
	await _frames(10)
	await _shot("02d_shop_helpers")
	main.get_node("Shop").close()
	Game.money = 0.0
	main.get_node("HUD").hide()
	Game.crumbs_collected = 4.0e6
	Game.money = 1.0e15
	for z in range(1, 6):
		Game.buy("Z%d" % z)
	await _frames(90)
	await _shot("03_sofa_open")
	cam.position = Vector3(11.6, 1.8, 1.5)
	cam.look_at(Vector3(13.8, 0.2, 1.5))
	await _frames(5)
	await _shot("04_radiator")
	cam.position = Vector3(-12.2, 1.7, 0.2)
	cam.look_at(Vector3(-13.6, 1.4, -2.5))
	await _frames(5)
	await _shot("05_shelf")
	cam.position = Vector3(0, 2.0, 4.8)
	cam.look_at(Vector3(0, 0.0, 7.4))
	await _frames(5)
	await _shot("06_carpet_edge")
	# Tür, Katze, Schwiegermutter
	var life: Node = main.get_node("RoomLife")
	Game.has_mother_in_law = true
	Game.mother_time_left = 30.0
	life.call("_start_visit")
	life.set("_cat_target", Vector3(-7.0, 0, 8.6))
	await _frames(90)
	cam.position = Vector3(-5.5, 1.5, 6.5)
	cam.look_at(Vector3(-7.6, 0.8, 10.0))
	await _frames(10)
	await _shot("06c_life")
	Game.mother_time_left = 0.0

	# Suchwerkzeuge aus Spielersicht
	for id in ["F1", "F1", "F1", "F3", "F5", "F3", "F6"]:
		Game.buy(id)
	Game.levels["F6"] = 1
	Game.levels["F7"] = 1
	Game._recompute()
	Game.upgrade_bought.emit("F7", 1)
	var player: Node3D = main.get_node("Player")
	var rp: Vector3 = Game.ring_world_position()
	player.global_position = Vector3(rp.x - 1.2, 0.05, rp.z + 0.8) if rp.y < 1.0 else Vector3(-5.6, 0.05, -1.4)
	player.look_at(Vector3(rp.x, player.global_position.y, rp.z))
	player.get_node("Head").rotation.x = deg_to_rad(-30)
	player.get_node("Head/Camera3D").current = true
	main.get_node("HUD").show()
	await _frames(40)
	await _shot("06b_search_tools")
	# Große Sauger: Laubsauger-Wirbel und Schwarzes Loch
	Game.levels["W7"] = 1
	Game._recompute()
	Game.upgrade_bought.emit("W7", 1)
	main.get_node("HUD").hide()
	player.global_position = Vector3(0, 0.05, 2.0)
	player.rotation = Vector3.ZERO
	player.get_node("Head").rotation.x = deg_to_rad(-45)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Input.action_press("collect")
	await _frames(40)
	await _shot("06d_leafblower")
	Game.levels["W10"] = 1
	Game._recompute()
	Game.upgrade_bought.emit("W10", 1)
	await _frames(40)
	await _shot("06e_blackhole")
	Input.action_release("collect")
	cam.current = true
	main.get_node("HUD").hide()
	Game.ring_state = "hidden"
	Game.ring_revealed.emit(Vector3(1.0, 0.02, 2.0))
	cam.position = Vector3(1.0, 1.4, 3.5)
	cam.look_at(Vector3(1.0, 0.3, 2.0))
	await _frames(20)
	await _shot("07_ring")
	main.queue_free()
	await _frames(3)

	var proposal: Node3D = load("res://scenes/proposal.tscn").instantiate()
	add_child(proposal)
	await _frames(40)
	await _shot("08_found")
	for i in 4:
		proposal.call("_next_step")
		proposal.set("_step_timer", -1000.0)
		await _frames(60 if i < 3 else 200)
	await _shot("09_partner_arrives")
	proposal.call("_next_step")
	proposal.set("_step_timer", -1000.0)
	await _frames(120)
	await _shot("10_kneel")
	proposal.call("_next_step")
	proposal.call("_next_step")
	proposal.set("_step_timer", -1000.0)
	await _frames(25)
	await _shot("11_yes")
	for i in 3:
		proposal.call("_next_step")
		await _frames(10)
	await _frames(20)
	await _shot("12_stats")
	proposal.queue_free()
	await _frames(3)

	# Figuren-Galerie
	var stage: Node3D = Node3D.new()
	add_child(stage)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.85, 0.8, 0.72)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 0.95, 0.9)
	env.environment.ambient_light_energy = 0.7
	stage.add_child(env)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-40), deg_to_rad(20), 0)
	stage.add_child(sun)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for i in 8:
		var p: Partner = Partner.new(Partner.random_traits(rng))
		p.position = Vector3(-3.15 + i * 0.9, 0, 0)
		stage.add_child(p)
	var gc: Camera3D = Camera3D.new()
	stage.add_child(gc)
	gc.position = Vector3(0, 1.1, 4.2)
	gc.look_at(Vector3(0, 0.95, 0))
	gc.current = true
	await _frames(5)
	await _shot("13_partners")
