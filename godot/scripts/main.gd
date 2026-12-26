extends Node3D

const UI_FONT := preload("res://fonts/ui_sans_sc.ttf")

var sfx: SfxManager = null
var world: CampusVoxelWorld = null
var player: StudentPlayer = null
var hud: GameHUD = null
var monsters_root: Node3D = null

var current_day: int = 1
var is_night: bool = false
var phase_time_left: float = GameConfig.DAY_DURATION
var is_game_over: bool = false

var _spawn_cd: float = 1.0
var _night_spawned_count: int = 0
var _capture_mode: bool = false
var menu := preload("res://scripts/home_menu.gd").new()
var storage := preload("res://scripts/run_save.gd").new()
var facilities := preload("res://scripts/facilities.gd").new()
const COMBO_PITCHES := [1.0, 1.122, 1.260, 1.498, 1.682, 2.0]
var _playing := false
var _suspended := false
var _save_cd := 30.0
var _combo_count: int = 0
var _combo_timer: float = 0.0
var _is_web := false
var _web_pointer_armed := false
var _web_want_lock_cached := false
var _web_pc_open := false
var _web_unload_cb: Variant = null
var _web_pc_close_cb: Variant = null


func _init() -> void:
	ThemeDB.fallback_font = UI_FONT


func _ready() -> void:
	randomize()
	_is_web = OS.has_feature("web")
	var args := OS.get_cmdline_user_args()
	_capture_mode = ("--capture-views" in args)
	if _is_web:
		_bind_web_lifecycle_save()

	sfx = SfxManager.new()
	add_child(sfx)
	sfx.setup()

	world = CampusVoxelWorld.new()
	add_child(world)
	world.setup(sfx)
	world.dorm_destroyed.connect(_on_dorm_destroyed)

	monsters_root = Node3D.new()
	monsters_root.name = "MonstersRoot"
	add_child(monsters_root)

	player = StudentPlayer.new()
	add_child(player)
	player.setup(sfx, world)
	player.sleep_requested.connect(_on_dorm_sleep_requested)
	player.pc_requested.connect(_open_dorm_pc)
	player.market_requested.connect(_open_market_shop)
	player.player_died.connect(_on_player_died)

	hud = GameHUD.new()
	add_child(hud)
	hud.setup(player, world)
	add_child(facilities)
	facilities.setup(self)
	hud.tab_close_clicked.connect(_close_all_modals)
	hud.shop_order_clicked.connect(_on_shop_order_clicked)
	hud.shop_close_clicked.connect(_close_all_modals)
	hud.pc_close_clicked.connect(_close_all_modals)
	hud.home_clicked.connect(_show_home)
	add_child(menu)
	menu.new_game.connect(_new_game)
	menu.resume_game.connect(_resume_game)
	_freeze(true)
	hud.hide()

	# Ensure physics static chunk collider is registered before first raycasts
	await get_tree().physics_frame
	await get_tree().physics_frame

	if _capture_mode:
		_enter_game()
		_start_new_run()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_run_capture_views_sequence()
	else:
		_show_home()


func _freeze(frozen: bool) -> void:
	_playing = not frozen
	for node in [player, world, monsters_root]:
		node.process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT


func _sync_web_want_lock(want: bool) -> void:
	if not _is_web or _web_want_lock_cached == want:
		return
	_web_want_lock_cached = want
	if OS.has_feature("web") and Engine.has_singleton("JavaScriptBridge"):
		var arg := "true" if want else "false"
		JavaScriptBridge.eval("if (window.__zjuSetPointerLockWanted) window.__zjuSetPointerLockWanted(%s); else window.__zjuWantsPointerLock = %s;" % [arg, arg], true)


func _close_web_dorm_pc() -> void:
	if not _web_pc_open:
		return
	_web_pc_open = false
	if _is_web and Engine.has_singleton("JavaScriptBridge"):
		JavaScriptBridge.eval("if (window.__zjuCloseDormPc) window.__zjuCloseDormPc(true);", true)


func _show_home() -> void:
	_web_pointer_armed = false
	_close_web_dorm_pc()
	hud.set_pc_open(false)
	_sync_web_want_lock(false)
	_suspended = _playing and not is_game_over
	var data := storage.snapshot(self) if _suspended else storage.read()
	var note := ""
	if _suspended and not storage.write(data):
		note = "写入失败，进度仅在本次运行中保留"
	elif not _suspended and data.is_empty() and FileAccess.file_exists(storage.path):
		note = "存档无法读取"
	_freeze(true)
	player.hide()
	hud.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not _capture_mode:
		sfx.set_bgm_mode("bgm_day", false)
	menu.open(data, note)


func _enter_game() -> void:
	_web_pointer_armed = false
	_sync_web_want_lock(true)
	menu.hide()
	player.camera.make_current()
	player.show()
	hud.show()
	_freeze(false)
	_suspended = false
	_save_cd = 30.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _new_game() -> void:
	menu.saved = {}
	_enter_game()
	player.first_person_mode = false
	_start_new_run()
	_save_run()


func _resume_game() -> void:
	var suspended := _suspended
	_enter_game()
	if not suspended:
		_start_new_run()
		storage.restore(self, menu.saved)
	sfx.set_bgm_mode("bgm_night" if is_night else "bgm_day", is_night and phase_time_left < 22.0)
	menu.saved = {}


func _save_run() -> void:
	if _playing and not _capture_mode and not is_game_over:
		_save_cd = 30.0
		if not storage.write(storage.snapshot(self)):
			hud.show_toast("自动存档失败，请检查本地存储空间")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or (_is_web and what == NOTIFICATION_APPLICATION_FOCUS_OUT):
		_save_run()


func _bind_web_lifecycle_save() -> void:
	if not Engine.has_singleton("JavaScriptBridge"):
		return
	_web_unload_cb = JavaScriptBridge.create_callback(_on_web_lifecycle_event)
	_web_pc_close_cb = JavaScriptBridge.create_callback(_on_web_pc_closed)
	var win := JavaScriptBridge.get_interface("window")
	var doc := JavaScriptBridge.get_interface("document")
	if win != null:
		win.addEventListener("pagehide", _web_unload_cb)
		win.addEventListener("beforeunload", _web_unload_cb)
		win.__zjuGodotPcClosed = _web_pc_close_cb
	if doc != null:
		doc.addEventListener("visibilitychange", _web_unload_cb)


func _on_web_pc_closed(_args: Array) -> void:
	_web_pc_open = false
	if _playing and not is_game_over:
		_close_all_modals()


func _on_web_lifecycle_event(_args: Array) -> void:
	_save_run()


func _start_new_run() -> void:
	is_game_over = false
	hud.hide_end_screen()
	_close_all_modals()

	_clear_monsters()
	world.clear_all_player_blocks()
	facilities.reset()
	world.reset_dorm()
	player.reset_for_new_game()

	current_day = 1
	_spawn_cd = 1.0
	_night_spawned_count = 0
	_begin_daytime(1)
	if not _capture_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _begin_daytime(day_num: int) -> void:
	current_day = day_num
	facilities.unlock(day_num)
	is_night = false
	phase_time_left = GameConfig.DAY_DURATION
	_clear_monsters()
	world.update_day_night_lighting(false, 0.0)
	if not _capture_mode:
		sfx.set_bgm_mode("bgm_day", false)
	if day_num == 1:
		hud.show_toast("紫金港沦陷，校门洞开。入夜前在草坪筑起防线！", Color("ffd778"))
		return
	hud.show_toast("第 %d 天天亮 · 可去启真超市买物资、去大食堂买饭或在平地搭防线" % day_num, Color(1.0, 0.90, 0.48))


func _begin_nighttime() -> void:
	is_night = true
	phase_time_left = GameConfig.NIGHT_DURATION
	_spawn_cd = 1.2
	_night_spawned_count = 0
	_close_all_modals()
	world.update_day_night_lighting(true, 0.0)
	sfx.play("night_siren", -2.5, 1.0)
	if not _capture_mode:
		sfx.set_bgm_mode("bgm_night", false)
	hud.show_toast("校门失守！守住基地 01:30", Color(1.0, 0.44, 0.38))


func _skip_day_to_night() -> void:
	if is_game_over or is_night:
		return
	_close_all_modals()
	_begin_nighttime()


func _on_dorm_sleep_requested() -> void:
	if is_game_over:
		return
	if is_night:
		hud.show_toast("夜晚尸潮正在进攻，无法在宿舍安睡！请先守到天亮", Color(1.0, 0.45, 0.36))
		return

	# Strictly follows agreed rule: Sleep restores full HP and directly consumes 2 minutes (120s)!
	player.hp = player.max_hp
	player.stats_changed.emit()
	sfx.play("sleep_chime", -2.0, 1.0)

	if phase_time_left > GameConfig.SLEEP_TIME_COST + 1.0:
		phase_time_left -= GameConfig.SLEEP_TIME_COST
		var rem_m := int(phase_time_left) / 60
		var rem_s := int(phase_time_left) % 60
		hud.show_toast("在学生宿舍睡了一觉：生命值已回满！(消耗 2 分钟，白天剩余 %02d:%02d)" % [rem_m, rem_s], Color(0.48, 0.96, 0.72))
	else:
		hud.show_toast("在学生宿舍睡醒回满生命，2 分钟过去天色已黑，尸潮即将来袭！", Color(1.0, 0.72, 0.36))
		_begin_nighttime()


func _open_dorm_pc() -> void:
	if is_game_over:
		return
	_web_pointer_armed = false
	facilities.close()
	hud.set_tab_open(false)
	hud.set_shop_open(false)
	player.ui_modal_open = true
	_sync_web_want_lock(false)
	if not _capture_mode:
		sfx.play("checkout_scan", -5.0, 1.32, 120)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _is_web and Engine.has_singleton("JavaScriptBridge"):
		_web_pc_open = true
		JavaScriptBridge.eval("if (window.__zjuOpenDormPc) window.__zjuOpenDormPc();", true)
	else:
		hud.set_pc_open(true)


func _open_market_shop() -> void:
	_web_pointer_armed = false
	_close_web_dorm_pc()
	hud.set_pc_open(false)
	player.ui_modal_open = true
	hud.set_shop_open(true)
	if not _capture_mode:
		sfx.play("npc_hello", -4.5, randf_range(0.97, 1.05), 350)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _set_tab_menu_open(open: bool) -> void:
	if open:
		_web_pointer_armed = false
		_close_web_dorm_pc()
		facilities.close()
		hud.set_shop_open(false)
		hud.set_pc_open(false)
		player.ui_modal_open = true
		hud.set_tab_open(true)
		if not _capture_mode:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		_close_all_modals()


func _close_all_modals() -> void:
	_web_pointer_armed = false
	_close_web_dorm_pc()
	facilities.close()
	player.ui_modal_open = false
	hud.set_tab_open(false)
	hud.set_shop_open(false)
	hud.set_pc_open(false)
	if not _capture_mode and not is_game_over:
		_sync_web_want_lock(true)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_shop_order_clicked(order_id: String) -> void:
	for item in GameConfig.MARKET_SHOP_ITEMS:
		if String(item["id"]) == order_id:
			var cost := int(item["cost"])
			var title := String(item["title"])
			if player.coins < cost:
				var err := "校园卡余额不足（需要 ¥%d，当前 ¥%d）！" % [cost, player.coins]
				hud.set_shop_open(true, err, Color(1.0, 0.46, 0.38))
				return

			var iid := String(item["item_id"])
			var amt := int(item["amount"])
			var ammo_add := int(item["ammo"])
			if iid != "" and amt > 0 and not player.give_item(iid, amt):
				hud.set_shop_open(true, "背包已满，未扣款", Color(1.0, 0.46, 0.38))
				return
			player.coins -= cost
			if ammo_add > 0:
				player.reserve_ammo += ammo_add
			player.stats_changed.emit()
			sfx.play("checkout_scan", -2.5, 1.15)
			hud.set_shop_open(true, "已购买【%s】(-¥%d)，已直接收入快捷栏/随身背包！" % [title, cost], Color(0.48, 1.0, 0.68))
			return


func _unhandled_input(event: InputEvent) -> void:
	if not _playing or _capture_mode or is_game_over:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).physical_keycode
		if kc == KEY_TAB or kc == KEY_B:
			_set_tab_menu_open(not hud.is_tab_open())
		elif kc == KEY_ESCAPE:
			if player.ui_modal_open:
				_close_all_modals()
			else:
				_show_home()
		elif kc == KEY_P and not player.ui_modal_open:
			_show_home()
		elif kc == KEY_E and (hud.is_shop_open() or hud.is_pc_open() or _web_pc_open or facilities.active >= 0):
			_close_all_modals()
		elif kc == KEY_T and not is_night:
			_skip_day_to_night()
		elif kc == KEY_H or kc == KEY_F1:
			hud.toggle_help_overlay()
		elif kc == KEY_M:
			var muted := sfx.toggle_bgm_mute()
			hud.show_toast("背景音乐：已静音 [M]" if muted else "背景音乐：已开启 [M]", Color(0.82, 0.92, 1.0))
		elif kc == KEY_F3:
			hud.toggle_f3_debug()


func _process(delta: float) -> void:
	if not _playing or _capture_mode or is_game_over:
		if _capture_mode:
			var dur := GameConfig.NIGHT_DURATION if is_night else GameConfig.DAY_DURATION
			hud.update_clock(current_day, is_night, phase_time_left, dur, monsters_root.get_child_count())
		return

	if _is_web:
		_sync_web_want_lock(not player.ui_modal_open and not is_game_over)
		if player.ui_modal_open:
			_web_pointer_armed = false
		elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_web_pointer_armed = true
		elif _web_pointer_armed:
			_web_pointer_armed = false
			# Check if a browser-level Right-Drag Mouse Gesture (e.g. Edge) stole Pointer Lock instead of Esc!
			var gesture_stole := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
			if not gesture_stole and OS.has_feature("web") and Engine.has_singleton("JavaScriptBridge"):
				gesture_stole = (JavaScriptBridge.eval("Boolean(window.__zjuLostLockDuringRmb || window.__zjuRmbDown)", true) == true)
				JavaScriptBridge.eval("window.__zjuLostLockDuringRmb = false;", true)
			if gesture_stole:
				if player._is_holding_gun():
					player._ads_toggled = not player._ads_toggled
					player._ads_rmb_down = false
				else:
					player._handle_secondary_action()
				hud.show_toast("检测到浏览器右键手势（如「前进」）：按【Q】或【鼠标中键】可无冲突开镜/拆块！点击画面恢复视角", Color(1.0, 0.86, 0.42))
			else:
				# Genuine Esc / tab-switch exit -> pause & save to Home seamlessly.
				_show_home()
				return

	_save_cd -= delta
	if _save_cd <= 0.0:
		_save_run()

	var total_dur := GameConfig.NIGHT_DURATION if is_night else GameConfig.DAY_DURATION
	phase_time_left = maxf(0.0, phase_time_left - delta)
	var elapsed_ratio := clampf(1.0 - phase_time_left / total_dur, 0.0, 1.0)
	world.update_day_night_lighting(is_night, elapsed_ratio)

	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo_count = 0

	if is_night:
		if not _capture_mode and phase_time_left < 22.0:
			sfx.set_bgm_mode("bgm_night", true)
		_tick_night_spawner(delta)
		if phase_time_left <= 0.0:
			# Survived the 1.5-minute night!
			var bonus := 50 + current_day * 15
			player.coins += bonus
			player.stats_changed.emit()
			sfx.play("dawn_bell", -2.0, 1.0)
			_begin_daytime(current_day + 1)
			_save_run()
			hud.show_toast("守夜奖励 +¥%d  %s" % [bonus,facilities.notice()], Color(0.45, 1.0, 0.65))
	else:
		if phase_time_left <= 0.0:
			_begin_nighttime()

	hud.update_clock(current_day, is_night, phase_time_left, total_dur, monsters_root.get_child_count())


func _tick_night_spawner(delta: float) -> void:
	_spawn_cd -= delta
	if _spawn_cd > 0.0:
		return

	# Gentle, progressive active cap (Night 1 max 5 on screen, scaling smoothly)
	var max_active := clampi(5 + (current_day - 1) * 2, 5, 16)
	if monsters_root.get_child_count() >= max_active:
		_spawn_cd = 0.8
		return

	_night_spawned_count += 1
	var base_interval := clampf(3.8 - float(current_day - 1) * 0.35, 1.5, 3.8)
	# Every 5 monsters, insert a relaxing 4.5s wave breathing window!
	if _night_spawned_count % 5 == 0:
		_spawn_cd = base_interval + 4.5
	else:
		_spawn_cd = base_interval

	# Progressive Monster Roster Unlock by Night!
	var pool: Array[String] = ["ddl_warrior", "ddl_warrior", "ddl_warrior", "qizhen_goose"]
	if current_day >= 2:
		pool.append("ebike_rider")
		pool.append("502")
	if current_day >= 3:
		pool.append("cc98")
		pool.append("twelve_run")
	if current_day >= 4:
		pool.append("laohe_boar")
		pool.append("course")

	# First night teaches the central approach before the flanks open.
	var flank := 1 if current_day == 1 else 2
	var sx := randi_range(-flank,flank) * GameConfig.GATE_PITCH + randf_range(-1.25,1.25)
	var mtype := pool[randi() % pool.size()]
	_spawn_monster(mtype, Vector3(sx, 0.05, GameConfig.GATE_SPAWN_Z))


func _spawn_monster(mtype: String, pos: Vector3) -> ModernMonster:
	var m := ModernMonster.new()
	monsters_root.add_child(m)
	m.setup(mtype, current_day, pos, player, world, sfx)
	m.died.connect(_on_monster_died)
	return m


func _on_monster_died(_m: ModernMonster, reward: int, _pos: Vector3) -> void:
	player.coins += reward
	player.kills += 1
	var step_idx := mini(COMBO_PITCHES.size() - 1, _combo_count)
	var c_pitch: float = float(COMBO_PITCHES[step_idx])
	_combo_count += 1
	_combo_timer = 3.8
	sfx.play("coin", -5.5, c_pitch)
	player.stats_changed.emit()


func _clear_monsters() -> void:
	for c in monsters_root.get_children():
		c.queue_free()


func _finish_run(reason: String) -> void:
	if is_game_over:
		return
	_close_web_dorm_pc()
	facilities.close()
	is_game_over = true
	_sync_web_want_lock(false)
	sfx.set_bgm_mode("", false)
	_freeze(true)
	if not _capture_mode and FileAccess.file_exists(storage.path):
		if not storage.clear():
			push_warning("无法清除已结束的存档")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_end_screen(false, current_day, player.kills, reason)


func _on_player_died() -> void:
	_finish_run("学生在尸潮围攻中倒下")


func _on_dorm_destroyed() -> void:
	_finish_run("校园基地已失守")


# ---------------------------------------------------------------------------
# Automated 6-Scene 1080p Indoor & Outdoor Verification (--capture-views)
# ---------------------------------------------------------------------------
func _aim_player_for_shot(p_pos: Vector3, look_at_pt: Vector3, use_fp: bool = false) -> void:
	player.first_person_mode = use_fp
	player._apply_camera_mode_visibility()
	player.global_position = p_pos
	player.velocity = Vector3.ZERO
	var eye := p_pos + Vector3(0, 1.56, 0)
	var d := look_at_pt - eye
	var flat := Vector2(d.x, d.z).length()
	var yaw := atan2(-d.x, -d.z)
	var pitch := clampf(atan2(d.y, maxf(0.05, flat)), -1.1, 0.45)
	player.cam_yaw_node.global_position = eye
	player.cam_yaw_node.rotation.y = yaw
	player.cam_pitch_node.rotation.x = pitch
	player.body_root.rotation.y = yaw
	player._update_camera_and_limbs(0.05)
	player._update_hover_and_mc_wireframe()


func _run_capture_views_sequence() -> void:
	var out_dir := ProjectSettings.globalize_path("res://../screenshots")
	DirAccess.make_dir_recursive_absolute(out_dir)

	player.set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().process_frame

	# 1. Exterior Panorama from the Open Wall-Free North Flat Field (Pure L1 Minimalist MC HUD — All 4 Corners Clean!)
	is_night = false
	phase_time_left = 292.0
	world.update_day_night_lighting(false, 0.05)
	hud.hide_transient_banners()
	player.select_hotbar_slot(2) # Holding Red Brick 3D block
	_aim_player_for_shot(Vector3(0.0, 0.05, -24.0), Vector3(0.0, 2.5, 5.0), true)
	await _wait_and_save(out_dir + "/01b_wide_courtyard_borders.png", 6)

	_aim_player_for_shot(Vector3(-1.5, 0.05, -8.5), Vector3(0.5, 2.2, 6.0), false)
	await _wait_and_save(out_dir + "/01_campus_street_and_open_field.png", 8)

	# 2. Walkable Interior #1: 【大食堂】 Full Hall Panorama + Close-Up Stall Dish Prompt!
	player.select_hotbar_slot(5) # Holding 3D Roasted Drumstick Tray
	_aim_player_for_shot(Vector3(-12.5, 0.05, 6.45), Vector3(-12.5, 1.55, 14.0), true)
	await _wait_and_save(out_dir + "/02_canteen_interior_stalls.png", 8)

	_aim_player_for_shot(Vector3(-15.3, 0.05, 12.35), Vector3(-15.7, 1.12, 13.86), true)
	await _wait_and_save(out_dir + "/02b_canteen_window_closeup.png", 6)

	# 3. Walkable Interior #2: 【启真超市】 Shopkeeper NPC at Counter + Grocery Aisles + Shop Modal!
	player.select_hotbar_slot(1)
	_aim_player_for_shot(Vector3(12.5, 0.05, 6.2), Vector3(12.5, 1.48, 8.88), true)
	await _wait_and_save(out_dir + "/03_market_checkout.png", 8)

	_open_market_shop()
	await _wait_and_save(out_dir + "/08_market_shop_ui.png", 6)
	_close_all_modals()

	_aim_player_for_shot(Vector3(12.5, 0.05, 10.2), Vector3(12.5, 1.52, 15.2), true)
	await _wait_and_save(out_dir + "/09_market_aisles.png", 8)

	_aim_player_for_shot(Vector3(11.4, 0.05, 6.4), Vector3(8.2, 1.05, 7.5), true)
	await _wait_and_save(out_dir + "/03b_market_foyer_hotfood.png", 6)

	# 4. Walkable Interior #3: 【学生宿舍】 Panorama + Third-Person Anti-Clip Indoor Verification!
	_aim_player_for_shot(Vector3(0.0, 0.05, 6.4), Vector3(-0.35, 1.35, 13.5), true)
	await _wait_and_save(out_dir + "/04_single_dorm_bed_interior.png", 8)

	_aim_player_for_shot(Vector3(-1.3, 0.05, 9.2), Vector3(2.8, 1.25, 10.8), false)
	await _wait_and_save(out_dir + "/04b_dorm_third_person_desk_wardrobe.png", 6)

	# 5. Daytime 1x1x1 Free Block Fortification on the North Open Flat Field + L2 [Tab] Backpack & Campus Phone Modal!
	player.give_item("concrete", 32)
	player.give_item("wire_trap", 6)
	player.give_item("c4_bomb", 3)
	player.give_item("rifle", 1)
	player.give_item("steel_block", 12)
	player.give_item("meal_noodles", 2)
	player.give_item("drink_americano", 1)
	# Swap rifle from Backpack[0] into Hotbar[8] so both Hotbar and Backpack showcase items!
	player.swap_slots(true, 0, false, 8)

	# Build a multi-block 1x1x1 bunker & 2-block-high shooting platform on the open lawn (Z = -10 .. -7)!
	for bx in range(-4, 5):
		if bx != 0:
			world.place_player_block(Vector3i(bx, 0, -10), "concrete")
			if absi(bx) % 2 == 0:
				world.place_player_block(Vector3i(bx, 1, -10), "red_brick")
		world.place_player_block(Vector3i(bx, 0, -11), "wire_trap")
	world.place_player_block(Vector3i(-3, 1, -9), "concrete")
	world.place_player_block(Vector3i(3, 1, -9), "concrete")
	# Wooden crate stair steps behind wall so player can climb onto bunker!
	world.place_player_block(Vector3i(-1, 0, -8), "wood_crate")
	world.place_player_block(Vector3i(-2, 0, -8), "wood_crate")
	world.place_player_block(Vector3i(-2, 1, -8), "wood_crate")
	world.place_player_block(Vector3i(-5, 0, -11), "c4_bomb")

	await get_tree().physics_frame
	player.select_hotbar_slot(2) # Holding Red Brick block showing crisp 1x1x1 MC Wireframe!
	_aim_player_for_shot(Vector3(1.5, 0.05, -5.2), Vector3(0.0, 0.6, -10.0), false)
	await _wait_and_save(out_dir + "/05_daytime_1x1_fortress_building.png", 8)

	# Capture L2 [Tab] Unified "18-Slot Backpack + ZJU Campus Phone" Modal!
	player.select_hotbar_slot(8) # Highlight Assault Rifle in violet MC Tooltip!
	_set_tab_menu_open(true)
	await _wait_and_save(out_dir + "/07_tab_backpack_and_phone_ui.png", 6)
	_close_all_modals()

	# 6. 1.5-Minute Night Horde Defense: ZJU Iconic Monsters Smashing 1x1x1 Blocks (Raid Bar + MC Cracks!)
	is_night = true
	phase_time_left = 68.0
	player.hp = 96.0 # Show 8/10 pixel hearts during active night combat!
	player.buff_speed_timer = 45.0 # Show active meal buff micro-icon above hotbar!
	player.stats_changed.emit()
	world.update_day_night_lighting(true, 1.0)
	for si in range(9):
		if String(player.hotbar[si]["id"]) == "rifle":
			player.select_hotbar_slot(si)
			break

	# Damage front concrete/brick blocks to showcase authentic MC crack_2 & crack_3 overlays!
	world.damage_player_block(Vector3i(-1, 0, -10), 340.0)
	world.damage_player_block(Vector3i(1, 0, -10), 480.0)
	world.damage_player_block(Vector3i(-2, 1, -10), 160.0)

	var m_list: Array[ModernMonster] = [
		_spawn_monster("qizhen_goose", Vector3(-1.8, 0.05, -12.0)),
		_spawn_monster("ebike_rider", Vector3(0.0, 0.05, -12.6)),
		_spawn_monster("cc98", Vector3(1.6, 0.05, -11.8)),
		_spawn_monster("laohe_boar", Vector3(-0.3, 0.05, -14.2)),
		_spawn_monster("ddl_warrior", Vector3(2.8, 0.05, -13.2))
	]
	for zm in m_list:
		zm.model_root.rotation.y = PI # Face South (+Z) toward the defense wall & camera!

	# Stand on our 2-block-high wooden crate bunker platform overlooking the wall & ZJU monster horde!
	_aim_player_for_shot(Vector3(-2.0, 2.05, -8.2), Vector3(0.2, 0.85, -12.6), false)
	await _wait_and_save(out_dir + "/06_night_horde_block_cracks.png", 6)

	print("CAMPUS_DEFENSE_CAPTURE_OK")
	get_tree().quit(0)


func _wait_and_save(file_path: String, frames: int) -> void:
	for _i in range(frames):
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(file_path)
	print("Saved screenshot: ", file_path)
