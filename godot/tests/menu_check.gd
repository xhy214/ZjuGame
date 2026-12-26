extends SceneTree
var g
var test_path = "user://menu_test_%d.save" % Time.get_ticks_usec()
func _initialize():
	call_deferred("run")
func load_game():
	g=load("res://scenes/main.tscn").instantiate()
	g.storage.path=test_path
	root.add_child(g)
	for i in 6: await physics_frame
func snap(label):
	if not "--menu-screens" in OS.get_cmdline_user_args(): return
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../screenshots/"+label+".png"))
func click(title):
	for b in g.menu.page.find_children("*","Button",true,false):
		if b.text==title:
			assert(not b.disabled)
			b.pressed.emit()
			return
	assert(false,title)
func run():
	await load_game()
	assert(g.menu.visible and not g.menu.can_resume)
	await snap("home")
	click("怪物图鉴")
	await process_frame
	for target in [6, 5, 4, 2, 0]:
		var pt = g.menu.cards[target].get_global_rect().get_center()
		for down in [true, false]:
			var mouse = InputEventMouseButton.new()
			mouse.position = pt
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.pressed = down
			root.push_input(mouse, true)
		await process_frame
		assert(g.menu.index == target)
	for i in GameConfig.MONSTERS.size():
		await process_frame
		var labels: Array = g.menu.detail.find_children("*","Label",true,false)
		var texts: Array = labels.map(func(node): return node.text)
		for key in ["生命值","攻击","移速","击杀奖励"]:
			assert(texts.has(key))
		assert(not texts.has("体型") and not texts.has(GameConfig.MONSTERS.values()[i].name))
		if GameConfig.MONSTERS.keys()[i] == "cc98": await snap("guide_cc98")
		if GameConfig.MONSTERS.keys()[i] == "twelve_run": await snap("guide_twelve_run")
		if GameConfig.MONSTERS.keys()[i] == "course": await snap("guide_course")
		if i==1: await snap("guide")
		if GameConfig.MONSTERS.keys()[i] == "ebike_rider": await snap("guide_ebike")
		if GameConfig.MONSTERS.keys()[i] == "laohe_boar": await snap("guide_boar")
		if GameConfig.MONSTERS.keys()[i] == "502": await snap("guide_502")
		click("下一只")
	assert(g.menu.index==0 and get_nodes_in_group("monster").is_empty())
	click("返回首页")
	click("新游戏")
	assert(g._playing and FileAccess.file_exists(test_path))
	g._begin_daytime(3)
	g._skip_day_to_night()
	g.player.coins=987
	g.player.give_item("rifle")
	g.player.select_hotbar_slot(g.player.hotbar.find_custom(func(slot): return slot.id=="rifle"))
	g.player.hp=65
	g.world.damage_dorm(24)
	var cell=Vector3i(1,0,-8)
	g.world.place_player_block(cell,"red_brick")
	g.world.damage_player_block(cell,75)
	var hp=g.world.player_blocks[cell].hp
	var m=g._spawn_monster("qizhen_goose",Vector3(1,0,-17))
	var study = g._spawn_monster("502",Vector3(-2,0,-15))
	var terminal = g._spawn_monster("cc98",Vector3(4,0,-16))
	var runner = g._spawn_monster("twelve_run",Vector3(3,0,-22))
	var course = g._spawn_monster("course",Vector3(-4,0,-22))
	course.take_hit(11,Vector3.ZERO)
	var course_hp = course.hp
	runner.take_hit(10,Vector3.ZERO)
	var runner_hp = runner.hp
	terminal.take_hit(12,Vector3.ZERO)
	var terminal_hp = terminal.hp
	study.take_hit(7,Vector3.ZERO)
	var study_hp = study.hp
	m.take_hit(9,Vector3.ZERO)
	var mhp=m.hp
	var pos=m.position
	var attack=m.attack
	assert(is_equal_approx(attack,9.0*1.14))
	var esc = InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	assert(g.menu.visible)
	await snap("home_saved")
	for i in 5: await physics_frame
	assert(m.position==pos)
	click("新游戏")
	click("取消，保留进度")
	click("继续游戏")
	assert(g.player.coins==987)
	g._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert(g.player.camera.find_children("*","SpotLight3D").is_empty())
	var legacy = g.storage.read()
	assert(not legacy.has("light"))
	legacy["light"] = true
	assert(legacy.monsters[2].kind == "cc98")
	legacy.monsters[2].kind = "civil_breacher"
	var written = g.storage.write(legacy)
	assert(written)
	g.queue_free()
	await process_frame
	await process_frame
	await load_game()
	assert(g.menu.can_resume)
	click("继续游戏")
	assert(g.is_night and g.current_day==3 and g.player.hp==65 and g.player.coins==987)
	assert(g.world.player_blocks[cell].hp==hp and g.player.get_active_item_id()=="rifle")
	assert(g.monsters_root.get_child(0).hp==mhp and g.world.dorm_hp==g.world.dorm_max_hp-24)
	var restored_course = g.monsters_root.get_child(4)
	assert(restored_course.mtype == "course" and restored_course.hp == course_hp)
	var restored_runner = g.monsters_root.get_child(3)
	assert(restored_runner.mtype == "twelve_run" and restored_runner.hp == runner_hp)
	var migrated = g.monsters_root.get_child(2)
	assert(migrated.mtype == "cc98" and migrated.hp == terminal_hp)
	var restored = g.monsters_root.get_child(1)
	assert(restored.mtype == "502" and restored.hp == study_hp)
	restored.take_hit(999,Vector3.ZERO)
	assert(g.player.coins == 1002 and g.player.kills == 1)
	g.world.damage_dorm(99999)
	assert(not FileAccess.file_exists(test_path) and not g._playing)
	g.hud.home_clicked.emit()
	assert(not g.menu.can_resume)
	click("新游戏")
	g._show_home()
	click("新游戏")
	click("确认开始新游戏")
	assert(g.current_day==1 and g.player.coins==120)
	g.player.take_damage(99999)
	assert(not FileAccess.file_exists(test_path))
	g.queue_free()
	for i in 4: await process_frame
	print("MENU_TEST_PASS")
	quit()
