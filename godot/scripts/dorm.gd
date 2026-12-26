extends "res://scripts/interior_fixture.gd"

# Batched interior fixtures for Building 2: 【学生宿舍】
# Interior clear air bounds: X in [-4.0, +4.0] (center 0.0), Y in [0.0, 4.0], Z in [6.0, 14.0]
# Doorway: X in [-1.0, +1.0], Y in [0.0, 3.0] at Z = 6.0
# Windows: North Z=6 (X=-3..-2, +2..+3), West X=-4 (Z=9..12, Y=1..3), East X=+4 (Z=9..12, Y=1..3)
# Every single fixture sits flush to walls (zero dead gaps), clears all windows, and has a solid StaticBody3D collider!

const OAK := "c98e56"
const LIGHT_OAK := "dfad78"
const DARK_OAK := "7d5029"
const ZJU_BLUE := "1b498c"
const GOLD := "f2c14e"
const CREAM := "f7f3ea"
const WHITE := "f8fafc"
const STEEL := "c5ced6"
const INK := "222a33"

func _ready() -> void:
	name = "ZjuDormInterior"

	_build_single_bed_visual()
	_build_nightstand()
	_build_study_desk_and_hutch()
	_build_desk_chair()
	_build_double_wardrobe()
	_build_washstand_and_water_dispenser()
	_build_wall_ac_rug_and_trim()
	# Keep the bed interaction volume exposed below the canopy.
	barrier("Curtain",Vector3(-2.65,1.62,13.58),Vector3(0.22,2.12,0.56))
	barrier("Canopy",Vector3(-3.28,2.57,12.86),Vector3(1.41,0.32,2.14))
	barrier("BedPost",Vector3(-2.64,1.54,11.85),Vector3(0.07,2.24,0.07))
	for side in [-1,1]:
		barrier("WindowCurtain",Vector3(side*3.84,1.94,10.5),Vector3(0.31,2.46,3.57),CAMERA_LAYER)
	bake_room()


func _build_single_bed_visual() -> void:
	# Flush into South-West corner: X in [-3.96, -2.60] (center -3.28, w=1.36), Z in [11.78, 13.96] (center 12.87, d=2.18)
	# Note: Solid interactable + StaticBody3D hotspot is registered in campus_voxel_world.gd at exact same (-3.28, 0, 12.87)!
	# 4 heavy oak corner posts & side rails + under-bed storage drawers
	for lx in [-0.61, 0.61]:
		block(lx, 0.21, -1.02, 0.12, 0.42, 0.12, DARK_OAK)
		block(lx, 0.52, 1.02, 0.12, 1.04, 0.12, DARK_OAK)
	block(0.0, 0.28, 0.0, 1.34, 0.20, 2.14, OAK)
	# Under-bed pull-out drawers on East exposed side (+x)
	for dz in [-0.48, 0.36]:
		block(0.675, 0.16, dz, 0.03, 0.22, 0.74, LIGHT_OAK)
		block(0.695, 0.18, dz, 0.02, 0.03, 0.16, STEEL)
	# Slatted oak headboard against solid South wall (local z = +1.02) & low footboard (local z = -1.03)
	block(0.0, 0.74, 1.02, 1.34, 0.56, 0.09, OAK)
	block(0.0, 1.03, 1.02, 1.38, 0.06, 0.12, DARK_OAK)
	block(0.0, 0.44, -1.03, 1.34, 0.18, 0.08, OAK)
	# Crisp white mattress, plump pillow & folded ZJU Blue duvet with gold stripe!
	block(0.0, 0.45, -0.02, 1.26, 0.16, 2.00, WHITE)
	block(0.0, 0.58, 0.70, 0.82, 0.12, 0.40, "ffffff") # Pillow
	block(0.0, 0.55, 0.34, 1.28, 0.06, 0.24, "eef4fb") # Turned-down white top sheet
	block(0.0, 0.50, -0.32, 1.30, 0.17, 1.30, ZJU_BLUE) # ZJU Blue quilt
	block(0.0, 0.59, -0.82, 1.31, 0.02, 0.08, GOLD)
	finish("DormBedVisual", Vector3(-3.28, 0.0, 12.87))


func _build_nightstand() -> void:
	# Flush against South wall right next to bed: center (-2.22, 0.0, 13.68), w=0.62, d=0.52 -> X in [-2.53, -1.91], Z in [13.42, 13.94]
	block(0.0, 0.29, 0.0, 0.60, 0.58, 0.50, OAK)
	block(0.0, 0.59, 0.0, 0.64, 0.04, 0.54, DARK_OAK)
	for dy in [0.17, 0.41]:
		block(0.0, dy, -0.255, 0.52, 0.19, 0.03, LIGHT_OAK)
		block(0.0, dy, -0.275, 0.10, 0.025, 0.02, GOLD)
	# Digital bedside alarm clock + warm shaded reading lamp
	block(0.14, 0.64, -0.06, 0.16, 0.08, 0.08, INK)
	block(0.14, 0.64, -0.105, 0.13, 0.05, 0.015, "55efc4")
	block(-0.14, 0.63, 0.04, 0.14, 0.04, 0.14, DARK_OAK)
	block(-0.14, 0.73, 0.04, 0.04, 0.18, 0.04, STEEL)
	block(-0.14, 0.87, 0.04, 0.22, 0.16, 0.22, "fff0c7")
	finish("Nightstand", Vector3(-2.22, 0.0, 13.68), Vector3(0.64, 0.96, 0.54))


func _build_study_desk_and_hutch() -> void:
	# Flush into South-East corner: center (2.66, 0.0, 13.56), w=2.56, d=0.78 -> X in [1.38, 3.94], Z in [13.17, 13.95]
	# Completely South of East window Z in [9.0, 12.0] so zero window blockage!
	# Left panel leg, right 3-drawer cabinet & back modesty panel
	block(-1.22, 0.37, 0.0, 0.08, 0.74, 0.74, DARK_OAK)
	block(0.92, 0.37, 0.0, 0.68, 0.74, 0.74, OAK)
	for dy in [0.16, 0.38, 0.60]:
		block(0.92, dy, -0.375, 0.58, 0.18, 0.03, LIGHT_OAK)
		block(0.92, dy, -0.395, 0.14, 0.025, 0.02, STEEL)
	block(-0.15, 0.42, 0.35, 2.10, 0.64, 0.04, OAK)
	# Desktop slab (Y in [0.74, 0.80])
	block(0.0, 0.77, 0.0, 2.56, 0.06, 0.78, LIGHT_OAK)
	block(0.0, 0.77, -0.395, 2.56, 0.06, 0.02, DARK_OAK)

	# PC Tower under desk left side
	block(-0.92, 0.23, 0.06, 0.24, 0.46, 0.48, INK)
	block(-0.92, 0.25, -0.185, 0.03, 0.36, 0.02, "38d9ff")

	# Overhead Bookshelf Hutch flush against South wall (local z in [0.06, 0.38], Y in [0.80, 2.12])
	for sx in [-1.22, 0.04, 1.22]:
		block(sx, 1.46, 0.22, 0.06, 1.32, 0.32, OAK)
	block(0.0, 1.44, 0.22, 2.50, 0.05, 0.32, DARK_OAK)
	block(0.0, 2.10, 0.22, 2.54, 0.06, 0.34, DARK_OAK)
	block(0.0, 1.46, 0.37, 2.48, 1.30, 0.03, CREAM)

	# Colorful Textbooks on Hutch Shelf + Potted Cactus + Desk Trophy
	var book_palette: Array[String] = ["c0392b", "2980b9", "27ae60", "f39c12", "8e44ad", "16a085", "d35400"]
	for bi in 11:
		var bx := -1.10 + bi * 0.095
		var bh := 0.24 + (bi % 3) * 0.035
		block(bx, 1.47 + bh * 0.5, 0.21, 0.075, bh, 0.22, book_palette[bi % book_palette.size()])
		block(bx, 1.47 + bh * 0.55, 0.095, 0.065, 0.05, 0.015, WHITE)
	# Small potted cactus on right hutch shelf
	block(0.45, 1.53, 0.20, 0.14, 0.12, 0.14, "c96a3b")
	block(0.45, 1.66, 0.20, 0.08, 0.16, 0.08, "2ecc71")
	block(0.85, 1.56, 0.21, 0.28, 0.18, 0.22, ZJU_BLUE) # Reference box file

	# Widescreen Monitor, Mechanical Keyboard, Mousepad & Articulated Desk Lamp on Desktop
	block(-0.26, 0.89, 0.18, 0.14, 0.18, 0.10, INK)
	block(-0.26, 1.09, 0.16, 0.78, 0.44, 0.05, INK)
	block(-0.26, 1.09, 0.13, 0.72, 0.38, 0.015, "1c3d5a")
	block(-0.34, 1.15, 0.12, 0.42, 0.04, 0.01, "6be6c1") # Code lines on monitor!
	block(-0.38, 1.07, 0.12, 0.34, 0.04, 0.01, GOLD)
	block(-0.26, 0.815, -0.10, 0.46, 0.03, 0.16, INK) # Keyboard
	block(-0.26, 0.832, -0.10, 0.42, 0.015, 0.12, "dfe6ed")
	block(0.14, 0.805, -0.10, 0.24, 0.01, 0.22, "2c3540") # Mousepad
	block(0.14, 0.82, -0.10, 0.07, 0.03, 0.11, WHITE) # Mouse
	# Warm Study Lamp & Coffee Mug
	block(-0.96, 0.82, 0.10, 0.16, 0.04, 0.16, INK)
	block(-0.96, 1.00, 0.12, 0.04, 0.34, 0.04, STEEL)
	block(-0.86, 1.17, 0.06, 0.22, 0.07, 0.14, "ffeaa7")
	block(0.66, 0.85, -0.08, 0.10, 0.11, 0.10, WHITE)

	finish("StudyDesk", Vector3(2.66, 0.0, 13.56), Vector3(2.58, 2.14, 0.80))


func _build_desk_chair() -> void:
	# Tucked neatly at (2.40, 0.0, 12.66) facing South (+Z) into desk kneehole, with solid collider!
	block(0.0, 0.04, 0.0, 0.52, 0.04, 0.08, INK)
	block(0.0, 0.04, 0.0, 0.08, 0.04, 0.52, INK)
	block(0.0, 0.24, 0.0, 0.08, 0.38, 0.08, STEEL)
	block(0.0, 0.45, 0.0, 0.52, 0.07, 0.50, ZJU_BLUE)
	block(0.0, 0.72, -0.23, 0.48, 0.48, 0.07, ZJU_BLUE) # Backrest on North side (-z) so chair faces South desk!
	for ax in [-0.26, 0.26]:
		block(ax, 0.58, -0.04, 0.05, 0.20, 0.05, INK)
		block(ax, 0.68, -0.04, 0.06, 0.04, 0.28, INK)
	finish("DeskChair", Vector3(2.40, 0.0, 12.66), Vector3(0.58, 0.96, 0.58))


func _build_double_wardrobe() -> void:
	# Flush against East-North solid wall: center (3.60, 0.0, 7.50), d(X)=0.72, w(Z)=2.52 -> X in [3.24, 3.96], Z in [6.24, 8.76]
	# Clears North window X in [2.0, 3.0] and East window Z in [9.0, 12.0]!
	block(0.0, 1.18, 0.0, 0.72, 2.36, 2.52, OAK)
	block(0.0, 2.38, 0.0, 0.76, 0.06, 2.56, DARK_OAK)
	block(0.0, 0.05, 0.0, 0.74, 0.10, 2.54, DARK_OAK)

	# 4 Tall Wardrobe Doors facing West (-x) toward room + Silver Handles + Bottom Drawers
	for di in 4:
		var dz := -0.92 + di * 0.613
		block(-0.365, 1.38, dz, 0.03, 1.76, 0.56, LIGHT_OAK)
		var handle_z := dz + (0.20 if di % 2 == 0 else -0.20)
		block(-0.39, 1.32, handle_z, 0.025, 0.28, 0.025, STEEL)
	for bw in [-0.62, 0.62]:
		block(-0.365, 0.28, bw, 0.03, 0.34, 1.18, LIGHT_OAK)
		block(-0.39, 0.30, bw, 0.025, 0.03, 0.22, STEEL)

	# Rolling Navy Suitcase & Kraft Storage Box neatly stowed atop the wardrobe!
	block(-0.02, 2.53, -0.56, 0.54, 0.24, 0.82, ZJU_BLUE)
	block(-0.30, 2.53, -0.56, 0.03, 0.06, 0.24, STEEL)
	block(0.02, 2.56, 0.58, 0.50, 0.30, 0.68, "c29562")
	block(0.02, 2.71, 0.58, 0.53, 0.04, 0.71, "d6ab78")

	finish("DormWardrobe", Vector3(3.60, 0.0, 7.50), Vector3(0.76, 2.72, 2.56))


func _build_washstand_and_water_dispenser() -> void:
	# Flush against West-North solid wall: center (-3.64, 0.0, 7.50), d(X)=0.64, w(Z)=2.50 -> X in [-3.96, -3.32], Z in [6.25, 8.75]
	# Clears North window X in [-3.0, -2.0] and West window Z in [9.0, 12.0]!
	# 1. Ceramic Dorm Washstand Vanity (local z in [-1.22, +0.46] -> center -0.38, width 1.68)
	block(0.0, 0.43, -0.38, 0.62, 0.86, 1.68, OAK)
	for dz in [-0.78, 0.02]:
		block(0.315, 0.42, dz, 0.03, 0.70, 0.74, LIGHT_OAK)
		block(0.335, 0.46, dz, 0.02, 0.16, 0.025, STEEL)
	block(0.02, 0.88, -0.38, 0.66, 0.06, 1.72, WHITE) # White ceramic counter
	block(0.04, 0.915, -0.38, 0.42, 0.03, 0.76, "dce6ef") # Basin recess
	block(-0.18, 1.00, -0.38, 0.05, 0.18, 0.05, STEEL) # Faucet
	block(-0.10, 1.07, -0.38, 0.16, 0.04, 0.05, STEEL)
	# Toothbrush cups & soap bottle
	block(-0.12, 0.96, -0.92, 0.09, 0.11, 0.09, "55efc4")
	block(-0.12, 0.96, 0.16, 0.09, 0.11, 0.09, "74b9ff")
	# Wood-framed Wall Mirror flush on West wall (local x = -0.30, Y in [1.14, 2.04])
	block(-0.30, 1.59, -0.38, 0.04, 0.90, 1.48, DARK_OAK)
	block(-0.275, 1.59, -0.38, 0.02, 0.80, 1.38, "c7eafc")

	# 2. Standing Campus Bottled Water Dispenser (local z = +0.92)
	block(0.0, 0.48, 0.92, 0.46, 0.96, 0.46, WHITE)
	block(0.235, 0.68, 0.92, 0.02, 0.24, 0.30, INK) # Tap recess
	block(0.235, 0.76, 0.86, 0.03, 0.05, 0.04, "e74c3c") # Hot tap
	block(0.235, 0.76, 0.98, 0.03, 0.05, 0.04, "3498db") # Cold tap
	# Inverted 18.9L Blue Water Barrel on top!
	block(0.0, 1.02, 0.92, 0.22, 0.12, 0.22, "38ada9")
	block(0.0, 1.28, 0.92, 0.38, 0.42, 0.38, "48dbfb")

	finish("WashAndWater", Vector3(-3.64, 0.0, 7.50), Vector3(0.68, 1.55, 2.52))


func _build_wall_ac_rug_and_trim() -> void:
	# 1. Wall-Mounted Split Air Conditioner high on solid South wall (X = -0.45, Y = 3.26, Z = 13.80)
	block(-0.45, 3.26, 13.82, 1.36, 0.34, 0.28, WHITE)
	block(-0.45, 3.13, 13.70, 1.30, 0.05, 0.06, STEEL) # Air louver
	block(0.08, 3.26, 13.675, 0.12, 0.06, 0.015, "55efc4") # 26C green LED

	# 2. Cork Campus Timetable & ZJU Pennant on South wall (X = -0.45, Y = 1.88, Z = 13.94)
	block(-0.45, 1.88, 13.95, 1.24, 0.82, 0.04, DARK_OAK)
	block(-0.45, 1.88, 13.93, 1.14, 0.72, 0.02, "d2a679")
	block(-0.74, 2.02, 13.915, 0.34, 0.26, 0.01, "fff3b0")
	block(-0.32, 1.98, 13.915, 0.38, 0.32, 0.01, WHITE)
	block(0.02, 1.74, 13.915, 0.24, 0.22, 0.01, "a3e4d7")

	# 3. Cozy Low-Profile Woven Dorm Floor Rug in center room (Y = 0.008, h = 0.016 — zero trip hazard!)
	block(0.0, 0.008, 9.95, 2.46, 0.016, 2.36, ZJU_BLUE)
	block(0.0, 0.010, 9.95, 2.26, 0.016, 2.16, "eae4d7")
	block(0.0, 0.012, 9.95, 1.86, 0.016, 1.76, "27599c")

	# 4. Warm Wood & ZJU Blue Ceiling Cornice strictly at Y in [3.52, 3.96] (above Y=3.0 doorway & windows)
	block(0.0, 3.74, 6.08, 7.88, 0.34, 0.10, ZJU_BLUE)
	block(0.0, 3.55, 6.08, 7.88, 0.05, 0.11, GOLD)
	block(0.0, 3.74, 13.92, 7.88, 0.34, 0.10, ZJU_BLUE)
	block(-3.92, 3.74, 10.0, 0.10, 0.34, 7.72, ZJU_BLUE)
	block(3.92, 3.74, 10.0, 0.10, 0.34, 7.72, ZJU_BLUE)

	# Warm Dorm Ceiling Dome Lights (centered symmetrically at X=0.0, Z=8.5 and 11.5 matching ceiling glow_lamp!)
	for lz in [8.5, 11.5]:
		block(0.0, 3.93, lz, 2.12, 0.10, 1.12, OAK)
		block(0.0, 3.87, lz, 1.94, 0.04, 0.94, "fff7df")

	# Window curtains, pleated bed canopy and fabric bindings.
	for side in [-1,1]:
		block(side*3.85,3.16,10.5,0.1,0.08,3.8,DARK_OAK)
		for end in [-1,1]:
			for j in 6:
				block(side*(3.82+0.055*(j%2)),1.94,10.5+end*(1.23+j*0.1),0.11,2.38,0.105,"476787" if j%2 else "6b91ab")
			block(side*3.75,1.54,10.5+end*1.48,0.14,0.11,0.62,GOLD)
	for z in [11.85,13.87]:
		for x in [-3.91,-2.64]:
			block(x,1.64,z,0.046,2.14,0.046,DARK_OAK)
		block(-3.275,2.7,z,1.34,0.065,0.06,OAK)
	block(-2.64,2.7,12.86,0.055,0.055,2.1,OAK)
	for n in 18:
		block(-2.65,2.54,11.9+n*0.111,0.065,0.27+0.045*(n%2),0.112,"395c83" if n%2 else "50789b")
	for n in 12:
		block(-3.89+n*0.111,2.57,11.84,0.112,0.25,0.08,"315578" if n%2 else "567e9c")
	for j in 5:
		block(-2.65+0.04*(j%2),1.53,13.36+j*0.11,0.09,1.96,0.115,"4e6f92" if j%2 else "365575")
	block(-2.62,1.3,13.58,0.15,0.1,0.55,GOLD)
	for j in 7:
		block(-3.28,0.589,12.18+0.13*j,1.26,0.009,0.014,"6893bf")
		block(-3.79+j*0.17,0.594,12.55,0.016,0.01,1.04,"7698be")
	for x in [-2.24,-2.03]:
		block(x,0.033,12.03,0.16,0.06,0.34,"253549")
		block(x,0.092,12.1,0.17,0.062,0.12,"7cb5d0")
	# Framed landscape of the lake, pagoda, mountains and reflected sunset.
	block(2.62,2.82,13.92,2.26,1.17,0.08,DARK_OAK)
	block(2.62,2.82,13.864,2.16,1.07,0.04,CREAM)
	block(2.62,2.82,13.836,2,0.94,0.025,"f8c28c")
	block(2.1,3.06,13.81,0.23,0.23,0.04,"ffedb0")
	for n in 25:
		var h := 0.16+0.056*roundf(2+sin(n*0.64)+cos(n*0.33))
		block(1.66+n*0.08,2.58+h/2,13.778,0.081,h,0.025,"557977")
	block(2.62,2.48,13.76,2,0.26,0.035,"80adb2")
	for j in 3:
		block(3.08,2.87+j*0.115,13.75,0.13,0.12,0.04,DARK_OAK)
		block(3.08,2.93+j*0.115,13.72,0.33-j*0.06,0.046,0.04,INK)
		block(2.12,2.4+j*0.08,13.72,0.34-j*0.06,0.025,0.03,"fbd19c")
	# Pin board, timetable and small photos.
	for j in 6:
		for k in 4:
			block(-0.47+0.055*j,1.87+0.068*k,13.9,0.045,0.046,0.012,[ZJU_BLUE,"81bfb5","eaa156","a4c1d8"][(j+k)%4])
	for n in 5:
		var x := -1.58+n*0.33
		var y := 2.74+absf(n-2)*0.06
		block(x,y+0.18,13.79,0.34,0.026,0.03,DARK_OAK)
		block(x,y,13.78,0.265,0.33,0.045,WHITE)
		block(x,y+0.022,13.75,0.22,0.219,0.02,["5d8f9d","e7a16a","72906a","8894af","d67857"][n])
		block(x,y+0.162,13.72,0.043,0.085,0.05,OAK)
		block(x,y-0.03,13.72,0.125,0.095,0.03,"ffdfb3")
	for j in 3:
		for n in 11:
			block(2.21+n*0.038,0.844,13.414+j*0.045,0.03,0.012,0.032,"526676")
	block(-0.25,0.97,13.95,3.03,0.09,0.09,OAK)
	for n in 16:
		block(-1.72+0.19*n,0.5,13.96,0.182,0.89,0.07,"b4875e" if n%2 else "b98e66")
	# Trailing pothos on the end of the bookcase.
	block(1.63,2.22,13.72,0.29,0.18,0.28,"ac5c36")
	block(1.63,2.32,13.72,0.32,0.052,0.32,"d48253")
	for j in 9:
		var h := 2.33+0.095*(j%3)
		block(1.57+0.18*cos(j*2.4),h,13.61+0.11*sin(j*2.4),0.16,0.14,0.16,["386347","69934b","97b553"][j%3])
	for n in 7:
		block(1.34+0.055*(n%2),2.28-0.093*n,13.52,0.114,0.117,0.14,"497840" if n%2 else "839e49")
	finish("DormDecorAndTrim", Vector3.ZERO)
