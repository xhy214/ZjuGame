extends CharacterBody3D
class_name StudentPlayer

signal inventory_changed()
signal active_slot_switched(item_name: String)
signal stats_changed()
signal facility_requested(index: int)
var upgrades := {}

signal hover_prompt_changed(prompt_text: String)
signal sleep_requested()
signal pc_requested()
signal market_requested()
signal toast_requested(msg: String, col: Color)
signal hit_confirmed(world_pos: Vector3, dmg: float, is_headshot: bool)
signal player_died()

const MOUSE_SENS: float = 0.0024
const WALK_SPEED: float = 6.2
const SPRINT_SPEED: float = 9.4
const JUMP_VEL := 10.2
const RISE_GRAVITY := 39.0
const FALL_GRAVITY := 51.0
var _snap_shoulder := true


var sfx: SfxManager = null
var world: CampusVoxelWorld = null

# Dual Camera Rig: Third-Person Over-the-Shoulder (Default) <-> First-Person MC View [V]
var first_person_mode: bool = false
var cam_yaw_node: Node3D = null
var cam_pitch_node: Node3D = null
var camera: Camera3D = null
var fp_hand_anchor: Node3D = null
const INTERIOR_CAMERA_LAYER := preload("res://scripts/interior_fixture.gd").CAMERA_LAYER
var _previous_eye := Vector3.ZERO
var _cam_sphere: SphereShape3D = null
var _fp_wall_pull: float = 0.0

# Articulated MC Student Body (Third-Person)
var body_root: Node3D = null
var head_pivot: Node3D = null
var torso_mi: MeshInstance3D = null
var backpack_mi: MeshInstance3D = null
var arm_l: Node3D = null
var arm_r: Node3D = null
var leg_l: Node3D = null
var leg_r: Node3D = null
var tp_hand_anchor: Node3D = null

var _tp_held_visual: Node3D = null
var _fp_held_visual: Node3D = null

# Crisp 12-Edge MC Block Wireframe Cursor
var _wireframe_box: Node3D = null
var _wireframe_edges: Array[MeshInstance3D] = []
var _mat_wire_ok: StandardMaterial3D = null
var _mat_wire_bad: StandardMaterial3D = null

# Player Survival Stats & Buffs
var max_hp: float = 120.0
var hp: float = 120.0
var coins: int = 55
var reserve_ammo: int = 45
var kills: int = 0

var buff_speed_timer: float = 0.0
var buff_tough_timer: float = 0.0
var buff_haste_timer: float = 0.0

# 9-Slot Minecraft Hotbar + 18-Slot Backpack (3x6): each entry is { "id": String, "count": int }
const BACKPACK_SIZE: int = 18
var hotbar: Array[Dictionary] = []
var backpack: Array[Dictionary] = []
var active_slot: int = 0
var gun_clips: Dictionary = {
	"pistol": 15,
	"shotgun": 8,
	"rifle": 30
}

var ui_modal_open: bool = false
var is_dead: bool = false

var _fire_cd: float = 0.0
var _reload_timer: float = 0.0
var _swing_t: float = 0.0
var _recoil_t: float = 0.0
var _walk_t: float = 0.0
var _hovered_interactable: Node = null
var _last_prompt: String = ""


func setup(p_sfx: SfxManager, p_world: CampusVoxelWorld) -> void:
	sfx = p_sfx
	world = p_world
	add_to_group("player")

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.74
	cs.shape = cap
	cs.position = Vector3(0, 0.87, 0)
	add_child(cs)

	_build_mc_student_character()
	_build_dual_camera_rig()
	_build_mc_wireframe_cursor()
	reset_for_new_game()


func reset_for_new_game() -> void:
	is_dead = false
	ui_modal_open = false
	global_position = Vector3(-0.5, 0.05, 2.2)
	velocity = Vector3.ZERO
	cam_yaw_node.rotation.y = 0.0
	cam_pitch_node.rotation.x = -0.18
	body_root.rotation.y = 0.0

	max_hp = 120.0
	hp = 120.0
	coins = 120
	reserve_ammo = 60
	kills = 0
	buff_speed_timer = 0.0
	buff_tough_timer = 0.0
	buff_haste_timer = 0.0
	_reload_timer = 0.0
	_fire_cd = 0.0
	_ads_toggled = false
	_ads_rmb_down = false

	gun_clips = {"pistol": 18, "shotgun": 8, "rifle": 36}

	hotbar.clear()
	for _i in range(9):
		hotbar.append({"id": "", "count": 0})

	backpack.clear()
	for _j in range(BACKPACK_SIZE):
		backpack.append({"id": "", "count": 0})

	hotbar[0] = {"id": "bat", "count": -1}
	hotbar[1] = {"id": "pistol", "count": -1}
	hotbar[2] = {"id": "red_brick", "count": 32}
	hotbar[3] = {"id": "wood_crate", "count": 16}
	hotbar[5] = {"id": "meal_drumstick", "count": 1}

	select_hotbar_slot(1)
	_apply_camera_mode_visibility()
	stats_changed.emit()
	inventory_changed.emit()


func _build_mc_student_character() -> void:
	body_root = Node3D.new()
	add_child(body_root)

	var leg_mesh := McTextures.make_unit_block_mesh("student_jeans", "student_jeans", "student_jeans", Vector3(0.23, 0.72, 0.23))
	leg_l = Node3D.new()
	leg_l.position = Vector3(-0.12, 0.72, 0)
	body_root.add_child(leg_l)
	var ll := MeshInstance3D.new()
	ll.mesh = leg_mesh
	ll.position = Vector3(0, -0.36, 0)
	leg_l.add_child(ll)

	leg_r = Node3D.new()
	leg_r.position = Vector3(0.12, 0.72, 0)
	body_root.add_child(leg_r)
	var lr := MeshInstance3D.new()
	lr.mesh = leg_mesh
	lr.position = Vector3(0, -0.36, 0)
	leg_r.add_child(lr)

	torso_mi = MeshInstance3D.new()
	torso_mi.mesh = McTextures.make_unit_block_mesh("student_hoodie", "student_hoodie", "student_hoodie", Vector3(0.50, 0.74, 0.27))
	torso_mi.position = Vector3(0, 1.09, 0)
	body_root.add_child(torso_mi)

	# Modern Campus Backpack on Student's Back (+Z)
	backpack_mi = VoxelProps.add_part(body_root, Vector3(0, 1.10, 0.21), Vector3(0.38, 0.50, 0.16), Color(0.18, 0.20, 0.24))

	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0, 1.46, 0)
	body_root.add_child(head_pivot)
	var h_mi := MeshInstance3D.new()
	h_mi.mesh = McTextures.make_head_mesh(Vector3(0.48, 0.48, 0.48), "student_face", Color(0.14, 0.13, 0.16))
	h_mi.position = Vector3(0, 0.24, 0)
	head_pivot.add_child(h_mi)

	var arm_mesh := McTextures.make_unit_block_mesh("student_hoodie", "student_hoodie", "student_hoodie", Vector3(0.21, 0.68, 0.21))
	arm_l = Node3D.new()
	arm_l.position = Vector3(-0.36, 1.38, 0)
	body_root.add_child(arm_l)
	var al := MeshInstance3D.new()
	al.mesh = arm_mesh
	al.position = Vector3(0, -0.30, 0)
	arm_l.add_child(al)

	arm_r = Node3D.new()
	arm_r.position = Vector3(0.36, 1.38, 0)
	body_root.add_child(arm_r)
	var ar := MeshInstance3D.new()
	ar.mesh = arm_mesh
	ar.position = Vector3(0, -0.30, 0)
	arm_r.add_child(ar)

	tp_hand_anchor = Node3D.new()
	tp_hand_anchor.position = Vector3(0, -0.56, -0.10)
	arm_r.add_child(tp_hand_anchor)


func _build_dual_camera_rig() -> void:
	cam_yaw_node = Node3D.new()
	cam_yaw_node.top_level = true
	add_child(cam_yaw_node)

	cam_pitch_node = Node3D.new()
	cam_yaw_node.add_child(cam_pitch_node)

	camera = Camera3D.new()
	camera.fov = 70.0
	camera.near = 0.08
	camera.far = 250.0
	camera.current = true
	cam_pitch_node.add_child(camera)

	fp_hand_anchor = Node3D.new()
	fp_hand_anchor.position = Vector3(0.34, -0.30, -0.52)
	camera.add_child(fp_hand_anchor)

	_cam_sphere = SphereShape3D.new()
	_cam_sphere.radius = 0.22


func _build_mc_wireframe_cursor() -> void:
	_mat_wire_ok = McTextures.get_flat_mat(Color(0.10, 0.12, 0.14), 0.0)
	_mat_wire_bad = McTextures.get_flat_mat(Color(0.95, 0.20, 0.20), 1.8)

	_wireframe_box = Node3D.new()
	_wireframe_box.top_level = true
	_wireframe_box.visible = false
	add_child(_wireframe_box)

	# 12 crisp edges of a 1.016 x 1.016 x 1.016 MC block selection wireframe!
	var s := 1.016
	var hs := s * 0.5
	var t := 0.022
	var edge_specs: Array = [
		# 4 X-edges
		[Vector3(0, -hs, -hs), Vector3(s, t, t)],
		[Vector3(0, hs, -hs), Vector3(s, t, t)],
		[Vector3(0, -hs, hs), Vector3(s, t, t)],
		[Vector3(0, hs, hs), Vector3(s, t, t)],
		# 4 Y-edges
		[Vector3(-hs, 0, -hs), Vector3(t, s, t)],
		[Vector3(hs, 0, -hs), Vector3(t, s, t)],
		[Vector3(-hs, 0, hs), Vector3(t, s, t)],
		[Vector3(hs, 0, hs), Vector3(t, s, t)],
		# 4 Z-edges
		[Vector3(-hs, -hs, 0), Vector3(t, t, s)],
		[Vector3(hs, -hs, 0), Vector3(t, t, s)],
		[Vector3(-hs, hs, 0), Vector3(t, t, s)],
		[Vector3(hs, hs, 0), Vector3(t, t, s)]
	]
	for es in edge_specs:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = es[1]
		mi.mesh = bm
		mi.position = Vector3(0.5, 0.5, 0.5) + (es[0] as Vector3)
		mi.material_override = _mat_wire_ok
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_wireframe_box.add_child(mi)
		_wireframe_edges.append(mi)
	_wireframe_mat_cur = _mat_wire_ok


func toggle_perspective_mode() -> void:
	first_person_mode = not first_person_mode
	_apply_camera_mode_visibility()
	toast_requested.emit("视角切换：" + ("第一人称视角 (精细拿取/搭方块)" if first_person_mode else "第三人称越肩视角"), Color(0.65, 0.92, 1.0))


func _apply_camera_mode_visibility() -> void:
	_snap_shoulder = not first_person_mode
	body_root.visible = not first_person_mode
	fp_hand_anchor.visible = first_person_mode


# ---------------------------------------------------------------------------
# 9-Slot MC Hotbar & 3D Handheld Item Management
# ---------------------------------------------------------------------------
func get_active_item_id() -> String:
	if active_slot >= 0 and active_slot < hotbar.size():
		return String(hotbar[active_slot]["id"])
	return ""


func select_hotbar_slot(idx: int) -> void:
	var prev := active_slot
	active_slot = clampi(idx, 0, 8)
	_ads_toggled = false
	_ads_rmb_down = false
	if active_slot != prev and sfx != null and is_inside_tree() and visible:
		sfx.play("slot_tick", -11.5, 0.94 + float(active_slot) * 0.022, 25)
	_reload_timer = 0.0
	_rebuild_held_3d_item()
	inventory_changed.emit()
	var iid := get_active_item_id()
	var iname := String(GameConfig.ITEMS[iid]["name"]) if (iid != "" and GameConfig.ITEMS.has(iid)) else ""
	active_slot_switched.emit(iname)


var _tp_held_cache: Dictionary = {}
var _fp_held_cache: Dictionary = {}
var _wireframe_mat_cur: Material = null
var _step_cd: float = 0.0
var _fall_speed_cached: float = 0.0
var _ads_toggled: bool = false
var _ads_rmb_down: bool = false
var _ads_press_ms: int = 0


func _rebuild_held_3d_item() -> void:
	if _tp_held_visual != null and is_instance_valid(_tp_held_visual):
		_tp_held_visual.visible = false
		_tp_held_visual = null
	if _fp_held_visual != null and is_instance_valid(_fp_held_visual):
		_fp_held_visual.visible = false
		_fp_held_visual = null

	var iid := get_active_item_id()
	if iid == "":
		return

	if not _tp_held_cache.has(iid) or not is_instance_valid(_tp_held_cache[iid]):
		var tp_node := VoxelProps.build_handheld_model(iid)
		tp_hand_anchor.add_child(tp_node)
		_tp_held_cache[iid] = tp_node
	_tp_held_visual = _tp_held_cache[iid]
	_tp_held_visual.visible = true

	if not _fp_held_cache.has(iid) or not is_instance_valid(_fp_held_cache[iid]):
		var fp_node := VoxelProps.build_handheld_model(iid)
		fp_node.scale = Vector3.ONE * 1.15
		_disable_shadows_rec(fp_node)
		fp_hand_anchor.add_child(fp_node)
		_fp_held_cache[iid] = fp_node
	_fp_held_visual = _fp_held_cache[iid]
	_fp_held_visual.visible = true


func _disable_shadows_rec(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_disable_shadows_rec(c)


func give_item(item_id: String, amount: int = 1) -> bool:
	if not GameConfig.ITEMS.has(item_id):
		return false
	var is_perm_weapon := (String(GameConfig.ITEMS[item_id]["kind"]) == "weapon")

	# 1. Check existing stack / weapon in Hotbar first, then Backpack
	for i in range(9):
		if String(hotbar[i]["id"]) == item_id:
			if is_perm_weapon:
				reserve_ammo += 30
				stats_changed.emit()
				return true
			else:
				hotbar[i]["count"] = int(hotbar[i]["count"]) + amount
				inventory_changed.emit()
				return true

	for j in range(BACKPACK_SIZE):
		if String(backpack[j]["id"]) == item_id:
			if is_perm_weapon:
				reserve_ammo += 30
				stats_changed.emit()
				return true
			else:
				backpack[j]["count"] = int(backpack[j]["count"]) + amount
				inventory_changed.emit()
				return true

	# 2. Place into first empty Hotbar slot
	for i in range(9):
		if String(hotbar[i]["id"]) == "":
			hotbar[i] = {"id": item_id, "count": -1 if is_perm_weapon else amount}
			if i == active_slot:
				_rebuild_held_3d_item()
				active_slot_switched.emit(String(GameConfig.ITEMS[item_id]["name"]))
			inventory_changed.emit()
			return true

	# 3. Hotbar full -> overflow into 18-slot Backpack
	for j in range(BACKPACK_SIZE):
		if String(backpack[j]["id"]) == "":
			backpack[j] = {"id": item_id, "count": -1 if is_perm_weapon else amount}
			inventory_changed.emit()
			return true

	return false


func get_slot_entry(is_backpack: bool, idx: int) -> Dictionary:
	if is_backpack:
		if idx >= 0 and idx < backpack.size():
			return backpack[idx]
	else:
		if idx >= 0 and idx < hotbar.size():
			return hotbar[idx]
	return {"id": "", "count": 0}


func set_slot_entry(is_backpack: bool, idx: int, val: Dictionary) -> void:
	if is_backpack:
		if idx >= 0 and idx < backpack.size():
			backpack[idx] = val
	else:
		if idx >= 0 and idx < hotbar.size():
			hotbar[idx] = val


func swap_slots(bp_a: bool, idx_a: int, bp_b: bool, idx_b: int) -> void:
	if bp_a == bp_b and idx_a == idx_b:
		return
	var a := get_slot_entry(bp_a, idx_a).duplicate()
	var b := get_slot_entry(bp_b, idx_b).duplicate()
	var aid := String(a.get("id", ""))
	var bid := String(b.get("id", ""))
	if aid != "" and aid == bid and int(a.get("count", 0)) > 0 and int(b.get("count", 0)) > 0:
		b["count"] = int(b["count"]) + int(a["count"])
		set_slot_entry(bp_b, idx_b, b)
		set_slot_entry(bp_a, idx_a, {"id": "", "count": 0})
	else:
		set_slot_entry(bp_a, idx_a, b)
		set_slot_entry(bp_b, idx_b, a)

	if (not bp_a and idx_a == active_slot) or (not bp_b and idx_b == active_slot):
		_reload_timer = 0.0
		_rebuild_held_3d_item()
	inventory_changed.emit()


func quick_transfer_slot(from_backpack: bool, idx: int) -> void:
	var src := get_slot_entry(from_backpack, idx).duplicate()
	var sid := String(src.get("id", ""))
	if sid == "":
		return
	var scnt := int(src.get("count", 0))
	var dst_size := 9 if from_backpack else BACKPACK_SIZE

	if scnt > 0:
		for i in range(dst_size):
			var d := get_slot_entry(not from_backpack, i)
			if String(d.get("id", "")) == sid and int(d.get("count", 0)) > 0:
				d["count"] = int(d["count"]) + scnt
				set_slot_entry(from_backpack, idx, {"id": "", "count": 0})
				if (not from_backpack and idx == active_slot) or (from_backpack and i == active_slot):
					_reload_timer = 0.0
					_rebuild_held_3d_item()
				inventory_changed.emit()
				return

	for i in range(dst_size):
		var d := get_slot_entry(not from_backpack, i)
		if String(d.get("id", "")) == "":
			set_slot_entry(not from_backpack, i, src)
			set_slot_entry(from_backpack, idx, {"id": "", "count": 0})
			if (not from_backpack and idx == active_slot) or (from_backpack and i == active_slot):
				_reload_timer = 0.0
				_rebuild_held_3d_item()
			inventory_changed.emit()
			return


func consume_active_item(amount: int = 1) -> void:
	var cnt := int(hotbar[active_slot]["count"])
	if cnt < 0:
		return
	cnt -= amount
	if cnt <= 0:
		hotbar[active_slot] = {"id": "", "count": 0}
		_rebuild_held_3d_item()
	else:
		hotbar[active_slot]["count"] = cnt
	inventory_changed.emit()


# ---------------------------------------------------------------------------
# Input & Physics Loop
# ---------------------------------------------------------------------------
func _unhandled_input(event: InputEvent) -> void:
	if is_dead or ui_modal_open:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		cam_yaw_node.rotate_y(-mm.relative.x * MOUSE_SENS)
		var min_p := -1.35 if first_person_mode else -1.15
		var max_p := 1.25 if first_person_mode else 0.45
		cam_pitch_node.rotation.x = clampf(cam_pitch_node.rotation.x - mm.relative.y * MOUSE_SENS, min_p, max_p)

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and mb.pressed:
			if mb.button_index == MOUSE_BUTTON_LEFT:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				return
			elif OS.has_feature("web") and (mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE):
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				if _is_holding_gun():
					_ads_toggled = not _ads_toggled
					_ads_rmb_down = false
				else:
					_handle_secondary_action()
				return
		if mb.button_index == MOUSE_BUTTON_MIDDLE and mb.pressed:
			_trigger_conflict_free_secondary()
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT and _is_holding_gun():
			if mb.pressed:
				if _ads_toggled:
					_ads_toggled = false
					_ads_rmb_down = false
				else:
					_ads_rmb_down = true
					_ads_press_ms = Time.get_ticks_msec()
				if sfx != null:
					sfx.play("slot_tick", -10.5, 1.18 if (_ads_toggled or _ads_rmb_down) else 0.86, 30)
			else:
				if _ads_rmb_down:
					_ads_rmb_down = false
					# Quick right-click (<260ms) latches ADS toggle on so players don't have to hold-drag RMB in browsers!
					if Time.get_ticks_msec() - _ads_press_ms < 260:
						_ads_toggled = true
			return
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_handle_primary_action()
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				_handle_secondary_action()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				select_hotbar_slot((active_slot + 8) % 9)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				select_hotbar_slot((active_slot + 1) % 9)

	elif event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).physical_keycode
		if kc >= KEY_1 and kc <= KEY_9:
			select_hotbar_slot(kc - KEY_1)
			return
		match kc:
			KEY_E:
				# Don't let the same press reach the scene's close-shop handler.
				get_viewport().set_input_as_handled()
				_try_interact_hovered()
			KEY_Q:
				_trigger_conflict_free_secondary()
			KEY_R:
				start_gun_reload()
			KEY_V:
				toggle_perspective_mode()


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if _fire_cd > 0.0:
		_fire_cd -= delta
	if buff_speed_timer > 0.0:
		buff_speed_timer = maxf(0.0, buff_speed_timer - delta)
	if buff_tough_timer > 0.0:
		buff_tough_timer = maxf(0.0, buff_tough_timer - delta)
	if buff_haste_timer > 0.0:
		buff_haste_timer = maxf(0.0, buff_haste_timer - delta)
	if _reload_timer > 0.0:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_finish_gun_reload()

	var was_on_floor := is_on_floor()
	if not was_on_floor:
		_fall_speed_cached = velocity.y
		velocity.y -= (RISE_GRAVITY if velocity.y > 0 else FALL_GRAVITY) * delta

	if not ui_modal_open:
		if Input.is_physical_key_pressed(KEY_SPACE) and was_on_floor:
			velocity.y = JUMP_VEL
			if sfx != null:
				sfx.play("jump_pop", -6.5, randf_range(0.96, 1.05), 80)

		var iv := Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_W):
			iv.y -= 1.0
		if Input.is_physical_key_pressed(KEY_S):
			iv.y += 1.0
		if Input.is_physical_key_pressed(KEY_A):
			iv.x -= 1.0
		if Input.is_physical_key_pressed(KEY_D):
			iv.x += 1.0
		iv = iv.normalized()

		var sprinting := Input.is_physical_key_pressed(KEY_SHIFT) and iv.y <= 0.0
		var spd := (SPRINT_SPEED if sprinting else WALK_SPEED) * (1.25 if buff_speed_timer > 0.0 else 1.0)
		var yaw_basis := Basis(Vector3.UP, cam_yaw_node.rotation.y)
		var move_dir := (yaw_basis * Vector3(iv.x, 0.0, iv.y)).normalized()

		if move_dir.length_squared() > 0.01:
			velocity.x = move_dir.x * spd
			velocity.z = move_dir.z * spd
			_walk_t += delta * (14.0 if sprinting else 10.0)
			if was_on_floor:
				_step_cd -= delta
				if _step_cd <= 0.0:
					_step_cd = 0.24 if sprinting else 0.35
					if sfx != null:
						sfx.play("step_run", -9.0 if sprinting else -11.0, randf_range(1.04, 1.14) if sprinting else randf_range(0.93, 1.03), 60)
		else:
			_step_cd = minf(_step_cd, 0.08)
			velocity.x = move_toward(velocity.x, 0.0, 48.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 48.0 * delta)

		# Character smoothly faces camera aim yaw so third-person shooting & block-building align 100%!
		body_root.rotation.y = lerp_angle(body_root.rotation.y, cam_yaw_node.rotation.y, delta * 18.0)
		head_pivot.rotation.x = clampf(cam_pitch_node.rotation.x * 0.65, -0.6, 0.5)

		# Full-auto firing for assault rifle
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			var iid := get_active_item_id()
			if iid != "" and GameConfig.ITEMS.has(iid):
				var cfg: Dictionary = GameConfig.ITEMS[iid]
				if cfg["kind"] == "weapon" and bool(cfg.get("auto", false)):
					_fire_weapon(iid, cfg)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 48.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 48.0 * delta)

	move_and_slide()
	if not was_on_floor and is_on_floor() and _fall_speed_cached < -2.4 and sfx != null:
		sfx.play("land_thud", -6.5, randf_range(0.95, 1.05), 80)
		_fall_speed_cached = 0.0
	# Elevated builds can clear the wall. Keep players and their camera inside.
	global_position.x = clampf(global_position.x,GameConfig.BUILD_MIN_X+0.34,GameConfig.BUILD_MAX_X+0.66)
	global_position.z = minf(global_position.z,33.66)
	if global_position.z < -33.6:
		global_position.z = -33.6
		velocity.z = maxf(velocity.z, 0.0)
	_update_camera_and_limbs(delta)
	_update_hover_and_mc_wireframe()


func _update_camera_and_limbs(delta: float) -> void:
	_swing_t = move_toward(_swing_t, 0.0, delta * 5.4)
	_recoil_t = move_toward(_recoil_t, 0.0, delta * 6.0)

	var hspd := Vector2(velocity.x, velocity.z).length()
	var stride := sin(_walk_t) * clampf(hspd / WALK_SPEED, 0.0, 0.85)
	leg_l.rotation.x = stride
	leg_r.rotation.x = -stride
	arm_l.rotation.x = -stride * 0.7

	var has_item := get_active_item_id() != ""
	var hold_pose := 0.55 if has_item else 0.0
	var swing_add := sin(_swing_t * PI) * 1.15 - _recoil_t * 0.45
	arm_r.rotation.x = hold_pose + stride * 0.25 - swing_add

	# Sweep from eye level so the entire sight line stays clear.
	var eye_world := global_position + Vector3(0.0, 1.56, 0.0)
	cam_yaw_node.global_position = eye_world
	var space := get_world_3d().direct_space_state

	if first_person_mode:
		body_root.visible = false
		var ads := _is_ads_aiming()
		camera.position = Vector3.ZERO
		camera.fov = lerpf(camera.fov, 54.0 if ads else 72.0, delta * 14.0)

		# Wall-proximity pullback so handheld weapons/dishes never pierce counters, glass, or walls!
		var cam_fwd := -camera.global_transform.basis.z
		var fq := PhysicsRayQueryParameters3D.create(eye_world, eye_world + cam_fwd * 1.02)
		fq.collision_mask = CampusVoxelWorld.LAYER_STATIC_WORLD | CampusVoxelWorld.LAYER_INTERACTABLE
		fq.exclude = [get_rid()]
		var fhit := space.intersect_ray(fq)
		var target_pull := 0.0
		if not fhit.is_empty():
			var fdist := eye_world.distance_to(fhit["position"] as Vector3)
			target_pull = clampf((1.02 - fdist) / 0.68, 0.0, 1.0)
		_fp_wall_pull = target_pull if delta >= 0.045 else lerpf(_fp_wall_pull, target_pull, minf(1.0, delta * 22.0))

		var bob := absf(sin(_walk_t)) * clampf(hspd / WALK_SPEED, 0.0, 1.0) * 0.018
		fp_hand_anchor.position = Vector3(
			(0.22 if ads else 0.34) - _fp_wall_pull * 0.06,
			-0.26 + bob - _fp_wall_pull * 0.05,
			-0.48 + _recoil_t * 0.08 + _fp_wall_pull * 0.24
		)
		fp_hand_anchor.rotation = Vector3(_recoil_t * 0.35 - sin(_swing_t * PI) * 0.85 + _fp_wall_pull * 0.42, 0, -0.35 if _reload_timer > 0.0 else 0.0)
	else:
		var ads_tp := _is_ads_aiming()
		var inside := smoothstep(3.0,6.0,global_position.z) * (1.0-smoothstep(15.0,18.0,global_position.z))
		var boom := lerpf(2.6 if ads_tp else 3.85,1.4 if ads_tp else 2.1,inside)
		var desired := Vector3(lerpf(0.62,0.38,inside),0.22,boom)
		var sq := PhysicsShapeQueryParameters3D.new()
		sq.shape = _cam_sphere
		sq.collision_mask = CampusVoxelWorld.LAYER_STATIC_WORLD | INTERIOR_CAMERA_LAYER
		sq.exclude = [get_rid()]
		sq.transform = Transform3D(Basis.IDENTITY,eye_world)
		sq.motion = cam_pitch_node.global_basis * desired
		var travel := desired.length()
		var limit := travel * space.cast_motion(sq)[0]
		# Check upcoming shoulder paths while moving indoors. Each farther
		# probe has less influence, so a narrow post cannot snap the boom in.
		var movement := eye_world-_previous_eye
		if inside>0 and movement.length_squared()>0.00001 and movement.length()<0.3:
			var ahead := movement.normalized()*0.16
			for step in range(1,5):
				sq.transform = Transform3D(Basis.IDENTITY,eye_world+ahead*step)
				var predicted := travel * space.cast_motion(sq)[0]
				if predicted < 0.3: break
				limit = minf(limit,predicted+step*0.28)
		# Retract immediately at obstructions, ease out after clearing a corner.
		var distance := limit
		if not _snap_shoulder and delta < 0.045:
			distance = minf(limit,move_toward(camera.position.length(),limit,delta*6.0))
		_snap_shoulder = false
		camera.position = desired.normalized()*distance
		body_root.visible = distance > (0.66 if body_root.visible else 0.85)
		camera.fov = lerpf(camera.fov, 58.0 if ads_tp else 70.0, delta * 14.0)
	_previous_eye = eye_world
	# Limit both cameras while switching views. Keep the camera on the playable side even above the parapet.
	camera.global_position = camera.global_position.clamp(
		Vector3(GameConfig.BUILD_MIN_X+0.2,-100,-34.3),
		Vector3(GameConfig.BUILD_MAX_X+0.8,100,33.8))



func _is_holding_gun() -> bool:
	var iid := get_active_item_id()
	if iid == "" or not GameConfig.ITEMS.has(iid):
		return false
	return GameConfig.ITEMS[iid]["kind"] == "weapon" and GameConfig.ITEMS[iid].get("wtype", "") == "gun"


func _is_ads_aiming() -> bool:
	if ui_modal_open or not _is_holding_gun():
		_ads_toggled = false
		_ads_rmb_down = false
		return false
	return _ads_toggled or _ads_rmb_down


# ---------------------------------------------------------------------------
# Center-Crosshair Raycast Helper (Skips Behind-Player Depth in Third-Person)
# ---------------------------------------------------------------------------
func _cast_aim_ray(max_reach_from_player: float, mask: int) -> Dictionary:
	var cam_pos := camera.global_position
	var cam_fwd := -camera.global_transform.basis.z
	var eye_pt := global_position + Vector3(0, 1.54, 0)
	var start_offset := maxf(0.0, (eye_pt - cam_pos).dot(cam_fwd))
	var ray_start := cam_pos + cam_fwd * start_offset
	var ray_end := ray_start + cam_fwd * max_reach_from_player

	var q := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	q.collision_mask = mask
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


func _update_hover_and_mc_wireframe() -> void:
	_hovered_interactable = null
	var prompt := ""

	# 1. Check Indoor Interactables (Canteen Dishes, Market Checkout, Dorm Bed)
	const INTERACTION_MASK := CampusVoxelWorld.LAYER_STATIC_WORLD | CampusVoxelWorld.LAYER_INTERACTABLE
	var ihit := _cast_aim_ray(2.7, INTERACTION_MASK)
	# Shoulder offset can put the reticle just past the cashier's shoulder.
	if ihit.is_empty() and not first_person_mode and world.is_near_checkout(global_position):
		var eye := global_position + Vector3.UP * 1.54
		var query := PhysicsRayQueryParameters3D.create(eye, eye - camera.global_basis.z * 2.7, INTERACTION_MASK, [get_rid()])
		var center := get_world_3d().direct_space_state.intersect_ray(query)
		if not center.is_empty() and center.collider.get_meta("interact_kind", "") == "market_npc":
			ihit = center
	if not ihit.is_empty():
		var col: Object = ihit["collider"]
		if col is Node and (col as Node).is_in_group("interactable"):
			var inode := col as Node
			_hovered_interactable = inode
			var ikind := String(inode.get_meta("interact_kind", ""))
			var idata: Dictionary = inode.get_meta("interact_data", {})
			match ikind:
				"canteen_dish":
					prompt = "[E] %s  ¥%d" % [String(idata["title"]), int(idata["price"])]
				"facility":
					prompt = "[E] " + String(idata.title)
				"market_npc":
					prompt = "[E] 购物"
				"dorm_bed":
					prompt = "[E] 睡觉 · 回满血 −2分"
				"dorm_pc":
					prompt = "[E] 宿舍电脑 · 今日热点"

	if prompt == "" and OS.has_feature("web") and not ui_modal_open and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		prompt = "点击画面锁定鼠标视角  ·  按 Esc 或 P 暂停"

	if prompt != _last_prompt:
		_last_prompt = prompt
		hover_prompt_changed.emit(prompt)

	# 2. Update 1x1x1 MC Block Wireframe Cursor when holding a Block or Baseball Bat
	var iid := get_active_item_id()
	var show_wire := false
	if iid != "" and GameConfig.ITEMS.has(iid) and _hovered_interactable == null and not ui_modal_open:
		var cfg: Dictionary = GameConfig.ITEMS[iid]
		if cfg["kind"] == "block":
			var bhit := _cast_aim_ray(6.8, CampusVoxelWorld.LAYER_STATIC_WORLD)
			if not bhit.is_empty():
				var hp_pt: Vector3 = bhit["position"]
				var nrm: Vector3 = bhit["normal"]
				var place_pt := hp_pt + nrm * 0.04
				var cell := Vector3i(int(floor(place_pt.x)), int(floor(place_pt.y)), int(floor(place_pt.z)))
				if world.is_inside_build_zone(cell):
					show_wire = true
					_wireframe_box.global_position = Vector3(float(cell.x), float(cell.y), float(cell.z))
					var ok := world.can_place_player_block(cell, global_position, bool(cfg["solid"]))
					var m: Material = _mat_wire_ok if ok else _mat_wire_bad
					if _wireframe_mat_cur != m:
						_wireframe_mat_cur = m
						for e in _wireframe_edges:
							e.material_override = m
		elif iid == "bat":
			var rhit := _cast_aim_ray(5.5, CampusVoxelWorld.LAYER_STATIC_WORLD | CampusVoxelWorld.LAYER_INTERACTABLE)
			if not rhit.is_empty():
				var rcol: Object = rhit["collider"]
				if rcol is Node and (rcol as Node).is_in_group("player_block"):
					var rcell: Vector3i = (rcol as Node).get_meta("grid_cell")
					show_wire = true
					_wireframe_box.global_position = Vector3(float(rcell.x), float(rcell.y), float(rcell.z))
					if _wireframe_mat_cur != _mat_wire_bad:
						_wireframe_mat_cur = _mat_wire_bad
						for e in _wireframe_edges:
							e.material_override = _mat_wire_bad

	_wireframe_box.visible = show_wire


# ---------------------------------------------------------------------------
# Actions: Interact [E], Place/Remove 1x1x1 Blocks, Eat Canteen Food, Shoot!
# ---------------------------------------------------------------------------
func _try_interact_hovered() -> void:
	if _hovered_interactable == null or not is_instance_valid(_hovered_interactable):
		return
	var ikind := String(_hovered_interactable.get_meta("interact_kind", ""))
	var idata: Dictionary = _hovered_interactable.get_meta("interact_data", {})

	match ikind:
		"canteen_dish":
			var price := int(idata["price"])
			var item_id := String(idata["item_id"])
			if coins < price:
				toast_requested.emit("校园卡余额不足 (需要 ¥%d，当前 ¥%d)！夜晚击退感染者可赚取经费" % [price, coins], Color(1.0, 0.45, 0.36))
				return
			if not give_item(item_id, 1):
				toast_requested.emit("背包已满，未扣款", Color(1.0, 0.45, 0.36))
				return
			coins -= price
			sfx.play("checkout_scan", -3.0, 1.15)
			toast_requested.emit("已刷校园卡购买【%s】(-¥%d)，已放入快捷栏或背包！" % [String(idata["title"]), price], Color(0.45, 1.0, 0.62))
			stats_changed.emit()

		"facility":
			facility_requested.emit(idata.index)
		"market_npc":
			market_requested.emit()

		"dorm_bed":
			sleep_requested.emit()
		"dorm_pc":
			pc_requested.emit()


func _handle_primary_action() -> void:
	var iid := get_active_item_id()
	if iid == "" or not GameConfig.ITEMS.has(iid):
		return
	var cfg: Dictionary = GameConfig.ITEMS[iid]
	var kind: String = cfg["kind"]

	if kind == "block":
		_try_place_active_block(iid, cfg)
	elif kind == "food":
		_eat_active_food(iid, cfg)
	elif kind == "weapon":
		_fire_weapon(iid, cfg)


func _trigger_conflict_free_secondary() -> void:
	if _is_holding_gun():
		_ads_toggled = not _ads_toggled
		_ads_rmb_down = false
		if sfx != null:
			sfx.play("slot_tick", -10.5, 1.18 if _ads_toggled else 0.86, 30)
	else:
		_handle_secondary_action()


func _handle_secondary_action() -> void:
	var iid := get_active_item_id()
	if iid != "" and GameConfig.ITEMS.has(iid):
		var cfg: Dictionary = GameConfig.ITEMS[iid]
		if cfg.get("wtype", "") == "gun":
			return # Guns keep right-button aiming.

	var rhit := _cast_aim_ray(6.8, CampusVoxelWorld.LAYER_STATIC_WORLD | CampusVoxelWorld.LAYER_INTERACTABLE)
	if not rhit.is_empty():
		var col: Object = rhit["collider"]
		if col is Node and (col as Node).is_in_group("player_block"):
			var cell: Vector3i = (col as Node).get_meta("grid_cell")
			var refunded := String(world.player_blocks.get(cell, {}).get("id", ""))
			if refunded != "":
				if not give_item(refunded, 1):
					toast_requested.emit("背包已满，无法回收", Color(1.0, 0.45, 0.36))
					return
				world.remove_player_block(cell, false)
				_swing_t = 1.0
				toast_requested.emit("已无损拆除回收【%s】+1" % String(GameConfig.ITEMS[refunded]["name"]), Color(0.75, 0.92, 1.0))
			return


func _try_place_active_block(iid: String, cfg: Dictionary) -> void:
	var bhit := _cast_aim_ray(6.8, CampusVoxelWorld.LAYER_STATIC_WORLD)
	if bhit.is_empty():
		return
	var place_pt: Vector3 = (bhit["position"] as Vector3) + (bhit["normal"] as Vector3) * 0.04
	var cell := Vector3i(int(floor(place_pt.x)), int(floor(place_pt.y)), int(floor(place_pt.z)))

	if not world.is_inside_build_zone(cell):
		toast_requested.emit("仅限草坪上方建造，最高 %d 层" % (GameConfig.BUILD_MAX_Y + 1), Color(1.0, 0.62, 0.34))
		return
	if not world.can_place_player_block(cell, global_position, bool(cfg["solid"])):
		return

	if world.place_player_block(cell, iid):
		_swing_t = 1.0
		sfx.play("block_place", -3.5, randf_range(0.95, 1.08))
		consume_active_item(1)


func _eat_active_food(iid: String, cfg: Dictionary) -> void:
	_swing_t = 1.0
	var heal_amt := float(cfg["heal"])
	hp = minf(max_hp, hp + heal_amt)
	var btype := String(cfg["buff"])
	var bsec := float(cfg["buff_sec"])
	match btype:
		"speed":
			buff_speed_timer = maxf(buff_speed_timer, bsec)
		"tough":
			buff_tough_timer = maxf(buff_tough_timer, bsec)
		"haste":
			buff_haste_timer = maxf(buff_haste_timer, bsec)
	var sfx_eat := "drink_americano" if iid == "drink_americano" else "eat_food"
	sfx.play(sfx_eat, -2.5, 1.0)
	consume_active_item(1)
	stats_changed.emit()
	toast_requested.emit("已享用【%s】！恢复 %.0f 生命并获得状态加成" % [String(cfg["name"]), heal_amt], Color(0.45, 1.0, 0.62))


# ---------------------------------------------------------------------------
# Modern Weapons: Baseball Bat & Tactical Firearms
# ---------------------------------------------------------------------------
func start_gun_reload() -> void:
	if _reload_timer > 0.0:
		return
	var iid := get_active_item_id()
	if iid == "" or not GameConfig.ITEMS.has(iid):
		return
	var cfg: Dictionary = GameConfig.ITEMS[iid]
	if cfg["kind"] != "weapon" or cfg.get("wtype", "") != "gun":
		return
	var max_clip := int(cfg["clip"])
	if int(gun_clips.get(iid, 0)) >= max_clip:
		return
	var ammo_use := int(cfg["ammo_use"])
	if ammo_use > 0 and reserve_ammo <= 0:
		toast_requested.emit("备用弹药耗尽！可回【启真超市】购买备弹，或切 9mm 手枪(无限备弹)", Color(1.0, 0.48, 0.35))
		return
	var haste := 1.35 if buff_haste_timer > 0.0 else 1.0
	_ads_toggled = false
	_ads_rmb_down = false
	_reload_timer = float(cfg["reload"]) / haste
	sfx.play("reload", -4.5, 1.0)
	stats_changed.emit()


func _finish_gun_reload() -> void:
	var iid := get_active_item_id()
	if iid == "" or not GameConfig.ITEMS.has(iid):
		return
	var cfg: Dictionary = GameConfig.ITEMS[iid]
	if cfg["kind"] != "weapon" or cfg.get("wtype", "") != "gun":
		return
	var max_clip := int(cfg["clip"])
	var ammo_use := int(cfg["ammo_use"])
	if ammo_use == 0:
		gun_clips[iid] = max_clip
	else:
		var need := max_clip - int(gun_clips[iid])
		var can_load := mini(need, maxi(1, reserve_ammo / ammo_use))
		if reserve_ammo > 0 and can_load > 0:
			gun_clips[iid] = int(gun_clips[iid]) + can_load
			reserve_ammo = maxi(0, reserve_ammo - can_load * ammo_use)
	sfx.play("reload_done", -3.2, 1.0)
	stats_changed.emit()


func weapon_damage(iid: String) -> float:
	return float(GameConfig.ITEMS[iid].damage)*(1.0+0.2*int(upgrades.get(iid,0)))


func _fire_weapon(iid: String, cfg: Dictionary) -> void:
	if _fire_cd > 0.0 or _reload_timer > 0.0:
		return
	var haste := 1.35 if buff_haste_timer > 0.0 else 1.0

	if String(cfg["wtype"]) == "melee":
		_fire_cd = float(cfg["cooldown"]) / haste
		_swing_t = 1.0
		sfx.play("bat_swing", -3.5, randf_range(0.95, 1.08))
		var fwd := -camera.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var reach := float(cfg["range"])
		var dmg := weapon_damage(iid)
		var kb := float(cfg["knockback"])
		var hit_any := false
		for m in get_tree().get_nodes_in_group("monster"):
			if not is_instance_valid(m) or m.get("is_dead") == true:
				continue
			var mn := m as Node3D
			var to_m := (mn.global_position + Vector3(0, 0.9, 0)) - (global_position + Vector3(0, 1.1, 0))
			if to_m.length() <= reach + 0.6 and fwd.dot(to_m.normalized()) > 0.25:
				if mn.has_method("take_hit"):
					mn.take_hit(dmg, fwd * kb + Vector3(0, 2.2, 0))
					hit_confirmed.emit(mn.global_position + Vector3(0, 1.4, 0), dmg, false)
					hit_any = true
		if hit_any:
			sfx.play("bat_hit", -2.5, randf_range(0.97, 1.05))
		return

	# Gun Firing!
	var cur_clip := int(gun_clips.get(iid, 0))
	if cur_clip <= 0:
		start_gun_reload()
		return

	gun_clips[iid] = cur_clip - 1
	_fire_cd = float(cfg["cooldown"]) / haste
	_recoil_t = 0.65 if iid == "shotgun" else (0.28 if iid == "pistol" else 0.18)

	var sfx_key := "shotgun_blast" if iid == "shotgun" else ("pistol_shot" if iid == "pistol" else "rifle_shot")
	sfx.play(sfx_key, -3.5, randf_range(0.95, 1.06))

	var pellets := int(cfg["pellets"])
	var spread := float(cfg["spread"]) * (0.45 if _is_ads_aiming() else 1.0)
	var max_r := float(cfg["range"])
	var dmg_p := weapon_damage(iid)
	var kb_p := float(cfg["knockback"])

	var cam_basis := camera.global_transform.basis
	var muzzle_pt := (fp_hand_anchor.global_position if first_person_mode else tp_hand_anchor.global_position) + (-cam_basis.z * 0.45)

	var hit_body := false
	var hit_head := false
	for _p in range(pellets):
		var dir := (-cam_basis.z + cam_basis.x * randf_range(-spread, spread) + cam_basis.y * randf_range(-spread, spread)).normalized()
		var eye_pt := global_position + Vector3(0, 1.54, 0)
		var start_off := maxf(0.0, (eye_pt - camera.global_position).dot(dir))
		var r_start := camera.global_position + dir * start_off
		var r_end := r_start + dir * max_r

		var q := PhysicsRayQueryParameters3D.create(r_start, r_end)
		q.collision_mask = CampusVoxelWorld.LAYER_STATIC_WORLD | CampusVoxelWorld.LAYER_INTERACTABLE | 2
		q.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)

		var end_pt := r_end
		if not hit.is_empty():
			end_pt = hit["position"]
			var col: Object = hit["collider"]
			if col is Node:
				var cnode := col as Node
				if cnode.is_in_group("monster") and cnode.get("is_dead") != true:
					var is_head := end_pt.y >= (cnode as Node3D).global_position.y + 1.38
					var final_d := dmg_p * (2.1 if is_head else 1.0)
					cnode.take_hit(final_d, dir * kb_p, is_head)
					hit_confirmed.emit(end_pt, final_d, is_head)
					if is_head:
						hit_head = true
					else:
						hit_body = true
				elif cnode.is_in_group("player_block"):
					var pcell: Vector3i = cnode.get_meta("grid_cell")
					if world.player_blocks.has(pcell) and String(world.player_blocks[pcell]["id"]) == "c4_bomb":
						world.detonate_c4_at_cell(pcell)
				else:
					world.spawn_voxel_debris(end_pt, Color(0.95, 0.86, 0.55), 3)

		world.spawn_tracer(muzzle_pt, end_pt, Color(1.0, 0.88, 0.42))

	if hit_head:
		sfx.play("headshot_ding", -4.0, randf_range(0.98, 1.04))
	elif hit_body:
		sfx.play("hit_tick", -6.5, randf_range(0.95, 1.06))

	if int(gun_clips[iid]) <= 0:
		start_gun_reload()
	stats_changed.emit()


func take_damage(amount: float) -> void:
	if is_dead:
		return
	var mult := 0.75 if buff_tough_timer > 0.0 else 1.0
	hp = maxf(0.0, hp - amount * mult)
	_recoil_t = minf(1.0, _recoil_t + 0.35)
	sfx.play("player_oof", -3.0, randf_range(0.96, 1.05), 140)
	stats_changed.emit()
	if hp <= 0.0:
		is_dead = true
		player_died.emit()
