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
	g.storage.path = "res://.godot/interior_test.save"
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
	cam.fov = 64
	for view in [
		["front",Vector3(0,3,-19),Vector3(0,5.2,5)],
		["dining",Vector3(-12.1,1.68,6.28),Vector3(-13.4,1.48,13.7)],
		["room",Vector3(-0.2,1.65,8.65),Vector3(0,1.25,13.5)],
		["shop",Vector3(11.88,1.65,5.12),Vector3(12.5,1.59,9.7)],
		["aisle",Vector3(12.3,1.65,9.94),Vector3(9.8,1.32,13.32)]
	]:
		g.player.position = view[1]-Vector3.UP*1.6
		cam.position = view[1]
		cam.look_at(view[2])
		await shot("detail_"+view[0])
	quit()
