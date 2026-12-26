extends "res://scripts/interior_fixture.gd"

# Batched interior fixtures for Building 1: 【大食堂】
# Interior clear air bounds: X in [-18.0, -7.0] (center -12.5), Y in [0.0, 4.0], Z in [6.0, 16.0]
# Doorway: X in [-14.0, -11.0], Y in [0.0, 3.0] at Z = 6.0
# Windows: North Z=6 (X=-17..-15, -10..-8), West X=-18 (Z=8..11, 12..15), East X=-7 (Z=8..12)

const CRIMSON := "9e2b25"
const DARK_RED := "6e1c18"
const CREAM := "f7f1e3"
const WARM_TILE := "eadbc2"
const GOLD := "f2be4c"
const STEEL := "c8d0d8"
const DARK_STEEL := "6e7884"
const INK := "232b33"
const WOOD := "c88a52"
const DARK_WOOD := "87562d"

func _ready() -> void:
	name = "ZjuCanteenInterior"

	_build_serving_counter_and_kitchen()
	_build_sneeze_guard_glass()
	_build_dining_tables()
	_build_sterilizer_and_soup_station()
	_build_tray_return_station()
	_build_handwash_station()
	_build_ceiling_and_cornice()
	barrier("ServingGlass",Vector3(-12.5,1.88,13.74),Vector3(10.96,0.66,0.05),CAMERA_LAYER)
	barrier("WindowHeader",Vector3(-12.5,2.92,13.74),Vector3(10.96,1.44,0.38))
	for x in [-17.82,-14.10,-10.90,-7.18]:
		barrier("CounterPost",Vector3(x,1.62,13.74),Vector3(0.28,1.16,0.21))
	bake_room()


func sign_text(value: String, pos: Vector3, height: float, tint := CREAM, rot_y_deg := 180.0) -> void:
	var label := Label3D.new()
	label.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	label.text = value
	label.font_size = 52
	label.outline_size = 6
	label.outline_modulate = Color(0.12, 0.06, 0.05, 0.92)
	label.pixel_size = height / 52.0
	label.modulate = Color(tint)
	label.double_sided = false
	label.position = pos

	add_child(label)


func _build_serving_counter_and_kitchen() -> void:
	# Centered at X = -12.5, Z = 14.65 (spans X in [-17.98, -7.02] -> width 10.96m)
	# Local X in [-5.48, +5.48], Local Z = world_z - 14.65
	# 1. Front Serving Counter (World Z in [13.56, 14.48] -> Local Z in [-1.09, -0.17])
	block(0.0, 0.06, -0.61, 10.94, 0.12, 0.84, INK) # Recessed toe-kick
	block(0.0, 0.53, -0.62, 10.94, 0.82, 0.86, CREAM) # Main counter body
	for bay_x in [-3.2, 0.0, 3.2]:
		block(bay_x, 0.54, -1.065, 2.74, 0.60, 0.03, CRIMSON)
		block(bay_x, 0.86, -1.075, 2.78, 0.045, 0.02, GOLD)
		block(bay_x, 0.22, -1.075, 2.78, 0.035, 0.02, GOLD)
	# Brushed stainless countertop (Y in [0.94, 1.04], World Z in [13.50, 14.52])
	block(0.0, 0.99, -0.64, 10.96, 0.10, 1.02, STEEL)
	block(0.0, 0.99, -1.16, 10.96, 0.10, 0.03, DARK_STEEL)

	# 3-bar stainless tray slide rail along front (World Z in [13.28, 13.50])
	for bx in [-4.9, -2.45, 0.0, 2.45, 4.9]:
		block(bx, 0.88, -1.26, 0.06, 0.05, 0.24, DARK_STEEL)
	for rz in [-1.35, -1.28, -1.21]:
		block(0.0, 0.915, rz, 10.72, 0.026, 0.026, STEEL)

	# 2. Four Partition Columns & Overhead Menu Fascia Beam (World Z = 13.74 -> Local Z = -0.91)
	for px in [-5.32, -1.60, 1.60, 5.32]:
		block(px, 2.50, -0.91, 0.28, 2.92, 0.20, CREAM)
		block(px, 2.50, -1.02, 0.22, 2.90, 0.03, CRIMSON)
	# Continuous upper menu header beam (Y in [2.24, 3.02])
	block(0.0, 2.63, -0.91, 10.94, 0.78, 0.22, DARK_RED)
	block(0.0, 2.25, -1.03, 10.94, 0.05, 0.03, GOLD)
	block(0.0, 3.01, -1.03, 10.94, 0.05, 0.03, GOLD)

	# Center top crest backing plate for main canteen title (prevents ceiling backlight glare!)
	block(0.0, 3.30, -0.91, 4.76, 0.56, 0.22, DARK_RED)
	block(0.0, 3.57, -1.03, 4.80, 0.05, 0.03, GOLD)

	# 3 Illuminated Menu Lightboxes & 3 Yellow Campus-Card POS Terminals
	for i in 3:
		var bx := -3.2 + i * 3.2
		block(bx, 2.63, -1.03, 2.76, 0.56, 0.04, INK)
		block(bx, 2.63, -1.055, 2.68, 0.48, 0.02, CRIMSON)
		# POS Card Reader right of each pass-through window (Y = 1.04..1.28)
		var pos_x := bx + 1.14
		block(pos_x, 1.09, -0.96, 0.08, 0.12, 0.08, INK)
		block(pos_x, 1.20, -0.98, 0.26, 0.18, 0.10, GOLD)
		block(pos_x, 1.21, -1.035, 0.21, 0.12, 0.02, "4ee6c8")

	# 3. Open Back-Kitchen Worktable, Bain-Marie Pans, Noodle Boilers, Steamer & Espresso Machine!
	# Back worktable flush against South wall (World Z in [15.22, 15.96] -> Local Z in [0.57, 1.31])
	block(0.0, 0.46, 0.94, 10.92, 0.92, 0.74, DARK_STEEL)
	block(0.0, 0.95, 0.93, 10.94, 0.07, 0.76, STEEL)
	# White-tiled kitchen backsplash on South wall (World Z = 15.95 -> Local Z = 1.30)
	block(0.0, 1.75, 1.30, 10.88, 1.54, 0.03, "eef3f5")
	# Overhead commercial stainless exhaust hood above Stalls 1 & 2
	block(-1.6, 2.78, 0.96, 7.20, 0.54, 0.72, STEEL)
	block(-1.6, 2.49, 0.95, 7.26, 0.06, 0.74, DARK_STEEL)

	# Bay 1 Kitchen (-3.2): 4 Gastronorm Hot-Food Pans in Counter + Tall Multi-Tier Rice Steamer
	for g in 4:
		var gx := -3.86 + g * 0.44
		block(gx, 1.05, -0.46, 0.38, 0.04, 0.46, DARK_STEEL)
		var food_c: String = ["c95f24", "4ea244", "efb93c", "a84420"][g]
		block(gx, 1.075, -0.46, 0.33, 0.03, 0.40, food_c)
	# Tall stainless steamer cabinet at (-4.55, Y=0.98..2.28, Local Z=0.92)
	block(-4.55, 1.63, 0.92, 0.96, 1.26, 0.64, STEEL)
	for sy in [1.25, 1.63, 2.01]:
		block(-4.55, sy, 0.59, 0.84, 0.28, 0.03, DARK_STEEL)
		block(-4.20, sy, 0.56, 0.06, 0.12, 0.03, GOLD)

	# Bay 2 Kitchen (0.0): Twin Boiling Soup/Noodle Pots + Stacked White Ceramic Bowls
	for px in [-0.55, 0.15]:
		block(px, 1.16, 0.88, 0.52, 0.36, 0.52, STEEL)
		block(px, 1.35, 0.88, 0.44, 0.03, 0.44, "b84c24")
	for stack_i in 2:
		for bi in 5:
			block(0.82 + stack_i * 0.34, 1.01 + bi * 0.055, 0.88, 0.26, 0.045, 0.26, "f8fafc")

	# Bay 3 Water Bar (+3.2): Commercial Twin-Group Espresso Machine + Ice Dispenser + Cup Stacks
	block(2.85, 1.24, 0.90, 0.92, 0.52, 0.48, CRIMSON)
	block(2.85, 1.46, 0.88, 0.88, 0.08, 0.44, STEEL)
	block(2.65, 1.16, 0.63, 0.16, 0.14, 0.08, DARK_STEEL)
	block(3.05, 1.16, 0.63, 0.16, 0.14, 0.08, DARK_STEEL)
	for ci in 6:
		block(3.68, 1.02 + ci * 0.065, 0.86, 0.18, 0.06, 0.18, "c69863")
		block(3.94, 1.02 + ci * 0.065, 0.86, 0.18, 0.06, 0.18, "f5f7fa")

	# Lower counter collider is Y in [0.0, 1.04] so the Y=1.04..1.56 serving window never blocks dish raycasts!
	# Permanent menu pictograms, steamers and slatted counter fronts.
	for i in 3:
		var x := (i-1)*3.2
		for side in [-1,1]:
			var u = x+side*1.06
			var icons := [
				["0011100","0111110","0011110","0100000","1111111","0111110","0011100"],
				["0101010","0010100","0101010","0000000","1111111","0111110","0011100"],
				["0001000","0011100","1111111","0111110","0111110","0111110","0011100"]
			]
			for row in 7:
				for col in 7:
					if icons[i][row][col]=="1":
						block(u+(col-3)*0.052,2.63+(3-row)*0.054,-1.084,0.053,0.055,0.03,CREAM if row>3 else GOLD)
		for j in 18:
			block(x-1.36+j*0.16,0.52,-1.11,0.125,0.61,0.065,"8a3827" if j%2 else "a0482d")
		for y in [0.19,0.85]:
			block(x,y,-1.157,2.96,0.032,0.03,GOLD)
		for k in 3:
			block(x+0.73,1.1+k*0.12,-0.62,0.44,0.115,0.46,"c17f3c")
			block(x+0.73,1.14+k*0.12,-0.62,0.465,0.035,0.475,"f3bf6f")
		block(x+0.73,1.48,-0.62,0.13,0.048,0.086,DARK_WOOD)
		for j in 4:
			block(x-0.75,1.066+j*0.047,-0.81,0.42,0.039,0.34,CREAM)
		block(x,2.205,-1.04,2.57,0.048,0.17,"fff2ac")
	# Decorative bowl on the upper fascia.
	for j in 4:
		block(0,3.13+j*0.055,-1.056,0.25+j*0.115,0.055,0.025,CREAM)
	for j in [-1,0,1]:
		block(j*0.14,3.445,-1.055,0.05,0.11,0.025,GOLD)
	for j in range(1,9):
		for side in [-1,1]:
			block(side*(0.42+j*0.21),3.29,-1.058,0.125,0.04+(j%3)*0.06,0.033,GOLD)
	finish("ServingLine", Vector3(-12.5, 0.0, 14.65), Vector3(10.96, 1.04, 2.70), Vector3(0.0, 0.0, -0.02))

	# Rear invisible solid barrier behind dishes (Z in [14.22, 15.98], Y in [0.0, 2.90]) prevents jumping through window into kitchen!
	var kitchen_blocker := StaticBody3D.new()
	kitchen_blocker.collision_layer = CampusVoxelWorld.LAYER_STATIC_WORLD
	kitchen_blocker.position = Vector3(-12.5, 1.45, 15.10)
	var kb_cs := CollisionShape3D.new()
	var kb_bs := BoxShape3D.new()
	kb_bs.size = Vector3(10.96, 2.90, 1.76)
	kb_cs.shape = kb_bs
	kitchen_blocker.add_child(kb_cs)
	add_child(kitchen_blocker)

	# Crisp Menu Board Typography & Stall Subtitles (facing North -Z -> rot_y = 180)



	for i in range(GameConfig.CANTEEN_STALLS.size()):
		var stall: Dictionary = GameConfig.CANTEEN_STALLS[i]
		var sx: float = -12.5 + float(stall["offset_x"])
		sign_text(String(stall["stall_title"]), Vector3(sx, 2.63, 13.55), 0.175, "fff7dc")




func _build_sneeze_guard_glass() -> void:
	# Framed upper sneeze-guard glass strictly inset between the 4 pillars (zero pillar/beam overlap!)
	var gmat := McTextures.get_flat_mat(Color(0.80, 0.93, 0.99), 0.0, 0.24)
	var bay_specs: Array = [
		[-15.96, 3.40],
		[-12.50, 2.90],
		[-9.04, 3.40]
	]
	for spec in bay_specs:
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(float(spec[1]), 0.66)
		mi.mesh = qm
		mi.position = Vector3(float(spec[0]), 1.88, 13.74)
		mi.rotation.y = PI # Face North (-Z) toward dining hall
		mi.material_override = gmat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _build_dining_tables() -> void:
	# 4 symmetric 4-seater campus dining sets with wide >= 1.36m aisles & central promenade!
	var table_coords: Array[Vector3] = [
		Vector3(-15.75, 0.0, 8.15),
		Vector3(-15.75, 0.0, 10.95),
		Vector3(-9.25, 0.0, 8.15),
		Vector3(-9.25, 0.0, 10.95)
	]
	for idx in table_coords.size():
		var tpos: Vector3 = table_coords[idx]
		# Central heavy stainless pedestal + floor base plate (no outer legs snagging stools!)
		block(0.0, 0.025, 0.0, 0.72, 0.05, 0.52, DARK_STEEL)
		block(-0.38, 0.39, 0.0, 0.09, 0.70, 0.09, DARK_STEEL)
		block(0.38, 0.39, 0.0, 0.09, 0.70, 0.09, DARK_STEEL)
		block(0.0, 0.16, 0.0, 1.05, 0.06, 0.96, DARK_STEEL) # Under-table seat support frame

		# Warm oak tabletop with cream ABS bumper edge (1.60m x 0.84m, Y in [0.73, 0.80])
		block(0.0, 0.765, 0.0, 1.62, 0.07, 0.86, CREAM)
		block(0.0, 0.772, 0.0, 1.54, 0.062, 0.78, WOOD)

		# Tabletop tissue box & chili/vinegar condiment bottles
		block(-0.12, 0.84, 0.0, 0.18, 0.08, 0.12, "f4f6f8")
		block(-0.12, 0.89, 0.0, 0.08, 0.04, 0.02, "ffffff")
		block(0.10, 0.85, -0.04, 0.06, 0.10, 0.06, CRIMSON)
		block(0.18, 0.85, 0.04, 0.06, 0.10, 0.06, INK)

		# Divided meal tray with rice, greens, roast and chopsticks.
		var tx := -0.48 if idx%2 else 0.48
		block(tx,0.818,-0.05,0.51,0.03,0.43,STEEL)
		block(tx,0.84,-0.05,0.47,0.022,0.39,DARK_STEEL)
		block(tx+0.12,0.872,-0.05,0.19,0.06,0.33,"fff7e4")
		for j in 3:
			for k in 3:
				block(tx-0.16+j*0.06,0.875+0.015*((k+j)%2),-0.14+0.097*k,0.059,0.06,0.09,["599840","d18d37","a74721"][(k+j%2)%3])
		for z in [0.199,0.23]:
			block(tx,0.816,z,0.43,0.026,0.018,DARK_WOOD)
		# 4 Molded Canteen Seats with Low Backrests (2 North, 2 South)
		var seat_c := CRIMSON if idx % 2 == 0 else "d47a28"
		for sx in [-0.44, 0.44]:
			for side in [-1.0, 1.0]:
				block(sx, 0.29, side * 0.56, 0.07, 0.26, 0.07, DARK_STEEL)
				block(sx, 0.44, side * 0.58, 0.42, 0.06, 0.36, seat_c)
				block(sx, 0.56, side * 0.74, 0.40, 0.20, 0.05, seat_c)

		finish("CanteenTable_%d" % idx, tpos, Vector3(1.64, 0.80, 1.52))


func _build_sterilizer_and_soup_station() -> void:
	# Flush against West-North solid wall: X in [-17.98, -17.30], Z in [6.20, 7.72] (clear of West window Z=8..11!)
	# Center at (-17.64, 0.0, 6.96)
	# 1. Tall UV Chopstick & Spoon Sterilizer Cabinet (local z = -0.36)
	block(0.0, 0.92, -0.36, 0.62, 1.84, 0.68, STEEL)
	block(0.30, 1.02, -0.36, 0.04, 1.42, 0.56, INK)
	block(0.315, 1.32, -0.36, 0.02, 0.46, 0.46, "74b9ff") # UV glow window
	block(0.315, 0.68, -0.36, 0.02, 0.46, 0.46, "74b9ff")
	block(0.33, 1.02, -0.14, 0.03, 0.24, 0.03, GOLD)
	# 2. Stainless Free Hot-Soup Counter & Soup Barrel (local z = +0.38)
	block(0.0, 0.44, 0.38, 0.62, 0.88, 0.68, CREAM)
	block(0.0, 0.91, 0.38, 0.66, 0.06, 0.72, STEEL)
	block(0.0, 1.12, 0.38, 0.42, 0.38, 0.42, DARK_STEEL)
	block(0.0, 1.32, 0.38, 0.45, 0.04, 0.45, STEEL)
	finish("SterilizerAndSoup", Vector3(-17.64, 0.0, 6.96), Vector3(0.68, 1.86, 1.52))


func _build_tray_return_station() -> void:
	# Flush against East-South solid wall: X in [-7.74, -7.02], Z in [12.14, 13.22] (clear of East window Z=8..12 & counter Z=13.28!)
	# Center at (-7.38, 0.0, 12.68)
	for pz in [-0.48, 0.48]:
		for px in [-0.28, 0.28]:
			block(px, 0.82, pz, 0.06, 1.64, 0.06, DARK_STEEL)
	for sy in [0.58, 1.06, 1.54]:
		block(0.0, sy, 0.0, 0.62, 0.04, 1.02, STEEL)
		# Stacked returned dining trays on racks
		block(0.0, sy + 0.05, -0.20, 0.46, 0.06, 0.34, "dfe6ed")
		block(0.0, sy + 0.04, 0.22, 0.46, 0.04, 0.34, CRIMSON)
	# Twin sorting waste bins underneath
	block(-0.04, 0.26, -0.24, 0.48, 0.50, 0.40, "2e7d5b")
	block(-0.04, 0.26, 0.24, 0.48, 0.50, 0.40, INK)
	finish("TrayReturn", Vector3(-7.38, 0.0, 12.68), Vector3(0.72, 1.70, 1.08))


func _build_handwash_station() -> void:
	# Flush against East-North solid wall: X in [-7.68, -7.02], Z in [6.22, 7.66] (clear of East window Z=8..12!)
	# Center at (-7.35, 0.0, 6.94)
	block(0.0, 0.42, 0.0, 0.60, 0.84, 1.38, CREAM)
	block(0.0, 0.87, 0.0, 0.64, 0.07, 1.42, STEEL)
	for fz in [-0.36, 0.36]:
		block(-0.04, 0.91, fz, 0.38, 0.03, 0.46, INK) # Recessed basin
		block(0.20, 1.02, fz, 0.05, 0.20, 0.05, STEEL) # Faucet neck
		block(0.12, 1.10, fz, 0.16, 0.04, 0.05, STEEL) # Faucet spout
	block(0.20, 0.98, 0.0, 0.08, 0.14, 0.08, "55efc4") # Hand soap dispenser
	# Framed wall mirror flush on East wall (local x = +0.29)
	block(0.29, 1.56, 0.0, 0.04, 0.84, 1.24, DARK_WOOD)
	block(0.27, 1.56, 0.0, 0.02, 0.74, 1.14, "bfe6f7")
	finish("HandwashSink", Vector3(-7.35, 0.0, 6.94), Vector3(0.66, 1.05, 1.44))


func _build_ceiling_and_cornice() -> void:
	# Strictly inside X in [-17.96, -7.04], Z in [6.04, 15.96], Y in [3.38, 3.96] (above Y=3.0 doorway & windows!)
	block(-12.5, 3.66, 6.10, 10.90, 0.38, 0.12, CRIMSON)
	block(-12.5, 3.45, 6.10, 10.90, 0.05, 0.13, GOLD)
	block(-12.5, 3.66, 15.90, 10.90, 0.38, 0.12, CRIMSON)
	block(-17.90, 3.66, 11.0, 0.12, 0.38, 9.72, CRIMSON)
	block(-7.10, 3.66, 11.0, 0.12, 0.38, 9.72, CRIMSON)

	# Warm Ceiling Light Fixtures over Dining Hall & Serving Line
	for lx in [-15.75, -12.50, -9.25]:
		for lz in [7.8, 11.0, 13.9]:
			block(lx, 3.88, lz, 2.10, 0.12, 0.34, DARK_STEEL)
			block(lx, 3.80, lz, 1.98, 0.05, 0.28, "fff7e0")
	finish("CanteenCeilingTrim", Vector3.ZERO)
