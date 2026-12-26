extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var course := "--course" in OS.get_cmdline_user_args()
	var runner := "--runner" in OS.get_cmdline_user_args()
	var cc98 := "--cc98" in OS.get_cmdline_user_args()
	var bike := "--ebike" in OS.get_cmdline_user_args()
	var boar := "--boar" in OS.get_cmdline_user_args()
	var target := "ebike_rider" if bike else "502"
	if course: target = "course"
	if runner: target = "twelve_run"
	if cc98: target = "cc98"
	if boar: target = "laohe_boar"
	var game = load("res://scenes/main.tscn").instantiate()
	game.storage.path = "res://.godot/502_test.save"
	root.add_child(game)
	for i in 5: await physics_frame
	game._enter_game()
	game._start_new_run()
	game.current_day = 4 if boar or course else (3 if cc98 or runner else 2)
	game._skip_day_to_night()
	game.set_process(false)
	game.player.set_physics_process(false)
	game.player.hide()
	game.hud.hide_transient_banners()
	seed(502)
	var enemy: ModernMonster
	for i in 100:
		game._tick_night_spawner(10.0)
		var unit = game.monsters_root.get_child(0)
		if unit.mtype == target:
			enemy = unit
			break
		unit.free()
	assert(enemy != null and enemy.position.z < -30)
	assert(enemy.model_root.find_children("*","Label3D",true,false).is_empty())
	enemy.position = Vector3(0.5,0,-9)
	enemy.model_root.rotation.y = PI
	if runner and DisplayServer.get_name() != "headless":
		var view := Camera3D.new()
		root.add_child(view)
		view.make_current()
		view.fov = 42
		view.position = Vector3(3.38,1.65,-5.2)
		view.look_at(Vector3(0.48,0.79,-7.5))
		for step in 15: await physics_frame
		await RenderingServer.frame_post_draw
		var file := ProjectSettings.globalize_path("res://../screenshots/twelve_run_night.png")
		var saved := root.get_texture().get_image().save_png(file)
		assert(saved == OK)
		view.queue_free()
		enemy.position = Vector3(0.5,0,-9)
	var cell := Vector3i(0,0,-5)
	game.world.place_player_block(cell,"red_brick")
	var hp = game.world.player_blocks[cell].hp
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	cam.fov = 47
	cam.position = Vector3(3.8,3.05,-2.75) if boar else Vector3(2.35,1.65,-2.45)
	if runner: cam.position = Vector3(3.15,1.92,-2.32)
	if cc98: cam.position = Vector3(2.4,1.67,-2.1)
	cam.look_at(Vector3(0.25,0.9,-6.5))
	for i in 30: await physics_frame
	if bike:
		assert(absf(enemy._front_wheel.rotation.x) > 0.01)
		assert(is_equal_approx(enemy._front_wheel.rotation.x, enemy._rear_wheel.rotation.x))
	if runner:
		assert(enemy._shoes.size() == 8)
		assert(absf(enemy._shoes[0].rotation.x - enemy._shoes[1].rotation.x) > 0.001)
		for i in 50:
			if game.world.player_blocks[cell].hp < hp: break
			await physics_frame
		for i in 6: await physics_frame
		assert(enemy._upper_jaw.rotation.x > 0.2 and enemy._lower_jaw.rotation.x < -0.2)
	elif course:
		assert(is_equal_approx(enemy.leg_l.rotation.x,-enemy.leg_r.rotation.x))
		for i in 120:
			if game.world.player_blocks[cell].hp < hp: break
			await physics_frame
		for i in 6: await physics_frame
		assert(enemy.arm_r.rotation.x > 0.7)
	elif cc98:
		for i in 100:
			if game.world.player_blocks[cell].hp < hp: break
			await physics_frame
		for i in 6: await physics_frame
		assert(enemy._claw.rotation.x < -0.7)
	elif boar:
		assert(enemy._boar_legs.size() == 4)
		assert(is_equal_approx(enemy._boar_legs[0].rotation.x, -enemy._boar_legs[2].rotation.x))
		for i in 80:
			if game.world.player_blocks[cell].hp < hp: break
			await physics_frame
		for i in 6: await physics_frame
		assert(enemy._boar_breath.visible)
		var snout = enemy._boar_head.global_transform * (Vector3(0,-1.8,9.22) * 0.087)
		assert(snout.z < cell.z)
		var puff_end = enemy._boar_breath.global_transform * (Vector3(0,-1.3,2.94) * 0.087)
		assert(puff_end.z < cell.z)
	else:
		for i in 34: await physics_frame
	assert(enemy.position.z > -8)
	assert(is_equal_approx(hp-game.world.player_blocks[cell].hp,GameConfig.MONSTERS[target].attack * (1.0 + (game.current_day - 1) * 0.07)))
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var path := ProjectSettings.globalize_path("res://../screenshots/%s_game.png" % target)
		var result := root.get_texture().get_image().save_png(path)
		assert(result == OK)
	print("STUDY_TEST_PASS ",target)
	quit()
