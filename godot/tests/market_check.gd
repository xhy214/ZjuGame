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

func press_e():
	for down in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_E
		event.keycode = KEY_E
		event.pressed = down
		root.push_input(event)
	await process_frame

func run():
	g = load("res://scenes/main.tscn").instantiate()
	g.storage.path = "res://.godot/market_test.save"
	root.add_child(g)
	for i in 6: await physics_frame
	g._enter_game()
	g._start_new_run()
	g.player.set_physics_process(false)
	g.player.hide()
	g.hud.hide()
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	cam.fov = 72
	var views = [
		["campus_market",Vector3(0,3.2,-17),Vector3(0,4.5,6)],
		["market_entry",Vector3(12.5,1.68,5.56),Vector3(12.5,1.59,9.4)],
		["market_aisles",Vector3(12.6,1.67,9.85),Vector3(12.5,1.46,15.2)],
		["market_floor",Vector3(10.18,2.26,6.35),Vector3(13.75,1.28,10.7)]
	]
	for v in views:
		cam.position = v[1]
		cam.look_at(v[2])
		await shot(v[0])
	g.player.show()
	g.player.camera.make_current()
	g.hud.show()
	g.hud.hide_transient_banners()
	g.player.select_hotbar_slot(6)
	for aim in [Vector3(12.5,1.62,9.12),Vector3(12.5,0.66,8.2)]:
		for i in 4:
			await physics_frame
			g._aim_player_for_shot(Vector3(12.5,0,6.24),aim,true)
		assert(g.player._hovered_interactable != null)
		await press_e()
		assert(g.hud.is_shop_open())
		await press_e()
		assert(not g.hud.is_shop_open())
	var market = g.world.get_node("QizhenMarket")
	assert(market.find_children("*","Label3D",true,false).is_empty())
	g._aim_player_for_shot(Vector3(12.5,0,6.24),Vector3(12.5,1.62,9.12),false)
	await press_e()
	assert(g.hud.is_shop_open() and g.player.ui_modal_open)
	await shot("market_shop")
	g.hud.shop_order_clicked.emit("shop_brick")
	assert(g.player.coins == 105 and g.player.hotbar[2].count == 56)
	g._close_all_modals()
	var space = g.world.get_world_3d().direct_space_state
	# Walk around each end of checkout, then turn into the central aisle.
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.74
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = CampusVoxelWorld.LAYER_STATIC_WORLD | CampusVoxelWorld.LAYER_INTERACTABLE
	query.exclude = [g.player.get_rid()]
	for side in [-1.0,1.0]:
		var outer: float = 12.5 + side*2.1
		var inner: float = 12.5 + side*1.0
		var start := Vector3(12.5,0.9,5.2)
		for point in [Vector3(12.5,0.9,6.65),Vector3(outer,0.9,6.65),Vector3(outer,0.9,9.46),Vector3(inner,0.9,9.46),Vector3(inner,0.9,14.35)]:
			query.transform = Transform3D(Basis.IDENTITY,start)
			query.motion = point-start
			assert(space.cast_motion(query)[0] == 1.0, str(point))
			start = point
	print("MARKET_TEST_PASS")
	quit()
