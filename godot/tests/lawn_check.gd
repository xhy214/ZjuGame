extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var game = load("res://scenes/main.tscn").instantiate()
	game.storage.path = "res://.godot/lawn_test.save"
	root.add_child(game)
	for i in 5: await physics_frame
	game._enter_game()
	game._start_new_run()
	var world = game.world
	var count := 0
	for z in range(GameConfig.BUILD_MIN_Z, GameConfig.BUILD_MAX_Z + 1):
		for x in range(GameConfig.BUILD_MIN_X, GameConfig.BUILD_MAX_X + 1):
			var cell := Vector3i(x, 0, z)
			assert(world.static_blocks[cell + Vector3i.DOWN] == "grass")
			for level in GameConfig.BUILD_MAX_Y + 1:
				cell.y = level
				assert(world.can_place_player_block(cell, Vector3.ZERO, true))
			cell.y += 1
			assert(not world.place_player_block(cell, "red_brick"))
			count += 1
		for x in [GameConfig.BUILD_MIN_X - 1, GameConfig.BUILD_MAX_X + 1]:
			assert(world.static_blocks.has(Vector3i(x, 0, z)))
	for x in range(-21,22):
		for z in range(-44,35):
			if world.static_blocks.get(Vector3i(x,-1,z)) == "grass": continue
			for level in GameConfig.BUILD_MAX_Y + 1:
				var outside := Vector3i(x,level,z)
				assert(not world.can_place_player_block(outside, Vector3.ZERO, false))
				assert(not world.place_player_block(outside, "wire_trap"))
	var ground := Vector3i(0,-1,-6)
	world.static_blocks[ground] = "slate"
	assert(not world.place_player_block(Vector3i(0,4,-6), "red_brick"))
	world.static_blocks[ground] = "grass"
	assert(world.place_player_block(Vector3i(0,0,-6), "red_brick"))
	assert(world.place_player_block(Vector3i(0,1,-6), "steel_block"))
	print("LAWN_PASS ", count)
	quit()
