extends SceneTree
var g

func _initialize():
	call_deferred("run")

func run():
	g = load("res://scenes/main.tscn").instantiate()
	g.storage.path = "res://.godot/movement_test.save"
	root.add_child(g)
	for i in 6: await physics_frame
	g._enter_game()
	g._start_new_run()
	var p = g.player
	p.first_person_mode = true
	p._apply_camera_mode_visibility()
	p.global_position = Vector3(0.5,0.01,-6.5)
	for i in 6: await physics_frame
	assert(p.is_on_floor())
	p.toggle_perspective_mode()
	await physics_frame
	print("Camera distance ",p.camera.position.length())
	assert(p.camera.position.length()>3.8)
	p.velocity.y=StudentPlayer.JUMP_VEL
	var peak := 0.0
	for i in 60:
		await physics_frame
		peak=maxf(peak,p.position.y)
		if p.is_on_floor():
			print("peak ",peak," duration ",i+1)
			assert(peak>1.2 and peak<1.55 and i<34)
			break
	assert(p.is_on_floor())
	g.world.place_player_block(Vector3i(0,0,-8),"red_brick")
	p.velocity.y=StudentPlayer.JUMP_VEL
	for i in 36:
		if p.position.y>1.03: p.velocity.z=-5.0
		await physics_frame
	assert(p.is_on_floor() and p.position.y>0.98)
	print("MOVEMENT_PASS")
	quit()
