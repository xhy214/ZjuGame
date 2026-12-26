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
	g.storage.path = "res://.godot/build_input_test.save"
	root.add_child(g)
	for i in 6: await physics_frame
	g._enter_game()
	g._start_new_run()
	g.hud.hide_transient_banners()
	var player = g.player
	player.select_hotbar_slot(2)
	var count = player.hotbar[2].count
	for i in 5:
		g._aim_player_for_shot(Vector3(0.5,0,-3.5),Vector3(0.5,0,-6.5),true)
		await physics_frame
	await click(MOUSE_BUTTON_RIGHT)
	assert(g.world.player_blocks.is_empty() and player.hotbar[2].count == count)
	await click(MOUSE_BUTTON_LEFT)
	assert(g.world.player_blocks.size()==1 and player.hotbar[2].count == count-1)
	await click(MOUSE_BUTTON_RIGHT)
	assert(g.world.player_blocks.is_empty() and player.hotbar[2].count == count)
	await click(MOUSE_BUTTON_RIGHT)
	assert(g.world.player_blocks.is_empty() and player.hotbar[2].count == count)
	print("BUILD_INPUT_PASS")
	if DisplayServer.get_name()=="headless":
		quit()
		return
	g.hud.hide()
	await create_timer(1.1).timeout
	player.hide()
	player.set_physics_process(false)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	var previous: Image
	var peak := 0.0
	for i in 65:
		cam.position = Vector3(-4+i*0.125,2,-18)
		cam.look_at(cam.position+Vector3(0,2.8,24))
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		frame.resize(160,90,Image.INTERPOLATE_BILINEAR)
		if previous:
			var change := 0.0
			for y in 45:
				for x in 160:
					change += absf(previous.get_pixel(x,y).get_luminance()-frame.get_pixel(x,y).get_luminance())
			peak = maxf(peak,change/7200.0)
		previous = frame
		if i==32: await shot("fixed_signs")
	cam.look_at(Vector3(30,7,-35))
	await shot("gate_corner")
	print("PAN peak mean brightness delta ",peak)
	assert(peak<0.1)
	quit()

func click(button: MouseButton):
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = down
		event.position = root.size * 0.5
		root.push_input(event)
	for i in 3: await physics_frame
