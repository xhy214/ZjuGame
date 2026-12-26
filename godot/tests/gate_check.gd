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
	g.storage.path = "res://.godot/gate_test.save"
	root.add_child(g)
	for i in 6: await physics_frame
	await shot("gate_home")
	g._enter_game()
	g._start_new_run()
	g.player.set_physics_process(false)
	g.player.hide()
	g.hud.hide()
	for x in [-19.66,19.66]:
		for z in [-33.6,33.66]:
			var corner := Vector3(x,7,z)
			for i in 8:
				var look := Vector3(sin(i*PI/4),0,cos(i*PI/4))
				g._aim_player_for_shot(corner,corner+look*8,false)
				var eye: Vector3 = g.player.camera.global_position
				assert(absf(eye.x)<20 and eye.z<34 and eye.z>-34.5)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	cam.fov = 54
	cam.position = Vector3(0,2.5,-6)
	cam.look_at(Vector3(0,4,-36))
	await shot("gate_day")
	cam.position = Vector3(19.5,10.2,-30)
	cam.look_at(Vector3(9,2,-37))
	await shot("gate_high")
	cam.position = Vector3(2.6,1.6,-33.6)
	cam.look_at(Vector3(0,2,-37))
	await shot("gate_close")
	cam.position = Vector3(16.5,9,-12)
	cam.look_at(Vector3(21,4,-8))
	await shot("gate_side")
	g._skip_day_to_night()
	g.set_process(false)
	g.world.update_day_night_lighting(true,0.45)
	g.player.position = Vector3(0,0,-20)
	seed(108)
	var lanes := {}
	for day in [1,2]:
		g.current_day = day
		for i in 70:
			g._tick_night_spawner(10.0)
			var enemy = g.monsters_root.get_child(0)
			assert(enemy.position.z < GameConfig.GATE_Z)
			var lane := roundi(enemy.position.x/GameConfig.GATE_PITCH)
			lanes[lane] = true
			assert(absf(enemy.position.x-lane*GameConfig.GATE_PITCH)<=1.25)
			enemy.free()
		assert(lanes.size()==(3 if day==1 else 5))
	var wave := []
	for lane in range(-2,3):
		var kind = ["course","cc98","laohe_boar","qizhen_goose","502"][lane+2]
		wave.append(g._spawn_monster(kind,Vector3(lane*GameConfig.GATE_PITCH,0.05,GameConfig.GATE_SPAWN_Z)))
	for i in 195:
		await physics_frame
		if i==105:
			cam.position = Vector3(0,1.65,-12)
			cam.look_at(Vector3(0,3.8,-36))
			await shot("gate_night")
	for unit in wave:
		print(unit.mtype," ",unit.position)
		assert(unit.position.z>GameConfig.GATE_EXIT_Z and unit.position.y>=-0.1)
	print("GATE_PASS")
	quit()
