extends RefCounted
class_name McTextures

const TEX_SIZE: int = 32

static var _tex_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}
static var _flat_cache: Dictionary = {}
static var _block_mesh_cache: Dictionary = {}


static func prewarm_combat_materials() -> Array[Material]:
	var mats: Array[Material] = []
	for tk in ["crate_wood", "red_brick", "concrete_block", "steel_plate", "crack_1", "crack_2", "crack_3", "zombie_face", "student_face", "student_hoodie", "student_jeans"]:
		get_tex(tk)
	mats.append(get_mat("crack_1", false))
	mats.append(get_mat("crack_2", false))
	mats.append(get_mat("crack_3", false))
	mats.append(get_mat("crate_wood", false))
	mats.append(get_mat("concrete_block", false))
	mats.append(get_mat("steel_plate", false))
	mats.append(get_flat_mat(Color(1.0, 0.88, 0.42), 2.8)) # Gun tracer emissive
	mats.append(get_flat_mat(Color(1.0, 0.50, 0.14), 3.0, 0.65)) # C4 blast transparent + emissive
	mats.append(get_flat_mat(Color(0.66, 0.30, 0.22), 0.4)) # Brick debris
	mats.append(get_flat_mat(Color(0.58, 0.60, 0.62), 0.4)) # Stone debris
	mats.append(get_flat_mat(Color(0.95, 0.86, 0.55), 0.4)) # Bullet spark debris
	mats.append(get_flat_mat(Color(0.35, 0.88, 1.0), 0.4)) # Wire shock spark
	return mats


static func _hash(x: int, y: int, s: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + s * 1442695041) & 0x7FFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
	return float((n ^ (n >> 16)) & 0xFFFF) / 65535.0


static func get_tex(key: String) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]

	var img := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	var seed_v := key.hash()

	for y in range(TEX_SIZE):
		for x in range(TEX_SIZE):
			var n := _hash(x, y, seed_v)
			var n2 := _hash(x / 2, y / 2, seed_v + 37)
			var border := (x == 0 or y == 0 or x == 31 or y == 31)
			var c := Color(0.75, 0.75, 0.75, 1.0)

			match key:
				"zju_blue":
					c = Color("123e78").darkened(n2 * 0.12)
					if y == 0 or y == 31:
						c = Color("c69a54")

				"grass_top":
					c = Color(0.30, 0.66, 0.24).lerp(Color(0.24, 0.56, 0.19), n2 * 0.65)
					if n > 0.80:
						c = Color(0.39, 0.74, 0.29)
					elif n < 0.14:
						c = Color(0.21, 0.49, 0.17)
					if border:
						c = c.darkened(0.06)

				"grass_side":
					var lip := 5 + int(_hash(x / 2, 0, 19) * 4.0)
					if y < lip:
						c = Color(0.30, 0.66, 0.24).lerp(Color(0.23, 0.54, 0.18), n * 0.5)
					elif y == lip:
						c = Color(0.22, 0.17, 0.11)
					else:
						c = Color(0.47, 0.34, 0.22).lerp(Color(0.36, 0.25, 0.16), n2 * 0.65)
						if n > 0.90:
							c = Color(0.56, 0.53, 0.49)

				"dirt":
					c = Color(0.46, 0.33, 0.21).lerp(Color(0.35, 0.24, 0.15), n2 * 0.7)
					if n > 0.89:
						c = Color(0.55, 0.52, 0.48)

				"sidewalk_tile", "lot_stone", "slate", "brass_tile":
					c = Color("a9aaa2")
					if key == "lot_stone":
						c = Color("899796")
					elif key == "slate":
						c = Color("52616a")
					elif key == "brass_tile":
						c = Color("cc9d50")
					c = c.darkened(n2 * 0.08 + n * 0.035)
					if x == 0 or y == 0:
						c = c.darkened(0.23)
					elif x == 1 or y == 1:
						c = c.lightened(0.12)

				"asphalt_road":
					c = Color(0.22, 0.23, 0.26).lerp(Color(0.17, 0.18, 0.20), n * 0.65)
					if n > 0.88:
						c = Color(0.29, 0.30, 0.33)

				"hazard_curb":
					var diag := ((x + y) / 6) % 2 == 0
					c = Color(0.92, 0.72, 0.12) if diag else Color(0.16, 0.17, 0.19)
					c = c.darkened(n * 0.08)

				"red_brick":
					var row := y / 8
					var mh := (y % 8 == 0)
					var mv := ((x + (row % 2) * 8) % 16 == 0)
					if mh or mv:
						c = Color(0.76, 0.73, 0.68).lerp(Color(0.68, 0.65, 0.60), n * 0.4)
					else:
						var b_seed := _hash(row, (x + (row % 2) * 8) / 16, 99)
						var base_b := Color(0.67, 0.25, 0.20).lerp(Color(0.56, 0.20, 0.16), b_seed * 0.7)
						c = base_b.lerp(base_b.darkened(0.12), n * 0.5)
						if y % 8 == 1:
							c = c.lightened(0.08)
						elif y % 8 == 7:
							c = c.darkened(0.09)

				"cream_plaster":
					c = Color(0.92, 0.89, 0.83).lerp(Color(0.86, 0.82, 0.75), n2 * 0.45)
					if y == 0 or y == 31:
						c = c.darkened(0.08)

				"concrete_block":
					c = Color(0.60, 0.62, 0.64).lerp(Color(0.52, 0.54, 0.56), n2 * 0.55)
					if border:
						c = Color(0.43, 0.45, 0.47)
					elif x == 1 or y == 1:
						c = c.lightened(0.08)
					# Formwork tie-holes in corners!
					if (x == 5 or x == 26) and (y == 5 or y == 26):
						c = Color(0.32, 0.34, 0.36)

				"steel_plate":
					c = Color(0.36, 0.40, 0.45).lerp(Color(0.28, 0.31, 0.36), ((x + y) % 8) * 0.04 + n * 0.2)
					if border or x == 1 or y == 1 or x == 30 or y == 30:
						c = Color(0.22, 0.25, 0.29) if border else Color(0.48, 0.52, 0.58)
					# Corner rivets
					if (x in [4, 27]) and (y in [4, 27]):
						c = Color(0.64, 0.68, 0.74)

				"wood_planks":
					var pr := y / 8
					if y % 8 == 0 or ((x + pr * 11) % 32 == 0):
						c = Color(0.44, 0.30, 0.17)
					else:
						var grain := sin(float(x) * 0.45 + float(pr) * 2.0) * 0.04
						c = Color(0.70 + grain, 0.52 + grain, 0.32).lerp(Color(0.60, 0.44, 0.26), n * 0.35)

				"crate_wood":
					var in_frame := (x < 4 or x > 27 or y < 4 or y > 27 or absi(x - y) <= 2)
					if in_frame:
						c = Color(0.54, 0.38, 0.21).lerp(Color(0.45, 0.31, 0.17), n * 0.4)
						if border:
							c = Color(0.34, 0.23, 0.12)
					else:
						var slat := (y % 6 == 0)
						c = Color(0.40, 0.27, 0.14) if slat else Color(0.68, 0.50, 0.30).lerp(Color(0.60, 0.43, 0.25), n * 0.4)

				"canteen_tile":
					var qx := x / 16
					var qy := y / 16
					if x % 16 == 0 or y % 16 == 0:
						c = Color(0.62, 0.58, 0.54)
					elif (qx + qy) % 2 == 0:
						c = Color(0.94, 0.91, 0.84).lerp(Color(0.89, 0.85, 0.78), n * 0.3)
					else:
						c = Color(0.84, 0.56, 0.40).lerp(Color(0.78, 0.50, 0.35), n * 0.3)

				"market_floor":
					if x == 0 or y == 0:
						c = Color(0.62, 0.65, 0.68)
					else:
						c = Color("ded9c8").lerp(Color("c9d9ce"), n2 * 0.4)

				"dark_roof":
					var sy := y % 8
					c = Color(0.24, 0.27, 0.32).lerp(Color(0.19, 0.22, 0.26), float(sy) / 8.0 * 0.5 + n * 0.25)
					if sy == 0:
						c = Color(0.14, 0.16, 0.20)

				"market_green":
					c = Color("056254").lerp(Color("094f48"), n2 * 0.25)
					if y >= 29:
						c = Color("ffcd51")

				"canteen_red":
					c = Color(0.78, 0.20, 0.16).lerp(Color(0.68, 0.16, 0.13), n2 * 0.25)
					if y >= 26:
						c = Color(0.98, 0.86, 0.48)

				"oak_log":
					c = Color(0.40, 0.28, 0.17).lerp(Color(0.29, 0.20, 0.12), float((x + int(n * 2.0)) % 4) / 4.0 * 0.65)

				"leaves_green":
					c = Color(0.22, 0.56, 0.23).lerp(Color(0.14, 0.40, 0.16), n2 * 0.75)
					if n > 0.80:
						c = Color(0.35, 0.70, 0.29)

				"glass_pane":
					var mullion := (x <= 1 or x >= 30 or y <= 1 or y >= 30)
					if mullion:
						c = Color(0.24, 0.27, 0.31, 0.96)
					else:
						var glint := ((x + y) >= 12 and (x + y) <= 15) or ((x + y) >= 40 and (x + y) <= 41)
						c = Color(0.88, 0.97, 1.0, 0.46) if glint else Color(0.56, 0.80, 0.94, 0.22)

				"glow_lamp":
					if border or x == 1 or y == 1 or x == 30 or y == 30:
						c = Color(0.32, 0.34, 0.38)
					else:
						c = Color(1.0, 0.96, 0.84)

				"c4_side":
					c = Color(0.24, 0.28, 0.21).lerp(Color(0.19, 0.22, 0.17), n2 * 0.4)
					if y >= 13 and y <= 18:
						c = Color(0.15, 0.15, 0.17)
						if x >= 12 and x <= 19 and y >= 14 and y <= 17:
							c = Color(1.0, 0.18, 0.16) # Red digital C4 timer screen
					if border:
						c = Color(0.14, 0.16, 0.13)

				"student_face":
					c = Color(0.94, 0.78, 0.65)
					if y <= 9 or (y <= 13 and (x <= 3 or x >= 28 or (x >= 11 and x <= 17 and y <= 11))):
						c = Color(0.14, 0.13, 0.16).lerp(Color(0.21, 0.19, 0.23), n2 * 0.4)
					elif y >= 15 and y <= 19:
						if x in [7, 8, 23, 24]:
							c = Color(0.97, 0.98, 1.0)
						elif x in [9, 10, 21, 22]:
							c = Color(0.14, 0.32, 0.68)
					elif y == 24 and x >= 13 and x <= 18:
						c = Color(0.76, 0.52, 0.45)

				"student_hoodie":
					# Modern ZJU Navy-Blue Casual Hoodie with Zipper & Pocket
					c = Color(0.14, 0.28, 0.56).lerp(Color(0.11, 0.23, 0.47), n2 * 0.35)
					if x in [15, 16]:
						c = Color(0.84, 0.86, 0.90) # Center zipper
					elif y <= 4 and x >= 10 and x <= 21:
						c = Color(0.92, 0.94, 0.97)
					elif y >= 10 and y <= 14 and x >= 20 and x <= 26:
						c = Color(0.96, 0.80, 0.24) # Small chest ZJU badge
					elif y >= 21 and y <= 28 and x >= 6 and x <= 25:
						c = Color(0.10, 0.20, 0.42)

				"student_jeans":
					c = Color(0.20, 0.28, 0.44).lerp(Color(0.16, 0.23, 0.37), n2 * 0.4)
					if y >= 26:
						c = Color(0.92, 0.93, 0.95) if y <= 29 else Color(0.22, 0.24, 0.28)

				"zombie_face":
					c = Color(0.45, 0.56, 0.42).lerp(Color(0.36, 0.46, 0.34), n2 * 0.5)
					if y <= 7:
						c = Color(0.16, 0.17, 0.16)
					elif y >= 14 and y <= 18 and ((x >= 6 and x <= 11) or (x >= 20 and x <= 25)):
						c = Color(0.95, 0.20, 0.16) if (x in [8, 9, 22, 23]) else Color(0.18, 0.20, 0.18)
					elif y >= 23 and y <= 25 and x >= 11 and x <= 20:
						c = Color(0.24, 0.18, 0.18)

				"crack_1", "crack_2", "crack_3":
					var stage := 1 if key == "crack_1" else (2 if key == "crack_2" else 3)
					c = Color(0, 0, 0, 0)
					var dx := absi(x - 16)
					var dy := absi(y - 16)
					# Procedural jagged pixel crack branches radiating from center!
					var branch1 := absi((x - 16) - (y - 16)) <= 1 and dx < (6 + stage * 4)
					var branch2 := absi((x - 16) + (y - 16) * 2) <= 1 and dy < (5 + stage * 4)
					var branch3 := stage >= 2 and absi((x - 16) * 2 - (y - 16)) <= 1 and dx < (7 + stage * 3)
					var branch4 := stage >= 3 and (absi(x - 10 + (y % 5)) <= 1 or absi(y - 21 + (x % 4)) <= 1) and dx < 13 and dy < 13
					if branch1 or branch2 or branch3 or branch4:
						c = Color(0.06, 0.06, 0.07, 0.82)

			img.set_pixel(x, y, c)

	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func get_mat(key: String, use_ao_vertex_color: bool = true) -> StandardMaterial3D:
	var cid := "%s_%d" % [key, 1 if use_ao_vertex_color else 0]
	if _mat_cache.has(cid):
		return _mat_cache[cid]

	var mat := StandardMaterial3D.new()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	mat.albedo_texture = get_tex(key)
	mat.vertex_color_use_as_albedo = use_ao_vertex_color
	mat.roughness = 0.84

	if key == "glass_pane":
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		mat.roughness = 0.15
		mat.cull_mode = BaseMaterial3D.CULL_BACK
	elif key.begins_with("crack_"):
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif key == "glow_lamp":
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.94, 0.80)
		mat.emission_energy_multiplier = 2.0
		mat.roughness = 0.30
	elif key == "steel_plate":
		mat.metallic = 0.45
		mat.roughness = 0.46

	_mat_cache[cid] = mat
	return mat


static func get_flat_mat(col: Color, glow: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var cid := "%s_%.2f_%.2f" % [col.to_html(), glow, alpha]
	if _flat_cache.has(cid):
		return _flat_cache[cid]

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, alpha)
	mat.roughness = 0.55
	if alpha < 0.99:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_BACK
	if glow > 0.01:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = glow

	_flat_cache[cid] = mat
	return mat


static func make_unit_block_mesh(top_k: String, side_k: String, bot_k: String, sz: Vector3 = Vector3.ONE) -> ArrayMesh:
	var cid := "%s_%s_%s_%s" % [top_k, side_k, bot_k, str(sz)]
	if _block_mesh_cache.has(cid):
		return _block_mesh_cache[cid]

	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var hz := sz.z * 0.5
	var mesh := ArrayMesh.new()

	# Top (+Y)
	_append_face(mesh, [Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz)], Vector3.UP, get_mat(top_k, false))
	# Bottom (-Y)
	_append_face(mesh, [Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz)], Vector3.DOWN, get_mat(bot_k, false))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(get_mat(side_k, false))
	var sides: Array = [
		[[Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz)], Vector3(0, 0, -1)],
		[[Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz)], Vector3(0, 0, 1)],
		[[Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz)], Vector3(1, 0, 0)],
		[[Vector3(-hx, hy, -hz), Vector3(-hx, hy, hz), Vector3(-hx, -hy, hz), Vector3(-hx, -hy, -hz)], Vector3(-1, 0, 0)]
	]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for sd in sides:
		var pts: Array = sd[0]
		var nrm: Vector3 = sd[1]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_normal(nrm)
			st.set_uv(uvs[idx])
			st.add_vertex(pts[idx])
	st.commit(mesh)

	_block_mesh_cache[cid] = mesh
	return mesh


static func make_head_mesh(sz: Vector3, front_key: String, hair_col: Color) -> ArrayMesh:
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var hz := sz.z * 0.5
	var mesh := ArrayMesh.new()
	# Front face (-Z) outward winding (+hx -> -hx)
	_append_face(mesh, [Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz)], Vector3(0, 0, -1), get_mat(front_key, false))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(get_flat_mat(hair_col))
	var others: Array = [
		[[Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz)], Vector3(0, 0, 1)],
		[[Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz)], Vector3(1, 0, 0)],
		[[Vector3(-hx, hy, -hz), Vector3(-hx, hy, hz), Vector3(-hx, -hy, hz), Vector3(-hx, -hy, -hz)], Vector3(-1, 0, 0)],
		[[Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz)], Vector3(0, 1, 0)],
		[[Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz)], Vector3(0, -1, 0)]
	]
	for oq in others:
		var pts: Array = oq[0]
		var nrm: Vector3 = oq[1]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_normal(nrm)
			st.add_vertex(pts[idx])
	st.commit(mesh)
	return mesh


static func _append_face(mesh: ArrayMesh, pts: Array, nrm: Vector3, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for idx in [0, 1, 2, 0, 2, 3]:
		st.set_normal(nrm)
		st.set_uv(uvs[idx])
		st.add_vertex(pts[idx])
	st.commit(mesh)
