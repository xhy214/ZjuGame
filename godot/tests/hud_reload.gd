extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var game = load("res://scenes/main.tscn").instantiate()
	game.storage.path = "res://.godot/hud_test.save"
	root.add_child(game)
	for i in 5: await physics_frame
	game._enter_game()
	game._start_new_run()
	var p = game.player
	var hud = game.hud
	p.select_hotbar_slot(1)
	p.gun_clips.pistol = 5
	p.buff_speed_timer = 10
	p.buff_tough_timer = 10
	p.buff_haste_timer = 10
	p.start_gun_reload()
	await process_frame
	await process_frame
	assert(hud._reload_lbl.visible and not hud._hotbar_cnts[1].visible)
	assert(hud._reload_lbl.get_parent() == hud._hotbar_icons[1].get_parent())
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../screenshots/reload.png"))
	p.select_hotbar_slot(0)
	await process_frame
	await process_frame
	assert(not hud._reload_lbl.visible and hud._hotbar_cnts[1].visible)
	p.select_hotbar_slot(1)
	p.start_gun_reload()
	for i in 120: await physics_frame
	assert(not hud._reload_lbl.visible and hud._hotbar_cnts[1].text == "18/∞")
	print("HUD_RELOAD_PASS")
	quit()
