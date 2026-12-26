extends SceneTree
var g

func _initialize():
	call_deferred("run")

func shot(label: String):
	if DisplayServer.get_name() == "headless": return
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://../screenshots/"+label+".png")
	var err := image.save_png(path)
	assert(err == OK)

func run():
	g = load("res://scenes/main.tscn").instantiate()
	g.storage.path = "res://.godot/sign_test.save"
	root.add_child(g)
	for i in 6: await physics_frame
	g._enter_game()
	g._start_new_run()
	g.hud.hide_transient_banners()
	for view in [
		["seal",Vector3(0,0,-12),Vector3(0,5,6)],
		["entry",Vector3(0,0,-3),Vector3(0,4.8,6)],
		["food",Vector3(-12.5,0,12),Vector3(-12.5,1.35,13.86)],
		["bed",Vector3(-2,0,12),Vector3(-3.28,0.65,12.87)],
		["store",Vector3(12.5,0,6.24),Vector3(12.5,1.62,9.12)]
	]:
		for i in 6:
			g._aim_player_for_shot(view[1],view[2],true)
			await physics_frame
		await shot(view[0])
		for sign in g.world.find_children("*","Label3D",true,false):
			assert(sign.visible and sign.visibility_range_end == 0)
		assert(g.hud._hover_lbl.visible == (view[0] in ["food","store","bed"]))
	assert(g.world.find_children("*","Label3D",false,false).size() == 3)
	assert(g.world.get_node("ZjuDormInterior").find_children("*","Label3D",true,false).is_empty())
	var menu = g.world.get_node("ZjuCanteenInterior").find_children("*","Label3D",true,false)
	assert(menu.size() == GameConfig.CANTEEN_STALLS.size())
	for i in menu.size(): assert(menu[i].text == GameConfig.CANTEEN_STALLS[i].stall_title)
	print("SIGN_PASS")
	quit()
