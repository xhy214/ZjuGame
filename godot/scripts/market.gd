extends Node3D

# Group product boxes by fixture to keep the store at one draw per display.
# Interior clear air bounds: X in [7.0, 18.0] (center 12.5), Y in [0.0, 4.0], Z in [6.0, 16.0]
# Doorway: X in [11.0, 14.0], Y in [0.0, 3.0] at Z = 6.0

const GREEN := "087562"
const PINE := "064f48"
const WHITE := "fff6e2"
const GOLD := "ffc747"
const INK := "253841"
const WOOD := "ba7947"
const STEEL := "c6d0d6"
const COLORS := ["e6533e", "efab26", "62ae56", "448acc", "f47542", "af5a9c", "247773", "d64b56"]

var cube := BoxMesh.new()
var shapes: Array[Transform3D] = []
var colors: Array[Color] = []


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.79
	cube.material = mat
	name = "QizhenMarket"

	checkout()
	# Outer walkways are 1.12m wide (X=7.0..8.12 and 16.88..18.0) so the 0.68m player never wedges!
	for x in [9.40, 15.60]:
		grocery(x, 10.72, "休闲零食" if x < 12.0 else "日用百货", 0 if x < 12.0 else 1)
		grocery(x, 13.08, "早餐麦片" if x < 12.0 else "学习文具", 2 if x < 12.0 else 3)
	fridges()
	produce()
	baskets()
	hot_food_bar()
	lighting()


func block(x: float, y: float, z: float, w: float, h: float, d: float, tint: String) -> void:
	shapes.append(Transform3D(Basis.from_scale(Vector3(w, h, d)), Vector3(x, y, z)))
	colors.append(Color(tint))


func finish(title: String, pos: Vector3, size := Vector3.ZERO, offset_z := 0.0) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = cube
	batch.instance_count = shapes.size()
	for i in shapes.size():
		batch.set_instance_transform(i, shapes[i])
		batch.set_instance_color(i, colors[i])
	shapes.clear()
	colors.clear()

	var fixture := MultiMeshInstance3D.new()
	fixture.name = title
	fixture.position = pos
	fixture.multimesh = batch
	fixture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	add_child(fixture)

	if size != Vector3.ZERO:
		var body := StaticBody3D.new()
		body.collision_layer = CampusVoxelWorld.LAYER_STATIC_WORLD
		fixture.add_child(body)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.position = Vector3(0.0, size.y * 0.5, offset_z)
		body.add_child(cs)


func checkout() -> void:
	# Centered at (12.5, 0, 7.78), depth 0.84 -> Z in [7.36, 8.20] (leaves 0.68m behind counter for Cashier NPC!)
	block(0.0, 0.48, 0.0, 2.94, 0.96, 0.78, WHITE)
	block(0.0, 0.50, -0.405, 2.86, 0.72, 0.03, GREEN)
	block(0.0, 0.84, -0.425, 2.88, 0.045, 0.02, GOLD)
	block(0.0, 0.07, 0.0, 2.98, 0.14, 0.82, PINE)
	block(0.0, 1.00, 0.0, 3.04, 0.11, 0.86, "d9b187")
	block(0.84, 1.065, 0.0, 1.04, 0.03, 0.64, INK)
	# Register, customer display, card reader and flatbed laser scanner
	block(-0.88, 1.10, 0.0, 0.48, 0.09, 0.34, INK)
	block(-0.88, 1.25, 0.0, 0.10, 0.32, 0.12, INK)
	block(-0.88, 1.46, 0.0, 0.60, 0.38, 0.10, INK)
	block(-0.88, 1.46, -0.056, 0.53, 0.31, 0.02, PINE)
	block(-0.41, 1.10, -0.22, 0.23, 0.10, 0.28, INK)
	block(-0.41, 1.16, -0.16, 0.18, 0.015, 0.10, "59dbc2")
	for i in 3:
		for j in 3:
			block(-0.47 + i * 0.06, 1.16, -0.24 - j * 0.041, 0.044, 0.02, 0.028, GOLD if i == 2 else WHITE)
	block(0.82, 1.095, 0.0, 0.42, 0.04, 0.34, "51616e")
	block(0.82, 1.12, 0.0, 0.36, 0.01, 0.02, "f4453c")
	# Impulse-buy mint/gum rack on front corner of checkout
	for r in 2:
		for c in 3:
			block(0.18 + c * 0.11, 1.10 + r * 0.09, -0.26, 0.08, 0.07, 0.08, COLORS[(r * 3 + c) % COLORS.size()])
	finish("Checkout", Vector3(12.5, 0.0, 7.78))




func grocery(x: float, z: float, title: String, kind: int) -> void:
	# Strictly non-overlapping sub-boxes (zero coplanar Z-fighting!)
	# Total width = 2.56m (X in [-1.28, +1.28]), depth = 0.88m (Z in [-0.44, +0.44])
	var tint: String = [GREEN, "29597d", "b04d2c", "604986"][kind]
	# Base plinth: Y in [0.0, 0.20]
	block(0.0, 0.10, 0.0, 2.54, 0.20, 0.86, tint)
	# Side upright panels: X in [+-1.21, +-1.27], Y in [0.20, 1.86] (strictly below top canopy Y=1.86!)
	for side in [-1.0, 1.0]:
		block(side * 1.24, 1.03, 0.0, 0.06, 1.66, 0.82, WHITE)
	# Center spine backplate: X in [-1.21, +1.21], Y in [0.20, 1.86], Z in [-0.04, +0.04]
	block(0.0, 1.03, 0.0, 2.42, 1.66, 0.08, "dad9ce")

	for row in 4:
		var y := 0.22 + row * 0.41
		# Two separate front/back shelf decks so they don't pierce the center spine or side uprights!
		for side in [-1.0, 1.0]:
			block(0.0, y, side * 0.225, 2.41, 0.045, 0.37, WHITE)
			block(0.0, y, side * 0.425, 2.41, 0.062, 0.03, tint)
			for col in 10:
				var dx := (col - 4.5) * 0.228
				var c: String = COLORS[(kind * 3 + row * 2 + floori(col / 3.0)) % COLORS.size()]
				var h := 0.22 + 0.036 * ((row + kind + floori(col / 3.0)) % 4)
				var bottle := kind == 1 or (row == 0 and kind == 2)
				block(dx, y + 0.025 + h * 0.5, side * 0.23, 0.168, h, 0.175, c)
				block(dx, y + 0.025 + h * 0.56, side * 0.324, 0.138, 0.072, 0.012, WHITE)
				if col%3!=0:
					block(dx,y+0.028+h*0.56,side*0.336,0.079,0.033,0.012,tint)
				if kind == 3:
					block(dx,y+0.06,side*0.332,0.14,0.017,0.01,GOLD)
				if bottle:
					block(dx, y + h + 0.048, side * 0.23, 0.098, 0.05, 0.098, WHITE)
				elif kind == 0:
					block(dx, y + h + 0.032, side * 0.23, 0.172, 0.024, 0.096, GOLD)
				if col % 3 == 1:
					block(dx, y, side * 0.446, 0.176, 0.054, 0.01, GOLD)

	# Shallow end displays face the central aisle.
	var face := 1.0 if x<12.5 else -1.0
	block(face*1.281,1.08,0,0.022,1.5,0.74,tint)
	for r in 3:
		var shelf_y := 0.44+r*0.45
		block(face*1.32,shelf_y,0,0.14,0.052,0.74,"dfbf86")
		for k in 3:
			var dz := (k-1)*0.218
			block(face*1.335,shelf_y+0.18,dz,0.078,0.28,0.173,COLORS[(r*2+kind)%8])
			block(face*1.38,shelf_y+0.21,dz,0.017,0.088,0.137,WHITE)
			block(face*1.38,shelf_y+0.31,dz,0.022,0.021,0.163,GOLD)
	# Top canopy header: Y in [1.86, 2.16], X in [-1.28, +1.28] + top cap Y in [2.16, 2.20]
	block(0.0, 2.01, 0.0, 2.56, 0.30, 0.88, tint)
	block(0.0, 2.18, 0.0, 2.58, 0.04, 0.90, WHITE)
	finish(title, Vector3(x, 0.0, z), Vector3(2.58, 2.20, 0.90))


func fridges() -> void:
	# 3 True Recessed Display Chillers flush against South wall Z = 16.0!
	# Centered at Z = 15.46, depth = 1.00m -> World Z in [14.96, 15.96] (zero floating shelves, zero South wall clip!)
	var gmat := McTextures.get_flat_mat(Color(0.82, 0.95, 1.0), 0.0, 0.18)
	for i in 3:
		var cx := 9.45 + i * 3.05
		var title: String = ["鲜奶酸奶", "冷藏饮品", "果汁茶饮"][i]
		# Outer insulated shell: back wall (+0.46), bottom compressor (Y=0.14), top canopy (Y=2.66), left/right side walls!
		block(0.0, 1.42, 0.46, 2.94, 2.84, 0.08, INK) # Back outer wall
		block(0.0, 1.38, 0.40, 2.78, 2.16, 0.04, "cfeef2") # Illuminated cool interior backplate
		block(0.0, 0.14, 0.0, 2.94, 0.28, 0.98, INK) # Lower compressor base
		block(0.0, 0.10, -0.495, 2.76, 0.12, 0.02, "3b4d59") # Vent grille
		for side in [-1.0, 1.0]:
			block(side * 1.43, 1.42, 0.0, 0.08, 2.84, 0.98, INK) # Full-depth side walls enclosing all shelves!
			block(side * 1.38, 1.38, 0.0, 0.02, 2.16, 0.84, WHITE)
		block(0.0, 2.66, -0.01, 2.94, 0.36, 1.00, GREEN) # Top header canopy
		block(0.0, 2.49, -0.515, 2.94, 0.035, 0.02, GOLD)
		block(0.0, 2.44, -0.10, 2.76, 0.05, 0.68, "e6ffff") # Interior ceiling LED strip

		# 5 Recessed Shelves & Chilled Bottles/Cartons strictly INSIDE Z in [-0.34, +0.34]
		for row in 5:
			var y := 0.32 + row * 0.415
			block(0.0, y, 0.02, 2.76, 0.038, 0.68, WHITE)
			block(0.0, y + 0.02, -0.325, 2.76, 0.04, 0.02, "8cb8bf") # Front shelf price rail
			for j in 13:
				var dx := (j - 6.0) * 0.202
				var c: String = COLORS[(row + floori(j / 3.0) + i * 3) % COLORS.size()]
				for depth_row in [-0.14, 0.14]:
					block(dx, y + 0.16, depth_row, 0.135, 0.27, 0.135, WHITE if i == 0 else c)
					block(dx, y + 0.17, depth_row, 0.141, 0.10, 0.141, c if i == 0 else WHITE)
					block(dx, y + 0.32, depth_row, 0.076, 0.055, 0.076, c)

		# 3 Glass-Door Frame Mullions & Silver Vertical Handles at front plane (local z = -0.47)
		for j in 4:
			block(-1.395 + j * 0.93, 1.38, -0.47, 0.055, 2.18, 0.05, INK)
			if j < 3:
				block(-1.28 + j * 0.93, 1.32, -0.515, 0.04, 0.48, 0.05, STEEL)

		finish(title, Vector3(cx, 0.0, 15.46), Vector3(2.96, 2.84, 1.02))

		# 3 Separate Chiller Door Glass Panes tucked strictly between the 4 mullions (zero mullion intersection!)
		for door_i in 3:
			var door_x := cx + (-0.93 + door_i * 0.93)
			var gmi := MeshInstance3D.new()
			var gbm := QuadMesh.new()
			gbm.size = Vector2(0.86, 2.08)
			gmi.mesh = gbm
			gmi.position = Vector3(door_x, 1.38, 14.985)
			gmi.rotation.y = PI # Face North (-Z) into shopping aisle
			gmi.material_override = gmat
			gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(gmi)


func produce() -> void:
	# Centered at (16.36, 0.0, 7.45), size 2.24 x 1.08 x 1.18 -> X in [15.24, 17.48], Z in [6.86, 8.04]
	block(0.0, 0.42, 0.0, 2.20, 0.84, 1.14, WOOD)
	block(0.0, 0.47, -0.585, 2.22, 0.35, 0.04, PINE)
	for i in 4:
		var x := (i - 1.5) * 0.53
		block(x, 0.85, 0.0, 0.52, 0.09, 1.08, "704527")
		if i > 0:
			block(x - 0.265, 0.93, 0.0, 0.035, 0.16, 1.10, "ebb66e")
		for j in 2:
			for k in 4:
				var c: String = ["e74532", "a2c44c", "ff9d23", "42985d"][i]
				var fx := x + (j - 0.5) * 0.21
				var fz := (k - 1.5) * 0.23
				block(fx, 0.97, fz, 0.17, 0.17, 0.18, c)
				block(fx, 1.065, fz, 0.045, 0.032, 0.06, "46783f")
	block(0.0, 0.89, -0.57, 2.24, 0.11, 0.06, "e1b176")
	block(0.0, 0.89, 0.57, 2.24, 0.11, 0.06, "e1b176")
	finish("Produce", Vector3(16.36, 0.0, 7.45), Vector3(2.26, 1.08, 1.20))


func baskets() -> void:
	# Neatly placed left of entrance foyer at (9.10, 0.0, 6.62), clear of doorway X=11..14!
	for i in 2:
		var x := (i - 0.5) * 0.74
		block(x, 0.35, 0.0, 0.65, 0.70, 0.46, GREEN)
		for j in 8:
			block(x, 0.11 + j * 0.088, 0.0, 0.71, 0.04, 0.52, PINE)
		block(x, 0.76, 0.0, 0.62, 0.018, 0.43, INK)
		for side in [-1.0, 1.0]:
			block(x, 0.80, side * 0.20, 0.58, 0.038, 0.04, GOLD)
	finish("Baskets", Vector3(9.10, 0.0, 6.62), Vector3(1.50, 0.84, 0.56))


func hot_food_bar() -> void:
	# Convenience Store Hot-Food / Oden / Microwave Counter flush on front-West wall:
	# Center (7.38, 0.0, 7.50), d(X)=0.68, w(Z)=2.28 -> X in [7.04, 7.72], Z in [6.36, 8.64]
	# Counter height is 0.90m (strictly below West window sill Y=1.0 at Z=8.0..8.64!)
	block(0.0, 0.44, 0.0, 0.64, 0.88, 2.24, WHITE)
	block(0.325, 0.45, 0.0, 0.03, 0.66, 2.18, GREEN)
	block(0.02, 0.91, 0.0, 0.68, 0.06, 2.28, "d9b187")
	# Self-service Microwave Oven & Hot Water Dispenser on North solid-wall end (local z = -0.68, Z = 6.82)
	block(-0.02, 1.09, -0.68, 0.44, 0.30, 0.54, INK)
	block(0.205, 1.09, -0.62, 0.02, 0.20, 0.32, "ffeaa7") # Warm microwave window
	block(0.205, 1.09, -0.86, 0.02, 0.22, 0.08, STEEL)
	# Stainless 6-Grid Oden Pot (关东煮) & Steamed Bun Box on low South end (Y <= 1.02)
	block(0.04, 0.97, 0.08, 0.46, 0.07, 0.64, STEEL)
	for r in 2:
		for c in 3:
			block(-0.05 + r * 0.18, 1.01, -0.10 + c * 0.18, 0.15, 0.02, 0.15, "d4883a")
	block(0.02, 1.04, 0.74, 0.44, 0.22, 0.48, STEEL)
	block(0.245, 1.05, 0.74, 0.02, 0.15, 0.40, "fff3d1")
	finish("HotFoodBar", Vector3(7.38, 0.0, 7.50), Vector3(0.70, 1.24, 2.28))


func lighting() -> void:
	for x in [9.1, 12.5, 15.9]:
		for z in [7.4, 11.4, 14.2]:
			block(x, 3.87, z, 2.46, 0.13, 0.34, "99aba8")
			block(x, 3.79, z, 2.36, 0.05, 0.29, "ffffed")
	# Strictly inside interior bounds Z in [6.03, 15.97], Y in [3.26, 3.96] (never pierces North/South walls or doorway!)
	block(12.5, 3.58, 6.10, 10.92, 0.42, 0.14, PINE)
	block(12.5, 3.34, 6.10, 10.92, 0.06, 0.15, GOLD)
	block(12.5, 3.48, 15.89, 10.92, 0.72, 0.14, PINE)
	block(12.5, 3.09, 15.89, 10.92, 0.07, 0.15, GOLD)
	finish("Trim", Vector3.ZERO)
