extends RefCounted

const PLAYER_FIELDS := ["hp", "coins", "kills", "hotbar", "backpack", "active_slot", "reserve_ammo", "gun_clips", "buff_speed_timer", "buff_tough_timer", "buff_haste_timer", "first_person_mode", "position", "velocity", "_fire_cd", "_reload_timer"]
var path := "user://campus_run_v1.save"


func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return {}
	var data = file.get_var(false)
	if not data is Dictionary or data.get("version") != 1:
		return {}
	if not data.has_all(["day", "night", "time", "spawn_cd", "spawned", "dorm", "player", "blocks", "monsters", "yaw", "pitch"]):
		return {}
	if not data.player is Dictionary or not data.player.has_all(PLAYER_FIELDS):
		return {}
	if data.player.hotbar.size() != 9 or data.player.backpack.size() != StudentPlayer.BACKPACK_SIZE:
		return {}
	# Retired sentries refund their original shop price exactly once.
	for b in data.blocks.duplicate():
		if b.id == "sentry_turret":
			data.player.coins += 40
			data.blocks.erase(b)
	for item in data.player.hotbar + data.player.backpack:
		if item.id == "sentry_turret":
			data.player.coins += 40 * item.count
			item.id = ""
			item.count = 0
		if item.id != "" and not GameConfig.ITEMS.has(item.id):
			return {}
	for block in data.blocks:
		if not GameConfig.ITEMS.has(block.id):
			return {}
	for monster in data.monsters:
		if monster.kind == "civil_breacher":
			monster.kind = "cc98"
		elif monster.kind == "cc98_senior":
			monster.kind = "ddl_warrior"
		if not GameConfig.MONSTERS.has(monster.kind):
			return {}
	return data


func write(data: Dictionary) -> bool:
	if OS.has_feature("web"):
		# On Web (Emscripten IDBFS), Godot syncs user:// to IndexedDB on FileAccess.close().
		# Writing directly to path ensures the closed file handle triggers persistent IndexedDB flush.
		var web_file := FileAccess.open(path, FileAccess.WRITE)
		if not web_file:
			return false
		web_file.store_var(data, false)
		web_file.flush()
		var web_ok := web_file.get_error() == OK
		web_file.close()
		return web_ok
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if not file:
		return false
	file.store_var(data, false)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(tmp, path) == OK


func clear() -> bool:
	if OS.has_feature("web") and FileAccess.file_exists(path):
		var web_file := FileAccess.open(path, FileAccess.WRITE)
		if web_file:
			web_file.store_var({}, false)
			web_file.flush()
			web_file.close()
	if FileAccess.file_exists(path):
		return DirAccess.remove_absolute(path) == OK
	return true


func snapshot(game) -> Dictionary:
	var p: StudentPlayer = game.player
	var data := {
		"version": 1, "day": game.current_day, "night": game.is_night,
		"time": game.phase_time_left, "spawn_cd": game._spawn_cd,
		"spawned": game._night_spawned_count, "dorm": game.world.dorm_hp,
		"yaw": p.cam_yaw_node.rotation.y, "pitch": p.cam_pitch_node.rotation.x,
		"player": {}, "blocks": [], "monsters": []
	}
	for key in PLAYER_FIELDS:
		data.player[key] = p.get(key)
	for b in game.world.player_blocks.values():
		data.blocks.append({"cell": b.cell, "id": b.id, "hp": b.hp, "cd": b.cd})
	for m in game.monsters_root.get_children():
		if not m.is_dead and not m.is_queued_for_deletion():
			data.monsters.append({"kind": m.mtype, "pos": m.position, "hp": m.hp, "cd": m._atk_cd,
				"yaw": m.model_root.rotation.y, "velocity": m.velocity, "kb": m._kb_vel})
	data.facilities = game.facilities.snapshot()
	return data


func restore(game, data: Dictionary) -> void:
	game.current_day = data.day
	game.is_night = data.night
	game.phase_time_left = data.time
	game._spawn_cd = data.spawn_cd
	game._night_spawned_count = data.spawned
	var w: CampusVoxelWorld = game.world
	game.facilities.restore(data.get("facilities",{}))
	w.dorm_hp = minf(w.dorm_max_hp,data.dorm + (0 if data.has("facilities") else w.dorm_max_hp-1000))
	w.dorm_damaged.emit(w.dorm_hp, w.dorm_max_hp)
	for b in data.blocks:
		if w.place_player_block(b.cell, b.id):
			w.set_block_health(b.cell, b.hp)
			w.player_blocks[b.cell].cd = b.cd
	var p: StudentPlayer = game.player
	for key in PLAYER_FIELDS:
		if key in ["hotbar", "backpack"]:
			p.get(key).assign(data.player[key])
		else:
			p.set(key, data.player[key])
	p.select_hotbar_slot(p.active_slot)
	p._reload_timer = data.player._reload_timer
	p.cam_yaw_node.rotation.y = data.yaw
	p.body_root.rotation.y = data.yaw
	p.cam_pitch_node.rotation.x = data.pitch
	p._apply_camera_mode_visibility()
	p.stats_changed.emit()
	for enemy in data.monsters:
		var m: ModernMonster = game._spawn_monster(enemy.kind, enemy.pos)
		m.set_health(enemy.hp)
		m._atk_cd = enemy.cd
		m.model_root.rotation.y = enemy.yaw
		m.velocity = enemy.velocity
		m._kb_vel = enemy.kb
	var duration := GameConfig.NIGHT_DURATION if data.night else GameConfig.DAY_DURATION
	w.update_day_night_lighting(data.night, 1.0 - data.time / duration)
	game.hud.update_clock(data.day, data.night, data.time, duration, data.monsters.size())
	game.hud.show_toast("已继续第 %d 天的守夜进度" % data.day)

