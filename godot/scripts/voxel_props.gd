extends RefCounted
class_name VoxelProps

static var _box_cache: Dictionary = {}


static func _get_box_mesh(sz: Vector3) -> BoxMesh:
	var key := Vector3i(roundi(sz.x * 1000.0), roundi(sz.y * 1000.0), roundi(sz.z * 1000.0))
	if _box_cache.has(key):
		return _box_cache[key]
	var bm := BoxMesh.new()
	bm.size = sz
	_box_cache[key] = bm
	return bm


static func add_part(parent: Node3D, pos: Vector3, sz: Vector3, col: Color, glow: float = 0.0, alpha: float = 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _get_box_mesh(sz)
	mi.position = pos
	mi.material_override = McTextures.get_flat_mat(col, glow, alpha)
	parent.add_child(mi)
	return mi


static func add_tex_part(parent: Node3D, pos: Vector3, sz: Vector3, top_k: String, side_k: String, bot_k: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = McTextures.make_unit_block_mesh(top_k, side_k, bot_k, sz)
	mi.position = pos
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------------------
# Detailed 3D Voxel Dishes for Canteen Counter & Player Hand!
# ---------------------------------------------------------------------------
static func build_food_dish_model(item_id: String, scale_f: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.scale = Vector3.ONE * scale_f

	match item_id:
		"meal_drumstick":
			# Stainless/white canteen compartment tray + rice + crispy roasted drumstick + broccoli!
			add_part(root, Vector3(0, 0.03, 0), Vector3(0.54, 0.06, 0.40), Color(0.90, 0.92, 0.94))
			add_part(root, Vector3(-0.14, 0.09, 0.02), Vector3(0.20, 0.10, 0.24), Color(0.98, 0.98, 0.96)) # Steamed rice
			add_part(root, Vector3(0.08, 0.12, -0.02), Vector3(0.24, 0.14, 0.16), Color(0.76, 0.38, 0.12)) # Crispy drumstick meat
			add_part(root, Vector3(0.22, 0.11, -0.02), Vector3(0.12, 0.06, 0.06), Color(0.95, 0.92, 0.84)) # Bone handle
			add_part(root, Vector3(0.08, 0.10, 0.12), Vector3(0.14, 0.09, 0.10), Color(0.22, 0.66, 0.24)) # Broccoli

		"meal_noodles":
			# Ceramic noodle bowl + rich braised beef broth + noodles + beef cubes + scallions + chopsticks!
			add_part(root, Vector3(0, 0.04, 0), Vector3(0.36, 0.08, 0.36), Color(0.94, 0.94, 0.96))
			add_part(root, Vector3(0, 0.12, 0), Vector3(0.46, 0.12, 0.46), Color(0.94, 0.94, 0.96))
			add_part(root, Vector3(0, 0.16, 0), Vector3(0.38, 0.05, 0.38), Color(0.58, 0.24, 0.10)) # Braised soup
			add_part(root, Vector3(-0.04, 0.19, 0.02), Vector3(0.24, 0.04, 0.18), Color(0.95, 0.86, 0.56)) # Noodles
			add_part(root, Vector3(0.08, 0.20, -0.06), Vector3(0.10, 0.07, 0.10), Color(0.36, 0.16, 0.09)) # Beef chunks
			add_part(root, Vector3(-0.08, 0.20, -0.08), Vector3(0.08, 0.04, 0.08), Color(0.24, 0.74, 0.26)) # Scallions
			add_part(root, Vector3(0.04, 0.21, 0.12), Vector3(0.52, 0.03, 0.04), Color(0.52, 0.32, 0.16)) # Chopsticks

		"drink_americano":
			# Modern ZJU Coffee Cup + dark iced Americano + kraft sleeve + lid + green straw!
			add_part(root, Vector3(0, 0.16, 0), Vector3(0.22, 0.32, 0.22), Color(0.22, 0.13, 0.09), 0.0, 0.88)
			add_part(root, Vector3(0, 0.16, 0), Vector3(0.24, 0.13, 0.24), Color(0.74, 0.56, 0.36)) # Kraft cup sleeve
			add_part(root, Vector3(0, 0.33, 0), Vector3(0.25, 0.04, 0.25), Color(0.95, 0.96, 0.98)) # White lid
			var straw := add_part(root, Vector3(0.04, 0.41, 0), Vector3(0.04, 0.18, 0.04), Color(0.16, 0.68, 0.36))
			straw.rotation_degrees = Vector3(0, 0, -14)

	return root


# ---------------------------------------------------------------------------
# Detailed 3D Handheld Weapon / Block / Food Model for Character Hand!
# ---------------------------------------------------------------------------
static func build_handheld_model(item_id: String, is_fp: bool = false) -> Node3D:
	var root := Node3D.new()
	if not GameConfig.ITEMS.has(item_id):
		return root

	var cfg: Dictionary = GameConfig.ITEMS[item_id]
	var kind: String = cfg["kind"]

	if kind == "food":
		var f_scale := 0.38 if not is_fp else 0.35
		if item_id == "drink_americano":
			f_scale = 0.46 if not is_fp else 0.42
		var dish := build_food_dish_model(item_id, f_scale)
		if is_fp:
			if item_id == "drink_americano":
				dish.position = Vector3(-0.02, -0.05, -0.04)
				dish.rotation_degrees = Vector3(8, -20, 3)
			else:
				dish.position = Vector3(-0.03, -0.01, -0.05)
				dish.rotation_degrees = Vector3(18, -26, 0)
		else:
			if item_id == "drink_americano":
				dish.position = Vector3(0.03, -0.07, -0.12)
			else:
				dish.position = Vector3(0.04, -0.01, -0.14)
				dish.rotation_degrees = Vector3(0, 12, 0)
		root.add_child(dish)
		return root

	if kind == "block":
		if item_id == "wire_trap":
			var wt := build_wire_trap_model()
			wt.scale = Vector3.ONE * (0.18 if is_fp else 0.20)
			wt.position = Vector3(-0.01, -0.02, -0.05) if is_fp else Vector3(0.04, -0.03, -0.13)
			wt.rotation_degrees = Vector3(20, -34, 0) if is_fp else Vector3(6, 28, 0)
			root.add_child(wt)
		elif item_id == "c4_bomb":
			var c4 := build_c4_model()
			c4.scale = Vector3.ONE * (0.24 if is_fp else 0.27)
			c4.position = Vector3(-0.01, -0.03, -0.05) if is_fp else Vector3(0.04, -0.03, -0.13)
			c4.rotation_degrees = Vector3(16, -32, 0) if is_fp else Vector3(4, 22, 0)
			root.add_child(c4)
		else:
			var bsz := Vector3.ONE * (0.17 if is_fp else 0.19)
			var blk := add_tex_part(
				root,
				Vector3(-0.01, 0.00, -0.05) if is_fp else Vector3(0.04, 0.01, -0.13),
				bsz,
				cfg["tex_top"], cfg["tex_side"], cfg["tex_bot"]
			)
			blk.rotation_degrees = Vector3(16, -38, -3) if is_fp else Vector3(4, 32, 0)
		return root

	# Modern Voxel Weapons!
	match item_id:
		"bat":
			var bat_p := Node3D.new()
			if is_fp:
				bat_p.scale = Vector3.ONE * 0.86
				bat_p.position = Vector3(0.02, -0.15, -0.04)
				bat_p.rotation_degrees = Vector3(-18, 12, 10)
			else:
				bat_p.scale = Vector3.ONE * 0.90
				bat_p.position = Vector3(0.02, -0.03, -0.06)
				bat_p.rotation_degrees = Vector3(-22, -6, -10)
			root.add_child(bat_p)
			add_part(bat_p, Vector3(0, 0.00, 0), Vector3(0.068, 0.028, 0.068), Color(0.20, 0.22, 0.25)) # Pommel knob
			add_part(bat_p, Vector3(0, 0.11, 0), Vector3(0.054, 0.20, 0.054), Color(0.14, 0.14, 0.16)) # Grip tape
			add_part(bat_p, Vector3(0, 0.27, 0), Vector3(0.068, 0.14, 0.068), Color(0.70, 0.74, 0.80)) # Taper neck
			add_part(bat_p, Vector3(0, 0.50, 0), Vector3(0.084, 0.34, 0.084), Color(0.78, 0.82, 0.87)) # Alloy barrel
			add_part(bat_p, Vector3(0, 0.54, 0), Vector3(0.088, 0.055, 0.088), Color(0.82, 0.18, 0.16)) # Varsity band

		"pistol":
			var gun := Node3D.new()
			gun.scale = Vector3.ONE * (0.88 if is_fp else 0.85)
			if is_fp:
				gun.rotation_degrees = Vector3(0, 3, 0)
			root.add_child(gun)
			add_part(gun, Vector3(0, -0.05, -0.03), Vector3(0.072, 0.16, 0.088), Color(0.14, 0.15, 0.17)) # Grip
			add_part(gun, Vector3(0, 0.05, -0.14), Vector3(0.080, 0.088, 0.30), Color(0.24, 0.26, 0.30)) # CNC Slide
			add_part(gun, Vector3(0, -0.005, -0.20), Vector3(0.062, 0.050, 0.12), Color(0.16, 0.17, 0.20)) # Tac light
			add_part(gun, Vector3(0, -0.005, -0.265), Vector3(0.044, 0.042, 0.018), Color(1.0, 0.95, 0.78), 2.2)

		"shotgun":
			var gun := Node3D.new()
			gun.scale = Vector3.ONE * (0.88 if is_fp else 0.84)
			if is_fp:
				gun.position = Vector3(0.0, -0.01, 0.04)
				gun.rotation_degrees = Vector3(0, 2.5, 0)
			root.add_child(gun)
			add_part(gun, Vector3(0, -0.04, 0.02), Vector3(0.082, 0.125, 0.22), Color(0.15, 0.15, 0.17)) # Stock
			add_part(gun, Vector3(0, 0.025, -0.18), Vector3(0.092, 0.11, 0.26), Color(0.24, 0.26, 0.30)) # Receiver
			add_part(gun, Vector3(0.052, 0.025, -0.18), Vector3(0.024, 0.062, 0.13), Color(0.84, 0.16, 0.16)) # Side-saddle red shells
			add_part(gun, Vector3(0, 0.055, -0.48), Vector3(0.054, 0.054, 0.42), Color(0.20, 0.22, 0.25)) # Barrel
			add_part(gun, Vector3(0, 0.00, -0.43), Vector3(0.074, 0.064, 0.22), Color(0.12, 0.12, 0.14)) # Pump forend

		"rifle":
			var gun := Node3D.new()
			gun.scale = Vector3.ONE * (0.86 if is_fp else 0.82)
			if is_fp:
				gun.position = Vector3(0.0, -0.015, 0.05)
				gun.rotation_degrees = Vector3(0, 2.5, 0)
			root.add_child(gun)
			add_part(gun, Vector3(0, -0.02, 0.03), Vector3(0.082, 0.125, 0.20), Color(0.15, 0.16, 0.18)) # Stock
			add_part(gun, Vector3(0, -0.09, -0.08), Vector3(0.066, 0.15, 0.082), Color(0.14, 0.15, 0.17)) # Grip
			add_part(gun, Vector3(0, 0.035, -0.17), Vector3(0.092, 0.12, 0.28), Color(0.22, 0.24, 0.28)) # Receiver
			add_part(gun, Vector3(0, -0.11, -0.23), Vector3(0.064, 0.20, 0.092), Color(0.14, 0.15, 0.17)) # Curved Mag
			add_part(gun, Vector3(0, 0.035, -0.44), Vector3(0.082, 0.092, 0.30), Color(0.19, 0.21, 0.24)) # M-LOK Handguard
			add_part(gun, Vector3(0, 0.045, -0.67), Vector3(0.046, 0.046, 0.21), Color(0.32, 0.34, 0.38)) # Barrel
			add_part(gun, Vector3(0, 0.125, -0.17), Vector3(0.082, 0.080, 0.11), Color(0.14, 0.15, 0.17)) # Holo Sight
			add_part(gun, Vector3(0, 0.125, -0.17), Vector3(0.026, 0.026, 0.018), Color(1.0, 0.20, 0.20), 2.8)

	return root


# ---------------------------------------------------------------------------
# Functional Block 3D Models (Electric Wire, C4 Bomb)
# ---------------------------------------------------------------------------
static func build_wire_trap_model() -> Node3D:
	var root := Node3D.new()
	# Base plate + 4 steel insulator posts + electrified glowing cyan-blue wire bars
	add_part(root, Vector3(0, 0.04, 0), Vector3(0.92, 0.08, 0.92), Color(0.22, 0.24, 0.27))
	for sx in [-0.36, 0.36]:
		for sz in [-0.36, 0.36]:
			add_part(root, Vector3(sx, 0.28, sz), Vector3(0.09, 0.48, 0.09), Color(0.32, 0.35, 0.40))
	for h in [0.22, 0.40]:
		var b1 := add_part(root, Vector3(0, h, 0), Vector3(0.92, 0.04, 0.04), Color(0.36, 0.86, 1.0), 2.2)
		b1.rotation_degrees = Vector3(0, 45, 0)
		var b2 := add_part(root, Vector3(0, h, 0), Vector3(0.92, 0.04, 0.04), Color(0.36, 0.86, 1.0), 2.2)
		b2.rotation_degrees = Vector3(0, -45, 0)
	return root


static func build_c4_model() -> Node3D:
	var root := Node3D.new()
	add_tex_part(root, Vector3(0, 0.22, 0), Vector3(0.68, 0.44, 0.52), "steel_plate", "c4_side", "steel_plate")
	add_part(root, Vector3(0.16, 0.48, 0), Vector3(0.04, 0.14, 0.04), Color(0.15, 0.15, 0.17)) # Antenna
	add_part(root, Vector3(0.16, 0.56, 0), Vector3(0.07, 0.07, 0.07), Color(1.0, 0.16, 0.16), 3.2) # Blinking LED
	return root


# ---------------------------------------------------------------------------
# Fine Multi-Voxel Interior Furniture (Canteen, Market Shelving, Single Dorm)
# ---------------------------------------------------------------------------
static func build_canteen_table_set() -> Node3D:
	var root := Node3D.new()
	# Warm wood tabletop (1.6m x 0.9m) + 4 steel legs + 2 red/orange canteen benches!
	add_tex_part(root, Vector3(0, 0.76, 0), Vector3(1.60, 0.08, 0.86), "wood_planks", "wood_planks", "wood_planks")
	for lx in [-0.68, 0.68]:
		for lz in [-0.34, 0.34]:
			add_part(root, Vector3(lx, 0.38, lz), Vector3(0.08, 0.74, 0.08), Color(0.24, 0.26, 0.30))
	for bz in [-0.66, 0.66]:
		add_part(root, Vector3(0, 0.44, bz), Vector3(1.45, 0.07, 0.32), Color(0.84, 0.28, 0.18))
		add_part(root, Vector3(-0.55, 0.22, bz), Vector3(0.07, 0.42, 0.26), Color(0.24, 0.26, 0.30))
		add_part(root, Vector3(0.55, 0.22, bz), Vector3(0.07, 0.42, 0.26), Color(0.24, 0.26, 0.30))
	return root


static func build_market_shopkeeper_npc() -> Node3D:
	var root := Node3D.new()
	# Authentic Minecraft Voxel Shopkeeper NPC facing -Z (North entrance) in green apron and cap!
	var leg_mesh := McTextures.make_unit_block_mesh("student_jeans", "student_jeans", "student_jeans", Vector3(0.23, 0.72, 0.23))
	for lx in [-0.12, 0.12]:
		var lmi := MeshInstance3D.new()
		lmi.mesh = leg_mesh
		lmi.position = Vector3(lx, 0.36, 0)
		root.add_child(lmi)

	# Torso: Green apron with yellow trim & Name Badge
	add_part(root, Vector3(0, 1.09, 0), Vector3(0.50, 0.74, 0.28), Color("087665"))
	add_part(root, Vector3(0, 1.09, -0.145), Vector3(0.12, 0.72, 0.02), Color(0.95, 0.96, 0.98)) # White shirt collar/center
	add_part(root, Vector3(-0.08, 1.09, -0.15), Vector3(0.04, 0.72, 0.02), Color("f7cb58"))
	add_part(root, Vector3(0.08, 1.09, -0.15), Vector3(0.04, 0.72, 0.02), Color("f7cb58"))
	add_part(root, Vector3(0.16, 1.26, -0.15), Vector3(0.10, 0.07, 0.02), Color(1.0, 0.84, 0.22)) # Gold staff badge

	# Arms: White sleeves + handheld barcode scanner in right hand!
	add_part(root, Vector3(-0.36, 1.08, 0), Vector3(0.21, 0.68, 0.21), Color("fff2d9"))

	var arm_r := Node3D.new()
	arm_r.name = "WaveArm"
	arm_r.position = Vector3(0.36, 1.38, 0)
	arm_r.rotation.x = 0.38
	root.add_child(arm_r)
	add_part(arm_r, Vector3(0, -0.30, 0), Vector3(0.21, 0.68, 0.21), Color("fff2d9"))
	add_part(arm_r, Vector3(0, -0.58, -0.14), Vector3(0.08, 0.16, 0.22), Color(0.18, 0.20, 0.24)) # Barcode scanner
	add_part(arm_r, Vector3(0, -0.54, -0.26), Vector3(0.07, 0.06, 0.04), Color(0.98, 0.46, 0.12), 1.8)

	# MC Voxel Head + matching cap!
	var h_mi := MeshInstance3D.new()
	h_mi.mesh = McTextures.make_head_mesh(Vector3(0.48, 0.48, 0.48), "student_face", Color(0.15, 0.14, 0.16))
	h_mi.position = Vector3(0, 1.70, 0)
	root.add_child(h_mi)
	add_part(root, Vector3(0, 1.95, 0), Vector3(0.52, 0.12, 0.52), Color("087665")) # Cap crown
	add_part(root, Vector3(0, 1.90, -0.32), Vector3(0.46, 0.05, 0.18), Color("10584e")) # Cap front visor
	add_part(root, Vector3(0, 1.95, -0.27), Vector3(0.20, 0.07, 0.02), Color("f7cb58")) # Cap gold logo

	return root


static func build_canteen_chef_npc() -> Node3D:
	var root := Node3D.new()
	# MC Voxel Canteen Chef / Auntie NPC facing -Z (North dining hall) in crisp white chef uniform, red apron & tall chef hat!
	var leg_mesh := McTextures.make_unit_block_mesh("student_jeans", "student_jeans", "student_jeans", Vector3(0.23, 0.72, 0.23))
	for lx in [-0.12, 0.12]:
		var lmi := MeshInstance3D.new()
		lmi.mesh = leg_mesh
		lmi.position = Vector3(lx, 0.36, 0)
		root.add_child(lmi)

	# White Chef Jacket + Crimson Apron + Brass Buttons
	add_part(root, Vector3(0, 1.09, 0), Vector3(0.50, 0.74, 0.28), Color("f6f8fa"))
	add_part(root, Vector3(0, 0.94, -0.146), Vector3(0.42, 0.44, 0.02), Color("9e2b25")) # Red apron
	for by in [1.22, 1.32]:
		add_part(root, Vector3(-0.08, by, -0.146), Vector3(0.035, 0.035, 0.02), Color("323a44"))
		add_part(root, Vector3(0.08, by, -0.146), Vector3(0.035, 0.035, 0.02), Color("323a44"))

	add_part(root, Vector3(-0.36, 1.08, 0), Vector3(0.21, 0.68, 0.21), Color("f6f8fa"))
	var arm_r := Node3D.new()
	arm_r.name = "LadleArm"
	arm_r.position = Vector3(0.36, 1.38, 0)
	arm_r.rotation.x = 0.32
	root.add_child(arm_r)
	add_part(arm_r, Vector3(0, -0.30, 0), Vector3(0.21, 0.68, 0.21), Color("f6f8fa"))
	# Stainless Soup Ladle in right hand (kept tight so it never clips into the serving counter!)
	add_part(arm_r, Vector3(0, -0.58, -0.12), Vector3(0.04, 0.04, 0.26), Color("c8d0d8"))
	add_part(arm_r, Vector3(0, -0.60, -0.25), Vector3(0.11, 0.07, 0.11), Color("aeb8c2"))

	var h_mi := MeshInstance3D.new()
	h_mi.mesh = McTextures.make_head_mesh(Vector3(0.48, 0.48, 0.48), "student_face", Color(0.15, 0.14, 0.16))
	h_mi.position = Vector3(0, 1.70, 0)
	root.add_child(h_mi)
	# Classic Pleated White Chef Toque Hat!
	add_part(root, Vector3(0, 1.96, 0), Vector3(0.50, 0.10, 0.50), Color("eef2f6"))
	add_part(root, Vector3(0, 2.13, 0), Vector3(0.54, 0.26, 0.54), Color("ffffff"))

	return root


static func build_dorm_single_bed() -> Node3D:
	var root := Node3D.new()
	# 1.25m x 2.15m wooden bedframe + headboard + white mattress + pillow + ZJU blue quilt!
	add_tex_part(root, Vector3(0, 0.28, 0), Vector3(1.26, 0.22, 2.16), "wood_planks", "wood_planks", "wood_planks")
	add_tex_part(root, Vector3(0, 0.68, 1.02), Vector3(1.26, 0.72, 0.12), "wood_planks", "wood_planks", "wood_planks") # Headboard
	for lx in [-0.56, 0.56]:
		for lz in [-0.98, 0.98]:
			add_part(root, Vector3(lx, 0.12, lz), Vector3(0.12, 0.24, 0.12), Color(0.45, 0.30, 0.17))
	add_part(root, Vector3(0, 0.44, 0), Vector3(1.18, 0.16, 2.02), Color(0.95, 0.95, 0.97)) # Mattress
	add_part(root, Vector3(0, 0.56, 0.72), Vector3(0.76, 0.12, 0.38), Color(0.98, 0.98, 1.0)) # Pillow
	add_part(root, Vector3(0, 0.48, -0.26), Vector3(1.22, 0.18, 1.38), Color(0.16, 0.38, 0.76)) # ZJU Blue Quilt!
	return root


static func build_desk_and_computer() -> Node3D:
	var root := Node3D.new()
	add_tex_part(root, Vector3(0, 0.76, 0), Vector3(1.45, 0.08, 0.74), "wood_planks", "wood_planks", "wood_planks")
	for lx in [-0.64, 0.64]:
		for lz in [-0.30, 0.30]:
			add_part(root, Vector3(lx, 0.38, lz), Vector3(0.08, 0.74, 0.08), Color(0.22, 0.24, 0.28))
	# Widescreen Monitor + Stand + Glowing Screen + Keyboard!
	add_part(root, Vector3(0, 0.90, 0.16), Vector3(0.12, 0.22, 0.08), Color(0.16, 0.17, 0.20))
	add_part(root, Vector3(0, 1.14, 0.14), Vector3(0.74, 0.44, 0.06), Color(0.13, 0.14, 0.17))
	var scr_col := Color(0.24, 0.84, 0.68)
	add_part(root, Vector3(0, 1.14, 0.105), Vector3(0.68, 0.38, 0.02), scr_col, 2.2)
	add_part(root, Vector3(0, 0.81, -0.10), Vector3(0.46, 0.03, 0.16), Color(0.18, 0.19, 0.22))
	# Desk Lamp
	add_part(root, Vector3(-0.52, 0.96, 0.12), Vector3(0.05, 0.34, 0.05), Color(0.25, 0.26, 0.30))
	add_part(root, Vector3(-0.46, 1.14, 0.08), Vector3(0.18, 0.08, 0.14), Color(1.0, 0.92, 0.70), 2.4)
	return root
