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
	g.storage.path = "res://.godot/halls_test.save"
	root.add_child(g)
	for i in 6: await physics_frame
	g._enter_game()
	g._start_new_run()
	var f = g.facilities
	g.world.damage_dorm(100)
	for day in 11:
		g._begin_daytime(day+1)
		var n := int(day>=1)+int(day>=5)+int(day>=10)
		assert(f.halls.size()==n)
		assert(g.world.dorm_hp==900+n*200 and g.world.dorm_max_hp==1000+n*200)
		await physics_frame
	g.player.set_physics_process(false)
	for i in 6:
		g._aim_player_for_shot(Vector3(0,0,23),Vector3(0,1.3,25),true)
		await physics_frame
	g.player.give_item("steel_block",20)
	await press_e()
	assert(f.active==1)
	assert(f.overlay.is_visible_in_tree())
	await shot("hall_metal")
	f.rows.get_child(4).pressed.emit()
	assert(f.owns("rifle") and f.steel_count()==5)
	f.rows.get_child(4).pressed.emit()
	assert(g.player.weapon_damage("rifle")>40 and f.steel_count()==0)
	await press_e()
	assert(f.active==-1)
	var data=g.storage.snapshot(g)
	g._start_new_run()
	assert(f.halls.size()==0 and g.world.dorm_max_hp==1000)
	g.storage.restore(g,data)
	assert(f.halls.size()==3 and g.world.dorm_hp==1500 and g.player.weapon_damage("rifle")>40)
	for rect in g.world.base_footprints:
		var spawn := Vector3(rect.get_center().x,0,rect.position.y-1)
		var unit = g._spawn_monster("qizhen_goose",spawn)
		unit._atk_cd=0
		var health = g.world.dorm_hp
		unit._physics_process(0.016)
		assert(g.world.dorm_hp<health)
		unit.free()
	var legacy=data.duplicate(true)
	legacy.erase("facilities")
	legacy.player.hotbar[4]={"id":"sentry_turret","count":2}
	legacy.blocks.append({"id":"sentry_turret"})
	assert(g.storage.write(legacy))
	var migrated=g.storage.read()
	assert(migrated.player.coins==legacy.player.coins+120 and migrated.player.hotbar[4].id=="" and migrated.blocks.is_empty())
	g.player.hide()
	g.hud.hide()
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	cam.fov=66
	cam.position=Vector3(0,16,10)
	cam.look_at(Vector3(0,2,23))
	await shot("halls")
	for i in 3:
		assert(f.halls[i].get_node("Furnishings").mesh.get_surface_count()>0)
		var x := (i-1)*13
		cam.fov=91
		cam.position=Vector3(x,1.74,17.28)
		cam.look_at(Vector3(x,2.55,20.55))
		await shot("hall"+str(i))
		cam.fov=76
		cam.position=Vector3(x,1.65,20.8)
		cam.look_at(Vector3(x,1.6,28))
		await shot("inside_hall"+str(i))
	print("HALLS_PASS")
	quit()
