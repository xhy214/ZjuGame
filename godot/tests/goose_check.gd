extends SceneTree

func _initialize():
	call_deferred("run")


func run():
	var game = load("res://scenes/main.tscn").instantiate()
	game.storage.path = "res://.godot/goose_test.save"
	root.add_child(game)
	for i in 6:
		await physics_frame
	game._enter_game()
	game._start_new_run()
	game.current_day = 7
	game._skip_day_to_night()
	game.player.set_physics_process(false)
	game.player.hide()
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	cam.position = Vector3(0, 1.65, 0)
	cam.look_at(Vector3(0, 0.8, -6))
	var flock: Array[ModernMonster] = []
	for i in 16:
		var pos := Vector3((i % 4 - 1.5) * 1.75, 0.05, -8 - floori(i/4.0) * 3)
		var goose: ModernMonster = game._spawn_monster("qizhen_goose", pos)
		goose.model_root.rotation.y = PI
		flock.append(goose)
		assert(goose.wing_l.mesh == flock[0].wing_l.mesh)
		assert(goose.leg_l != goose.leg_r)
		assert(goose.model_root.get_node("QizhenGoose").get_child_count() == 5)
	for i in 60:
		await physics_frame
	assert(flock[1].position.z > -6)
	assert(flock[1].wing_l.rotation.z == -flock[1].wing_r.rotation.z)
	assert(flock[1].leg_l.position.y >= 0.26 and flock[1].leg_r.position.y >= 0.26)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := ProjectSettings.globalize_path("res://../screenshots/goose_game.png")
		var err := image.save_png(path)
		assert(err == OK)
	print("GOOSE_TEST_PASS")
	quit()
