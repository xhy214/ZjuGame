extends Node3D
class_name CampusVoxelWorld

signal dorm_damaged(cur_hp: float, max_hp: float)
signal dorm_destroyed()

const LAYER_STATIC_WORLD: int = 1
const LAYER_PLAYER_BLOCK: int = 1
const LAYER_INTERACTABLE: int = 4 # Bit 3 (value 4) for clean interact raycast + also layer 1 if solid

# Static voxel grid: Vector3i(bx, by, bz) -> String (block_type)
var static_blocks: Dictionary = {}
var _static_mesh_inst: MeshInstance3D = null
var _static_body: StaticBody3D = null
var _window_root: Node3D = null

# Dynamic player-built 1x1x1 blocks on the open North field:
# Vector3i(bx, by, bz) -> Dictionary { "id", "hp", "max_hp", "solid", "root", "crack_mi", "crack_stage", "cd" }
var player_blocks: Dictionary = {}
var _player_blocks_root: Node3D = null
var _fx_root: Node3D = null

# Day/Night Environment & Lights
var perimeter_mist := ShaderMaterial.new()
var world_env: WorldEnvironment = null
var env: Environment = null
var sky_mat: ProceduralSkyMaterial = null
var sun_light: DirectionalLight3D = null
var fill_light: DirectionalLight3D = null
var street_lights: Array[OmniLight3D] = []
var interior_lights: Array[OmniLight3D] = []
var _is_compat_renderer: bool = false

# Dorm Defense Core (South Center Building Entrance: X = -0.5, Z = 5.2)
const DORM_GATE_POS := Vector3(-0.5, 0.0, 5.2)
# The legacy dorm fields now hold the single shared base health pool.
var base_footprints: Array[Rect2] = [Rect2(-19,5,13,12),Rect2(-5,5,10,10),Rect2(6,5,13,12)]
var dorm_max_hp: float = 1000.0
var dorm_hp: float = 1000.0

# Market Cashier & Canteen Chef NPC Idle Animations
var _market_npc_node: Node3D = null
var _market_npc_arm: Node3D = null
var _canteen_chef_arms: Array[Node3D] = []
var _npc_anim_t: float = 0.0

var sfx: SfxManager = null
var _cube_mesh: BoxMesh = null
var _solid_block_shape: BoxShape3D = null
var _trap_block_shape: BoxShape3D = null
var _solid_crack_mesh: BoxMesh = null
var _trap_crack_mesh: BoxMesh = null
var _trap_cells: Dictionary = {}

const TRACER_POOL_SIZE: int = 24
const DEBRIS_POOL_SIZE: int = 128
var _tracer_pool: Array[MeshInstance3D] = []
var _tracer_timers := PackedFloat32Array()
var _tracer_cursor: int = 0
var _debris_pool: Array[MeshInstance3D] = []
var _debris_vel := PackedVector3Array()
var _debris_life := PackedFloat32Array()
var _debris_cursor: int = 0
var _debris_active: int = 0
var _warmup_node: Node3D = null
var _warmup_frames: int = 0


func setup(p_sfx: SfxManager) -> void:
	sfx = p_sfx
	_cube_mesh = BoxMesh.new()
	_cube_mesh.size = Vector3.ONE

	_player_blocks_root = Node3D.new()
	_player_blocks_root.name = "PlayerBlocks"
	add_child(_player_blocks_root)

	_fx_root = Node3D.new()
	_fx_root.name = "WorldFX"
	add_child(_fx_root)

	_setup_shader_pack_sky_and_lighting()
	_enclose_perimeter()
	_populate_static_voxel_architecture()
	_bake_static_chunk_with_smooth_ao()
	_furnish_canteen_interior()
	_furnish_dorm_interior()
	_furnish_market_interior()
	_build_campus_signs_and_streetlamps()
	add_child(preload("res://scripts/campus_trim.gd").new())
	_init_shared_block_resources_and_pools()


# ---------------------------------------------------------------------------
# 1. Warm Minecraft Shader-Pack Sky, Soft Shadows & SSAO
# ---------------------------------------------------------------------------
func _setup_shader_pack_sky_and_lighting() -> void:
	_is_compat_renderer = (RenderingServer.get_current_rendering_method() == "gl_compatibility")
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.20, 0.50, 0.86)
	sky_mat.sky_horizon_color = Color(0.50, 0.71, 0.89)
	sky_mat.ground_bottom_color = Color(0.22, 0.30, 0.22)
	sky_mat.ground_horizon_color = Color(0.64, 0.76, 0.84)
	sky_mat.sun_angle_max = 8.0
	sky_mat.sky_curve = 0.18

	var sky := Sky.new()
	sky.sky_material = sky_mat

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.76
	env.ambient_light_color = Color(0.62, 0.68, 0.78)
	env.ambient_light_energy = 0.88
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.83
	env.ssao_enabled = true
	env.ssao_radius = 0.95
	env.ssao_intensity = 1.45
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.50
	env.fog_enabled = true
	env.fog_light_color = Color(0.52, 0.70, 0.84)
	env.fog_density = 0.0028
	env.fog_depth_begin = 38.0
	env.fog_depth_end = 260.0

	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 85.0
	sun_light.directional_shadow_blend_splits = true
	sun_light.shadow_bias = 0.03
	sun_light.shadow_normal_bias = 1.2
	sun_light.light_color = Color(1.0, 0.95, 0.85)
	sun_light.light_energy = 0.78 if _is_compat_renderer else 1.55
	sun_light.rotation_degrees = Vector3(-48.0, 34.0, 0.0)
	add_child(sun_light)

	# Shadowless opposing-hemisphere fill light prevents back-facing walls from collapsing into pitch black at night.
	fill_light = DirectionalLight3D.new()
	fill_light.shadow_enabled = false
	fill_light.light_color = Color(0.74, 0.84, 0.98)
	fill_light.light_energy = 0.20 if _is_compat_renderer else 0.24
	fill_light.rotation_degrees = Vector3(-34.0, -146.0, 0.0)
	add_child(fill_light)

	if _is_compat_renderer:
		env.ambient_light_sky_contribution = 0.45
		env.ambient_light_energy = 0.62


# A low fog bank meets the outer parapets. It fades into the sky above
# the wall line and cannot cover the playable floor or the gate openings.
func _enclose_perimeter() -> void:
	perimeter_mist.shader = preload("res://scripts/perimeter_mist.gdshader")
	for side in [-1,0,1]:
		var sheet := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(90,160) if side else Vector2(41,90)
		sheet.mesh = plane
		sheet.position = Vector3(side*65.5,2.82,0) if side else Vector3(0,2.82,79.5)
		sheet.material_override = perimeter_mist
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sheet)


func update_day_night_lighting(is_night: bool, phase_ratio: float) -> void:
	# Smooth transition near dusk/dawn
	var night_amt := 0.0
	if is_night:
		night_amt = 1.0
	elif phase_ratio > 0.88:
		night_amt = (phase_ratio - 0.88) / 0.12

	var day_top := Color(0.20, 0.50, 0.86)
	var day_hor := Color(0.50, 0.71, 0.89)
	var night_top := Color(0.08, 0.13, 0.25)
	var night_hor := Color(0.16, 0.23, 0.38)

	perimeter_mist.set_shader_parameter("night", night_amt)
	sky_mat.sky_top_color = day_top.lerp(night_top, night_amt)
	sky_mat.sky_horizon_color = day_hor.lerp(night_hor, night_amt)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color.darkened(0.28)
	sky_mat.ground_bottom_color = Color(0.22, 0.30, 0.22).lerp(Color(0.14, 0.19, 0.28), night_amt)

	var day_sky_contrib := 0.45 if _is_compat_renderer else 0.74
	env.ambient_light_sky_contribution = lerpf(day_sky_contrib, 0.18, night_amt)
	env.ambient_light_color = Color(0.62, 0.68, 0.78).lerp(Color(0.32, 0.41, 0.60), night_amt)
	env.ambient_light_energy = lerpf(0.62 if _is_compat_renderer else 0.88, 0.42 if _is_compat_renderer else 0.50, night_amt)
	env.fog_light_color = Color(0.52, 0.70, 0.84).lerp(Color(0.09, 0.14, 0.24), night_amt)

	sun_light.light_color = Color(1.0, 0.95, 0.85).lerp(Color(0.60, 0.74, 0.98), night_amt)
	sun_light.light_energy = lerpf(0.76 if _is_compat_renderer else 1.16, 0.42 if _is_compat_renderer else 0.48, night_amt)
	var pitch := lerpf(-52.0, -28.0, phase_ratio) if not is_night else -42.0
	var yaw := (30.0 + phase_ratio * 42.0) if not is_night else lerpf(-28.0, 28.0, phase_ratio)
	sun_light.rotation_degrees = Vector3(pitch, yaw, 0.0)

	if fill_light != null:
		# Nearly horizontal (-9 deg) at night so back-facing vertical walls receive full silver-blue bounce without over-brightening the flat lawn!
		fill_light.light_color = Color(0.74, 0.84, 0.98).lerp(Color(0.50, 0.65, 0.94), night_amt)
		fill_light.light_energy = lerpf(0.16 if _is_compat_renderer else 0.20, 0.31 if _is_compat_renderer else 0.35, night_amt)
		fill_light.rotation_degrees = Vector3(lerpf(-28.0, -9.0, night_amt), yaw - 180.0, 0.0)

	var lamps_on := night_amt > 0.35
	for sl in street_lights:
		if is_instance_valid(sl):
			sl.visible = lamps_on


# ---------------------------------------------------------------------------
# 2. True 1x1x1 Integer Block-Grid Campus Architecture
# ---------------------------------------------------------------------------
func _set_blk(x: int, y: int, z: int, btype: String) -> void:
	if btype == "":
		static_blocks.erase(Vector3i(x, y, z))
	else:
		static_blocks[Vector3i(x, y, z)] = btype


func _fill_blk(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, btype: String) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			for z in range(z0, z1 + 1):
				_set_blk(x, y, z, btype)


func _populate_static_voxel_architecture() -> void:
	static_blocks.clear()

	# The first cell beyond each buildable edge is the wall itself.
	const LEFT := GameConfig.BUILD_MIN_X
	const RIGHT := GameConfig.BUILD_MAX_X
	_fill_blk(LEFT - 1, -1, -44, RIGHT + 1, -1, 34, "sidewalk_tile")
	_fill_blk(LEFT, -1, GameConfig.BUILD_MIN_Z, RIGHT, -1, GameConfig.BUILD_MAX_Z, "grass")
	for z in [GameConfig.BUILD_MIN_Z - 1, GameConfig.BUILD_MAX_Z + 1, 3, 18, 32]:
		_fill_blk(LEFT, -1, z, RIGHT, -1, z, "slate")
	for cx in [-13, 0, 13]:
		# Three level 11 x 11 future lots, with a shared rear walkway.
		_fill_blk(cx - 5, -1, 20, cx + 5, -1, 30, "slate")
		_fill_blk(cx - 4, -1, 21, cx + 4, -1, 29, "lot_stone")
		for dx in [-5, 5]:
			for z in [20, 30]:
				_set_blk(cx + dx, -1, z, "brass_tile")

	for x in [LEFT - 1, RIGHT + 1]:
		for z in range(-36, 35):
			_build_wall_column(x, z, (z + 34) % 8 == 0 or z == 34)
	for x in range(LEFT, RIGHT + 1):
		_build_wall_column(x, 34, (x + 21) % 9 == 0)
	var gate := preload("res://scripts/zijingang_gate.gd").new()
	gate.position.z = GameConfig.GATE_Z
	add_child(gate)
	for light in gate.beacons:
		street_lights.append(light)

	# B. Building 1 (West): 【大食堂】 (bx = -19 .. -7, bz = 5 .. 16)
	_build_hollow_shell(-19, 5, -7, 16, 4, "red_brick", "cream_plaster", "canteen_tile", "canteen_red")
	# Open 3x3 Front Doorway (bx = -14 .. -12, bz = 5, by = 0..2)
	_fill_blk(-14, 0, 5, -12, 2, 5, "")
	# Large Framed Glass Windows along Front & Side walls
	_fill_blk(-17, 1, 5, -16, 2, 5, "glass_pane")
	_fill_blk(-10, 1, 5, -9, 2, 5, "glass_pane")
	_fill_blk(-19, 1, 8, -19, 2, 10, "glass_pane")
	_fill_blk(-19, 1, 12, -19, 2, 14, "glass_pane")
	_fill_blk(-7, 1, 8, -7, 2, 11, "glass_pane")
	# Ceiling LED Lamp Blocks
	for lx in [-16, -13, -10]:
		for lz in [8, 13]:
			_set_blk(lx, 4, lz, "glow_lamp")
	# Overhanging Roof Eaves
	_build_roof_eaves(-19, 5, -7, 16, 5)

	# C. Building 2 (Center): 【学生宿舍】 (bx = -5 .. +4, bz = 5 .. 14)
	_build_hollow_shell(-5, 5, 4, 14, 4, "red_brick", "cream_plaster", "wood_planks", "dark_roof")
	# Open 2x3 Dorm Entrance Doorway (bx = -1 .. 0, bz = 5, by = 0..2)
	_fill_blk(-1, 0, 5, 0, 2, 5, "")
	# Dorm Windows with natural daylight
	_fill_blk(-3, 1, 5, -3, 2, 5, "glass_pane")
	_fill_blk(2, 1, 5, 2, 2, 5, "glass_pane")
	_fill_blk(-5, 1, 9, -5, 2, 11, "glass_pane")
	_fill_blk(4, 1, 9, 4, 2, 11, "glass_pane")
	_fill_blk(-1, 4, 8, 0, 4, 8, "glow_lamp")
	_fill_blk(-1, 4, 11, 0, 4, 11, "glow_lamp")
	_build_roof_eaves(-5, 5, 4, 14, 5)

	# D. Building 3 (East): 【启真超市】 (bx = 6 .. 18, bz = 5 .. 16)
	_build_hollow_shell(6, 5, 18, 16, 4, "concrete_block", "cream_plaster", "market_floor", "market_green")
	# Open 3x3 Market Entrance Doorway (bx = 11 .. 13, bz = 5, by = 0..2)
	_fill_blk(11, 0, 5, 13, 2, 5, "")
	# Storefront Glass Windows
	_fill_blk(7, 0, 5, 9, 2, 5, "glass_pane")
	_fill_blk(15, 0, 5, 17, 2, 5, "glass_pane")
	_fill_blk(6, 1, 8, 6, 2, 11, "glass_pane")
	_fill_blk(18, 1, 8, 18, 2, 10, "glass_pane")
	_fill_blk(18, 1, 12, 18, 2, 14, "glass_pane")
	for lx in [9, 12, 15]:
		for lz in [8, 13]:
			_set_blk(lx, 4, lz, "glow_lamp")
	_build_roof_eaves(6, 5, 18, 16, 5)


	# Stepped brick pavilion over the central hall.
	_fill_blk(-4, 5, 5, 3, 5, 9, "zju_blue")
	_fill_blk(-3, 6, 6, 2, 9, 9, "red_brick")
	for x in [-3, 2]:
		_fill_blk(x, 6, 5, x, 9, 5, "cream_plaster")
	_fill_blk(-4, 10, 5, 3, 10, 10, "dark_roof")
	_fill_blk(-3, 11, 6, 2, 11, 9, "dark_roof")
	_fill_blk(-2, 12, 7, 1, 12, 8, "dark_roof")
	# Recessed porticoes and colored entrance fascias.
	for x in [-15, -11, -2, 1, 10, 14]:
		_fill_blk(x, 0, 4, x, 3, 4, "red_brick")
		_set_blk(x, 0, 4, "slate")
		_set_blk(x, 3, 4, "cream_plaster")
	_fill_blk(-16, 4, 4, -10, 4, 4, "canteen_red")
	_fill_blk(-3, 4, 4, 2, 4, 4, "zju_blue")
	_fill_blk(7, 4, 4, 17, 4, 4, "market_green")


func _build_hollow_shell(x0: int, z0: int, x1: int, z1: int, ceil_y: int, lower_wall: String, upper_wall: String, floor_tex: String, fascia_tex: String) -> void:
	# Interior Floor at y = -1
	_fill_blk(x0, -1, z0, x1, -1, z1, floor_tex)
	# Clear interior air y = 0 .. ceil_y - 1
	_fill_blk(x0 + 1, 0, z0 + 1, x1 - 1, ceil_y - 1, z1 - 1, "")

	# 4 Perimeter Walls: brick wainscot at y=0, cream plaster at y=1..ceil_y-1, corner brick pilasters!
	for y in range(0, ceil_y):
		var wtex := lower_wall if y == 0 else upper_wall
		for x in range(x0, x1 + 1):
			var is_corner := (x == x0 or x == x1)
			_set_blk(x, y, z0, lower_wall if is_corner else wtex)
			_set_blk(x, y, z1, lower_wall if is_corner else wtex)
		for z in range(z0 + 1, z1):
			_set_blk(x0, y, z, wtex)
			_set_blk(x1, y, z, wtex)

	# Ceiling & Roof Fascia at y = ceil_y
	_fill_blk(x0, ceil_y, z0, x1, ceil_y, z1, fascia_tex)


func _build_roof_eaves(x0: int, z0: int, x1: int, z1: int, roof_y: int) -> void:
	# Stepped MC roof overhang & raised central roof deck for architectural silhouette!
	for x in range(x0 - 1, x1 + 2):
		_set_blk(x, roof_y - 1, z0 - 1, "dark_roof")
	_fill_blk(x0 + 1, roof_y, z0 + 1, x1 - 1, roof_y, z1 - 1, "dark_roof")


func _build_wall_column(x: int, z: int, pillar: bool) -> void:
	_set_blk(x, 0, z, "slate")
	_fill_blk(x, 1, z, x, 3 if pillar else 2, z, "red_brick" if pillar else "cream_plaster")
	_set_blk(x, 4 if pillar else 3, z, "dark_roof")


# ---------------------------------------------------------------------------
# 3. High-Speed Chunk Mesher with 4-Neighbor Minecraft Smooth Corner AO!
# ---------------------------------------------------------------------------
func _is_ao_occluder(pos: Vector3i) -> bool:
	if not static_blocks.has(pos):
		return false
	var bt: String = static_blocks[pos]
	return bt != "glass_pane"


func _is_face_hidden(my_type: String, neighbor_pos: Vector3i) -> bool:
	if not static_blocks.has(neighbor_pos):
		return false
	var nb: String = static_blocks[neighbor_pos]
	if my_type == "glass_pane":
		return nb == "glass_pane"
	if nb == "glass_pane":
		return false
	return true


func _resolve_face_tex(btype: String, face_dir: int) -> String:
	# face_dir: 0=+Y(top), 1=-Y(bot), 2..5=sides
	if btype == "grass":
		if face_dir == 0:
			return "grass_top"
		elif face_dir == 1:
			return "dirt"
		else:
			return "grass_side"
	return btype


func _bake_static_chunk_with_smooth_ao() -> void:
	if _static_mesh_inst != null:
		_static_mesh_inst.queue_free()
	if _static_body != null:
		_static_body.queue_free()
	if _window_root != null:
		_window_root.queue_free()

	# Group triangles by texture key -> 1 surface per texture + 1 concave trimesh collider!
	var surf_tools: Dictionary = {} # tex_key -> SurfaceTool
	var col_faces := PackedVector3Array()

	# 6 Face Definitions: [normal_i, t1_i, t2_i, shade, [4 corner offsets in 0..1], [4 UVs]]
	var face_specs: Array = [
		# 0: +Y Top
		[
			Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 1.00,
			[Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)],
			[Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]
		],
		# 1: -Y Bottom
		[
			Vector3i(0, -1, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 0.62,
			[Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, 0)],
			[Vector2i(-1, 1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
		],
		# 2: -Z North
		[
			Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(0, 1, 0), 0.88,
			[Vector3(1, 1, 0), Vector3(0, 1, 0), Vector3(0, 0, 0), Vector3(1, 0, 0)],
			[Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1)]
		],
		# 3: +Z South
		[
			Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(0, 1, 0), 0.92,
			[Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 0, 1), Vector3(0, 0, 1)],
			[Vector2i(-1, 1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
		],
		# 4: +X East
		[
			Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 1, 0), 0.82,
			[Vector3(1, 1, 1), Vector3(1, 1, 0), Vector3(1, 0, 0), Vector3(1, 0, 1)],
			[Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1)]
		],
		# 5: -X West
		[
			Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 1, 0), 0.84,
			[Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(0, 0, 1), Vector3(0, 0, 0)],
			[Vector2i(-1, 1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
		]
	]

	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var ao_curve: Array[float] = [0.50, 0.68, 0.84, 1.00]

	for cell_var in static_blocks.keys():
		var cell: Vector3i = cell_var
		var btype: String = static_blocks[cell]
		var base_v := Vector3(float(cell.x), float(cell.y), float(cell.z))

		# Glass windows keep solid 1x1x1 physics faces, while their visual mesh is baked as inset non-Z-fighting window panes!
		if btype == "glass_pane":
			for f_idx in range(6):
				var gspec: Array = face_specs[f_idx]
				var gn_i: Vector3i = gspec[0]
				if static_blocks.has(cell + gn_i):
					continue
				var gcorners: Array = gspec[4]
				for idx in [0, 1, 2, 0, 2, 3]:
					col_faces.append(base_v + (gcorners[idx] as Vector3))
			continue

		for f_idx in range(6):
			# Ground slab cells (y == -1) only expose their top walkable surface (y == 0).
			if cell.y == -1 and f_idx != 0:
				continue
			var spec: Array = face_specs[f_idx]
			var n_i: Vector3i = spec[0]
			var nb_cell := cell + n_i
			if _is_face_hidden(btype, nb_cell):
				continue

			var tex_key := _resolve_face_tex(btype, f_idx)
			if not surf_tools.has(tex_key):
				var st_new := SurfaceTool.new()
				st_new.begin(Mesh.PRIMITIVE_TRIANGLES)
				st_new.set_material(McTextures.get_mat(tex_key, true))
				surf_tools[tex_key] = st_new
			var st: SurfaceTool = surf_tools[tex_key]

			var t1: Vector3i = spec[1]
			var t2: Vector3i = spec[2]
			var dir_shade: float = float(spec[3])
			var corners: Array = spec[4]
			var signs: Array = spec[5]
			var nrm := Vector3(float(n_i.x), float(n_i.y), float(n_i.z))

			var v_pos: Array[Vector3] = []
			var v_col: Array[Color] = []
			var ao_vals: Array[int] = []

			for c_i in range(4):
				var sg: Vector2i = signs[c_i]
				var s1 := _is_ao_occluder(nb_cell + t1 * sg.x)
				var s2 := _is_ao_occluder(nb_cell + t2 * sg.y)
				var cn := _is_ao_occluder(nb_cell + t1 * sg.x + t2 * sg.y)
				var ao_lvl: int = 0 if (s1 and s2) else (3 - (int(s1) + int(s2) + int(cn)))
				if tex_key == "glow_lamp":
					ao_lvl = 3
				ao_vals.append(ao_lvl)
				var lum := dir_shade * ao_curve[ao_lvl]
				v_col.append(Color(lum, lum, lum, 1.0))
				v_pos.append(base_v + (corners[c_i] as Vector3))

			# Flip quad diagonal when needed to avoid AO interpolation anisotropy (classic MC fix!)
			var tri_indices: Array = [0, 1, 2, 0, 2, 3] if (ao_vals[0] + ao_vals[2] >= ao_vals[1] + ao_vals[3]) else [1, 2, 3, 1, 3, 0]
			var add_to_trimesh := (cell.y >= 0)
			for idx in tri_indices:
				st.set_normal(nrm)
				st.set_color(v_col[idx])
				st.set_uv(uvs[idx])
				st.add_vertex(v_pos[idx])
				if add_to_trimesh:
					col_faces.append(v_pos[idx])

	var final_mesh := ArrayMesh.new()
	for tk in surf_tools.keys():
		var st_done := surf_tools[tk] as SurfaceTool
		st_done.index()
		st_done.commit(final_mesh)

	_static_mesh_inst = MeshInstance3D.new()
	_static_mesh_inst.name = "StaticCampusChunk"
	_static_mesh_inst.mesh = final_mesh
	add_child(_static_mesh_inst)

	_bake_inset_window_clusters()

	_static_body = StaticBody3D.new()
	_static_body.name = "StaticCampusCollider"
	_static_body.collision_layer = LAYER_STATIC_WORLD
	# Single analytic BoxShape3D for the entire flat y == -1 ground slab ([-21..21] x [-1..0] x [-44..35]),
	# cutting ConcavePolygonShape3D triangle count by >75% for fast Web/Desktop physics!
	var floor_cs := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(42.0, 1.0, 79.0)
	floor_cs.shape = floor_box
	floor_cs.position = Vector3(0.0, -0.5, -4.5)
	_static_body.add_child(floor_cs)

	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(col_faces)
	cs.shape = shape
	_static_body.add_child(cs)
	add_child(_static_body)


func _bake_inset_window_clusters() -> void:
	# Group connected glass_pane cells into individual window MeshInstance3Ds:
	# 1) Recessed 0.14m thin MC glass pane -> ZERO coplanar faces touching brick/plaster sills, lintels, jambs, or floors!
	# 2) Back-face culled outward normals -> front & back faces NEVER overlap each other from any angle!
	# 3) Separate MeshInstance3D positioned at each window's true 3D centroid -> accurate per-window depth sorting!
	_window_root = Node3D.new()
	_window_root.name = "CampusWindows"
	add_child(_window_root)

	var visited: Dictionary = {}
	var dirs6: Array[Vector3i] = [
		Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
		Vector3i(0, 1, 0), Vector3i(0, -1, 0),
		Vector3i(0, 0, 1), Vector3i(0, 0, -1)
	]
	var glass_mat := McTextures.get_mat("glass_pane", false)
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var win_idx := 0

	for cell_var in static_blocks.keys():
		var start_cell: Vector3i = cell_var
		if String(static_blocks[start_cell]) != "glass_pane" or visited.has(start_cell):
			continue

		var cluster: Array[Vector3i] = []
		var queue: Array[Vector3i] = [start_cell]
		visited[start_cell] = true
		while not queue.is_empty():
			var cur: Vector3i = queue.pop_back()
			cluster.append(cur)
			for d in dirs6:
				var nb := cur + d
				if not visited.has(nb) and static_blocks.has(nb) and String(static_blocks[nb]) == "glass_pane":
					visited[nb] = true
					queue.append(nb)

		# Compute true 3D centroid of this window cluster
		var sum_v := Vector3.ZERO
		for c in cluster:
			sum_v += Vector3(float(c.x) + 0.5, float(c.y) + 0.5, float(c.z) + 0.5)
		var centroid := sum_v / float(cluster.size())

		# Determine wall axis: thin along Z if open air exists at +-Z, otherwise thin along X
		var c0 := cluster[0]
		var thin_along_z := (not static_blocks.has(c0 + Vector3i(0, 0, -1))) or (not static_blocks.has(c0 + Vector3i(0, 0, 1)))

		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(glass_mat)

		for c in cluster:
			var bx := float(c.x)
			var by := float(c.y)
			var bz := float(c.z)
			if thin_along_z:
				var z_n := bz + 0.43
				var z_s := bz + 0.57
				# North face (-Z) & South face (+Z), offset relative to window centroid
				var q_north: Array[Vector3] = [
					Vector3(bx + 1.0, by + 1.0, z_n) - centroid,
					Vector3(bx, by + 1.0, z_n) - centroid,
					Vector3(bx, by, z_n) - centroid,
					Vector3(bx + 1.0, by, z_n) - centroid
				]
				var q_south: Array[Vector3] = [
					Vector3(bx, by + 1.0, z_s) - centroid,
					Vector3(bx + 1.0, by + 1.0, z_s) - centroid,
					Vector3(bx + 1.0, by, z_s) - centroid,
					Vector3(bx, by, z_s) - centroid
				]
				for idx in [0, 1, 2, 0, 2, 3]:
					st.set_normal(Vector3(0, 0, -1))
					st.set_uv(uvs[idx])
					st.add_vertex(q_north[idx])
				for idx in [0, 1, 2, 0, 2, 3]:
					st.set_normal(Vector3(0, 0, 1))
					st.set_uv(uvs[idx])
					st.add_vertex(q_south[idx])
			else:
				var x_w := bx + 0.43
				var x_e := bx + 0.57
				# West face (-X) & East face (+X), offset relative to window centroid
				var q_west: Array[Vector3] = [
					Vector3(x_w, by + 1.0, bz) - centroid,
					Vector3(x_w, by + 1.0, bz + 1.0) - centroid,
					Vector3(x_w, by, bz + 1.0) - centroid,
					Vector3(x_w, by, bz) - centroid
				]
				var q_east: Array[Vector3] = [
					Vector3(x_e, by + 1.0, bz + 1.0) - centroid,
					Vector3(x_e, by + 1.0, bz) - centroid,
					Vector3(x_e, by, bz) - centroid,
					Vector3(x_e, by, bz + 1.0) - centroid
				]
				for idx in [0, 1, 2, 0, 2, 3]:
					st.set_normal(Vector3(-1, 0, 0))
					st.set_uv(uvs[idx])
					st.add_vertex(q_west[idx])
				for idx in [0, 1, 2, 0, 2, 3]:
					st.set_normal(Vector3(1, 0, 0))
					st.set_uv(uvs[idx])
					st.add_vertex(q_east[idx])

		var wmesh := ArrayMesh.new()
		st.commit(wmesh)
		var wmi := MeshInstance3D.new()
		wmi.name = "WindowPane_%d" % win_idx
		win_idx += 1
		wmi.mesh = wmesh
		wmi.position = centroid
		wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_window_root.add_child(wmi)


# ---------------------------------------------------------------------------
# 4. Walkable Interior Furnishing: Canteen, Single Dorm, Market!
# ---------------------------------------------------------------------------
func _make_interact_hotspot(pos: Vector3, sz: Vector3, kind: String, meta_data: Dictionary, also_solid: bool = false) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.collision_layer = LAYER_INTERACTABLE | (LAYER_STATIC_WORLD if also_solid else 0)
	sb.add_to_group("interactable")
	sb.set_meta("interact_kind", kind)
	sb.set_meta("interact_data", meta_data)

	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	cs.position = Vector3(0, sz.y * 0.5, 0)
	sb.add_child(cs)
	add_child(sb)
	return sb


func _add_interior_light(pos: Vector3, col: Color, energy: float, rng: float) -> void:
	var ol := OmniLight3D.new()
	ol.position = pos
	ol.light_color = col
	ol.light_energy = energy
	ol.omni_range = rng
	add_child(ol)
	interior_lights.append(ol)


func _furnish_canteen_interior() -> void:
	# Building 1 Interior: X in [-18.0, -7.0] (center -12.5), Z in [6.0, 16.0]
	_add_interior_light(Vector3(-12.5, 3.55, 9.2), Color(1.0, 0.94, 0.80), 1.35, 11.0)
	_add_interior_light(Vector3(-12.5, 3.50, 13.4), Color(1.0, 0.92, 0.78), 1.30, 9.5)

	var canteen := preload("res://scripts/canteen.gd").new()
	add_child(canteen)

	# 2 Open-Kitchen Canteen Chef NPCs behind Stalls 1 & 2 (Z = 14.78 -> zero counter clipping!)
	_canteen_chef_arms.clear()
	for chef_x in [-15.7, -12.5]:
		var chef := VoxelProps.build_canteen_chef_npc()
		chef.position = Vector3(chef_x, 0.0, 14.78)
		add_child(chef)
		var l_arm := chef.get_node_or_null("LadleArm") as Node3D
		if l_arm != null:
			_canteen_chef_arms.append(l_arm)

	# 3 Physical 3D Dishes on the Stainless Pass-Through Serving Windows (X = -15.7, -12.5, -9.3, Y = 1.04, Z = 13.86)
	for stall in GameConfig.CANTEEN_STALLS:
		var sx: float = -12.5 + float(stall["offset_x"])
		var item_id: String = stall["item_id"]
		var price: int = int(stall["price"])
		var hotspot := _make_interact_hotspot(
			Vector3(sx, 1.04, 13.86),
			Vector3(0.96, 0.62, 0.92),
			"canteen_dish",
			{"item_id": item_id, "price": price, "title": stall["stall_title"]}
		)
		var dish_model := VoxelProps.build_food_dish_model(item_id, 1.22)
		hotspot.add_child(dish_model)


func _furnish_dorm_interior() -> void:
	# Building 2 Interior: X in [-4.0, +4.0] (center 0.0), Z in [6.0, 14.0]
	_add_interior_light(Vector3(0.0, 3.55, 8.6), Color(1.0, 0.94, 0.80), 1.25, 9.0)
	_add_interior_light(Vector3(0.0, 3.55, 11.8), Color(1.0, 0.92, 0.76), 1.15, 8.0)

	var dorm := preload("res://scripts/dorm.gd").new()
	add_child(dorm)

	# Solid + Interactable Hotspot exactly matching DormBedVisual (-3.28, 0.0, 12.87)
	_make_interact_hotspot(
		Vector3(-3.28, 0.0, 12.87),
		Vector3(1.38, 0.96, 2.20),
		"dorm_bed",
		{"title": "学生宿舍床铺"},
		true
	)

	# Non-solid Interactable Hotspot + Live Animated 3D Screen on Dorm Study Desk Monitor
	var pc_spot := _make_interact_hotspot(
		Vector3(2.40, 0.78, 13.43),
		Vector3(1.36, 0.62, 0.64),
		"dorm_pc",
		{"title": "宿舍电脑 · 今日热点"},
		false
	)
	var scr_mi := MeshInstance3D.new()
	scr_mi.name = "DormLiveScreen"
	var qm := QuadMesh.new()
	qm.size = Vector2(0.70, 0.36)
	scr_mi.mesh = qm
	scr_mi.position = Vector3(0.0, 0.31, 0.241) # World (2.40, 1.09, 13.671), flush on monitor front
	scr_mi.rotation.y = PI
	scr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var smat := ShaderMaterial.new()
	smat.shader = preload("res://scripts/dorm_screen.gdshader")
	scr_mi.material_override = smat
	pc_spot.add_child(scr_mi)


func is_near_checkout(pos: Vector3) -> bool:
	return is_instance_valid(_market_npc_node) and pos.distance_squared_to(_market_npc_node.global_position) < 25.0


func _furnish_market_interior() -> void:
	_add_interior_light(Vector3(12.5, 3.55, 8.8), Color("fff6e6"), 1.15, 10.5)
	_add_interior_light(Vector3(12.5, 3.55, 13.8), Color("eafffa"), 1.25, 10.0)
	var market := preload("res://scripts/market.gd").new()
	add_child(market)
	# Checkout is centered at Z=7.78 (depth 0.86 -> back at 8.21). Cashier stands at Z=8.88 so scanner arm never clips counter!
	_make_interact_hotspot(Vector3(12.5, 0.0, 7.78), Vector3(3.04, 1.06, 0.86),
		"market_npc", {"title": "启真超市收银台"}, true)
	var cashier := _make_interact_hotspot(Vector3(12.5, 0.0, 8.88), Vector3(0.84, 2.05, 0.60),
		"market_npc", {"title": "启真超市收银员"}, true)
	_market_npc_node = VoxelProps.build_market_shopkeeper_npc()
	cashier.add_child(_market_npc_node)
	_market_npc_arm = _market_npc_node.get_node("WaveArm")


func _build_campus_signs_and_streetlamps() -> void:
	# Official artwork from https://www.zju.edu.cn/514/listm.htm
	var seal := Sprite3D.new()
	seal.name = "ZJUSeal"
	seal.texture = preload("res://zju_seal.png")
	seal.region_enabled = true
	seal.region_rect = Rect2(65, 41, 180, 180)
	seal.pixel_size = 3.5 / 180.0
	seal.position = Vector3(0, 8, 5.87)
	seal.rotation.y = PI
	seal.double_sided = false
	var mask := ShaderMaterial.new()
	mask.shader = preload("res://scripts/seal.gdshader")
	mask.set_shader_parameter("art", seal.texture)
	seal.material_override = mask
	add_child(seal)
	_make_building_sign(Vector3(-12.5, 4.55, 3.96), "大食堂", Color("fff2ce"))
	_make_building_sign(Vector3(0, 4.55, 3.96), "学生宿舍", Color.WHITE)
	_make_building_sign(Vector3(12.5, 4.55, 3.96), "启真超市", Color.WHITE)

	# Modern Campus Streetlamps along Z = 3.2 (non-overlapping lamp head + solid pole collision!)
	var pole_col := Color(0.22, 0.24, 0.28)
	var base_col := Color(0.16, 0.18, 0.22)
	for lx in [-17.5, -8.5, -3.5, 3.5, 8.5, 17.5]:
		VoxelProps.add_part(self, Vector3(lx, 0.12, 3.20), Vector3(0.26, 0.24, 0.26), base_col) # Plinth Y in [0.00, 0.24]
		VoxelProps.add_part(self, Vector3(lx, 2.02, 3.20), Vector3(0.14, 3.56, 0.14), pole_col) # Pole Y in [0.24, 3.80]
		VoxelProps.add_part(self, Vector3(lx, 3.86, 2.86), Vector3(0.20, 0.12, 0.84), pole_col) # Arm Y in [3.80, 3.92]
		VoxelProps.add_part(self, Vector3(lx, 3.77, 2.62), Vector3(0.28, 0.06, 0.44), base_col) # Hood Y in [3.74, 3.80]
		VoxelProps.add_part(self, Vector3(lx, 3.72, 2.62), Vector3(0.24, 0.04, 0.38), Color(1.0, 0.95, 0.80), 2.4) # Lens Y in [3.70, 3.74]

		var lamp_sb := StaticBody3D.new()
		lamp_sb.collision_layer = LAYER_STATIC_WORLD
		lamp_sb.position = Vector3(lx, 1.95, 3.20)
		var lamp_cs := CollisionShape3D.new()
		var lamp_cyl := CylinderShape3D.new()
		lamp_cyl.radius = 0.15
		lamp_cyl.height = 3.90
		lamp_cs.shape = lamp_cyl
		lamp_sb.add_child(lamp_cs)
		add_child(lamp_sb)

		var sl := OmniLight3D.new()
		sl.position = Vector3(lx, 3.52, 2.62)
		sl.light_color = Color(1.0, 0.91, 0.72)
		sl.light_energy = 1.8
		sl.omni_range = 14.0
		sl.visible = false
		add_child(sl)
		street_lights.append(sl)


func _make_building_sign(pos: Vector3, txt: String, col: Color) -> void:
	var lbl := Label3D.new()
	lbl.position = pos
	lbl.rotation_degrees = Vector3(0, 180, 0)
	lbl.text = txt
	lbl.font_size = 46
	lbl.outline_size = 3
	lbl.double_sided = false
	lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	lbl.modulate = col
	lbl.pixel_size = 0.014
	add_child(lbl)


# ---------------------------------------------------------------------------
# 6. True 1x1x1 MC Block Placement, Removal, MC Crack Overlays & Traps!
# ---------------------------------------------------------------------------
func is_inside_build_zone(cell: Vector3i) -> bool:
	return (
		cell.x >= GameConfig.BUILD_MIN_X and cell.x <= GameConfig.BUILD_MAX_X
		and cell.z >= GameConfig.BUILD_MIN_Z and cell.z <= GameConfig.BUILD_MAX_Z
		and cell.y >= 0 and cell.y <= GameConfig.BUILD_MAX_Y
		and static_blocks.get(Vector3i(cell.x, -1, cell.z), "") == "grass"
	)


func can_place_player_block(cell: Vector3i, player_pos: Vector3, is_solid_block: bool) -> bool:
	if not is_inside_build_zone(cell):
		return false
	if static_blocks.has(cell) or player_blocks.has(cell):
		return false
	if is_solid_block:
		# Prevent trapping the player inside the newly placed 1x1x1 block!
		var b_min := Vector3(float(cell.x), float(cell.y), float(cell.z))
		var b_max := b_min + Vector3.ONE
		var p_min := player_pos + Vector3(-0.34, 0.05, -0.34)
		var p_max := player_pos + Vector3(0.34, 1.72, 0.34)
		var overlaps := (
			p_min.x < b_max.x and p_max.x > b_min.x
			and p_min.y < b_max.y and p_max.y > b_min.y
			and p_min.z < b_max.z and p_max.z > b_min.z
		)
		if overlaps:
			return false
	return true


func place_player_block(cell: Vector3i, item_id: String) -> bool:
	if not is_inside_build_zone(cell) or static_blocks.has(cell) or player_blocks.has(cell):
		return false
	if GameConfig.ITEMS.get(item_id, {}).get("kind", "") != "block":
		return false

	var cfg: Dictionary = GameConfig.ITEMS[item_id]
	var is_solid := bool(cfg["solid"])
	var max_hp := float(cfg["hp"])
	var world_center := Vector3(float(cell.x) + 0.5, float(cell.y), float(cell.z) + 0.5)

	var root_node := StaticBody3D.new()
	root_node.add_to_group("player_block")
	root_node.set_meta("grid_cell", cell)
	var cs := CollisionShape3D.new()
	if is_solid:
		root_node.collision_layer = LAYER_PLAYER_BLOCK
		cs.shape = _solid_block_shape
		cs.position = Vector3(0, 0.5, 0)
	else:
		# Non-blocking traps still have layer 4 so player can right-click dismantle or shoot C4!
		root_node.collision_layer = LAYER_INTERACTABLE
		cs.shape = _trap_block_shape
		cs.position = Vector3(0, 0.24, 0)
	root_node.add_child(cs)

	root_node.position = world_center
	_player_blocks_root.add_child(root_node)

	if item_id == "wire_trap":
		root_node.add_child(VoxelProps.build_wire_trap_model())
		_trap_cells[cell] = true
	elif item_id == "c4_bomb":
		root_node.add_child(VoxelProps.build_c4_model())
		_trap_cells[cell] = true
	else:
		VoxelProps.add_tex_part(root_node, Vector3(0, 0.5, 0), Vector3.ONE, cfg["tex_top"], cfg["tex_side"], cfg["tex_bot"])

	# Crack Damage Overlay Shell (shared mesh)
	var crack_mi := MeshInstance3D.new()
	crack_mi.mesh = _solid_crack_mesh if is_solid else _trap_crack_mesh
	crack_mi.position = Vector3(0, 0.5 if is_solid else 0.25, 0)
	crack_mi.visible = false
	crack_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_node.add_child(crack_mi)

	player_blocks[cell] = {
		"cell": cell,
		"id": item_id,
		"hp": max_hp,
		"max_hp": max_hp,
		"solid": is_solid,
		"root": root_node,
		"crack_mi": crack_mi,
		"crack_stage": 0,
		"cd": 0.15
	}
	return true


func remove_player_block(cell: Vector3i, broken_by_monster: bool = false) -> String:
	if not player_blocks.has(cell):
		return ""
	var entry: Dictionary = player_blocks[cell]
	var item_id: String = entry["id"]
	var wpos := Vector3(float(cell.x) + 0.5, float(cell.y) + 0.5, float(cell.z) + 0.5)
	if is_instance_valid(entry["root"]):
		entry["root"].queue_free()
	player_blocks.erase(cell)
	_trap_cells.erase(cell)

	var col := Color(0.66, 0.30, 0.22) if item_id == "red_brick" else Color(0.58, 0.60, 0.62)
	spawn_voxel_debris(wpos, col, 12 if broken_by_monster else 6)
	if sfx != null:
		sfx.play("block_break" if broken_by_monster else "block_remove", -3.2, randf_range(0.94, 1.06))
	return item_id


func damage_player_block(cell: Vector3i, dmg: float) -> void:
	if not player_blocks.has(cell):
		return
	var entry: Dictionary = player_blocks[cell]
	if String(entry["id"]) == "c4_bomb":
		detonate_c4_at_cell(cell)
		return

	var hp_now: float = float(entry["hp"]) - dmg
	entry["hp"] = hp_now
	if sfx != null:
		sfx.play("block_hit", -7.5, randf_range(0.92, 1.08))

	if hp_now <= 0.0:
		remove_player_block(cell, true)
		return

	set_block_health(cell, hp_now)


func set_block_health(cell: Vector3i, hp_now: float) -> void:
	var entry: Dictionary = player_blocks[cell]
	entry["hp"] = hp_now
	var ratio := hp_now / maxf(1.0, float(entry["max_hp"]))
	var stage := 0
	if ratio < 0.30:
		stage = 3
	elif ratio < 0.58:
		stage = 2
	elif ratio < 0.86:
		stage = 1

	if stage != int(entry["crack_stage"]):
		entry["crack_stage"] = stage
		var cmi: MeshInstance3D = entry["crack_mi"]
		if is_instance_valid(cmi):
			if stage == 0:
				cmi.visible = false
			else:
				cmi.visible = true
				cmi.material_override = McTextures.get_mat("crack_%d" % stage, false)


func detonate_c4_at_cell(cell: Vector3i) -> void:
	if not player_blocks.has(cell):
		return
	var entry: Dictionary = player_blocks[cell]
	if is_instance_valid(entry["root"]):
		entry["root"].queue_free()
	player_blocks.erase(cell)
	_trap_cells.erase(cell)

	var center := Vector3(float(cell.x) + 0.5, float(cell.y) + 0.5, float(cell.z) + 0.5)
	if sfx != null:
		sfx.play("c4_boom", -1.0, randf_range(0.94, 1.05))
	spawn_voxel_debris(center, Color(1.0, 0.45, 0.14), 26)

	var flash := MeshInstance3D.new()
	flash.mesh = _cube_mesh
	flash.material_override = McTextures.get_flat_mat(Color(1.0, 0.50, 0.14), 3.0, 0.65)
	_fx_root.add_child(flash)
	flash.global_position = center
	var tw := _fx_root.create_tween()
	tw.tween_property(flash, "scale", Vector3(8.5, 5.5, 8.5), 0.16)
	tw.tween_callback(flash.queue_free)

	for m in get_tree().get_nodes_in_group("monster"):
		if not is_instance_valid(m) or m.get("is_dead") == true:
			continue
		var mn := m as Node3D
		var d := mn.global_position.distance_to(center)
		if d <= 6.2 and mn.has_method("take_hit"):
			var push := (mn.global_position - center).normalized() * 14.0 + Vector3(0, 6.0, 0)
			mn.take_hit(340.0, push)


func get_blocking_player_cell_near(world_pos: Vector3, radius: float = 0.85) -> Vector3i:
	var gx := int(floor(world_pos.x))
	var gz := int(floor(world_pos.z))
	var best_cell := Vector3i(-999, -999, -999)
	var best_d := radius + 0.65

	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for by in [0, 1]:
				var c := Vector3i(gx + dx, by, gz + dz)
				if player_blocks.has(c) and bool(player_blocks[c]["solid"]):
					var c_pos := Vector2(float(c.x) + 0.5, float(c.z) + 0.5)
					var d := c_pos.distance_to(Vector2(world_pos.x, world_pos.z))
					if d < best_d:
						best_d = d
						best_cell = c
	return best_cell


func is_pos_on_wire_trap(world_pos: Vector3) -> bool:
	var c := Vector3i(int(floor(world_pos.x)), 0, int(floor(world_pos.z)))
	return player_blocks.has(c) and String(player_blocks[c]["id"]) == "wire_trap"


func clear_all_player_blocks() -> void:
	for k in player_blocks.keys():
		var e: Dictionary = player_blocks[k]
		if is_instance_valid(e["root"]):
			e["root"].queue_free()
	player_blocks.clear()
	_trap_cells.clear()


func within_base_reach(pos:Vector3) -> bool:
	if pos.z < 3.0: return false
	var point := Vector2(pos.x,pos.z)
	for footprint in base_footprints:
		if footprint.grow(1.25).has_point(point): return true
	return false


func damage_dorm(amount: float) -> void:
	if dorm_hp <= 0.0:
		return
	dorm_hp = maxf(0.0, dorm_hp - amount)
	dorm_damaged.emit(dorm_hp, dorm_max_hp)
	if dorm_hp <= 0.0:
		dorm_destroyed.emit()


func reset_dorm() -> void:
	dorm_hp = dorm_max_hp
	dorm_damaged.emit(dorm_hp, dorm_max_hp)


# ---------------------------------------------------------------------------
# 7. Active Functional Blocks Tick (Electric Wire, C4) & Debris
# ---------------------------------------------------------------------------
func _init_shared_block_resources_and_pools() -> void:
	_solid_block_shape = BoxShape3D.new()
	_solid_block_shape.size = Vector3.ONE
	_trap_block_shape = BoxShape3D.new()
	_trap_block_shape.size = Vector3(0.9, 0.48, 0.9)
	_solid_crack_mesh = BoxMesh.new()
	_solid_crack_mesh.size = Vector3(1.014, 1.014, 1.014)
	_trap_crack_mesh = BoxMesh.new()
	_trap_crack_mesh.size = Vector3(0.94, 0.50, 0.94)

	_tracer_timers.resize(TRACER_POOL_SIZE)
	for i in TRACER_POOL_SIZE:
		var tmi := MeshInstance3D.new()
		tmi.mesh = _cube_mesh
		tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tmi.visible = false
		_fx_root.add_child(tmi)
		_tracer_pool.append(tmi)
		_tracer_timers[i] = 0.0

	_debris_vel.resize(DEBRIS_POOL_SIZE)
	_debris_life.resize(DEBRIS_POOL_SIZE)
	for i in DEBRIS_POOL_SIZE:
		var dmi := MeshInstance3D.new()
		dmi.mesh = _cube_mesh
		dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dmi.visible = false
		_fx_root.add_child(dmi)
		_debris_pool.append(dmi)
		_debris_vel[i] = Vector3.ZERO
		_debris_life[i] = 0.0

	# Sub-surface WebGL 2 shader warmup cluster inside Home Menu camera frustum (occluded below y=0 grass!)
	_warmup_node = Node3D.new()
	_warmup_node.position = Vector3(-11.0, -0.35, -20.0)
	add_child(_warmup_node)
	var warm_mats := McTextures.prewarm_combat_materials()
	for i in warm_mats.size():
		var wmi := MeshInstance3D.new()
		wmi.mesh = _cube_mesh
		wmi.scale = Vector3.ONE * 0.05
		wmi.position.x = float(i) * 0.08
		wmi.material_override = warm_mats[i]
		wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_warmup_node.add_child(wmi)


func _process(delta: float) -> void:
	if _warmup_node != null:
		_warmup_frames += 1
		if _warmup_frames >= 3:
			_warmup_node.queue_free()
			_warmup_node = null
	_npc_anim_t += delta
	if _market_npc_arm != null and is_instance_valid(_market_npc_arm):
		_market_npc_arm.rotation.x = 0.34 + sin(_npc_anim_t * 2.4) * 0.11
	for idx in range(_canteen_chef_arms.size()):
		var carm := _canteen_chef_arms[idx]
		if carm != null and is_instance_valid(carm):
			carm.rotation.x = 0.30 + sin(_npc_anim_t * 2.1 + float(idx) * 1.7) * 0.10
	_tick_functional_blocks(delta)
	_tick_tracers(delta)
	_tick_debris_particles(delta)


func _tick_functional_blocks(delta: float) -> void:
	if _trap_cells.is_empty():
		return
	var monsters := get_tree().get_nodes_in_group("monster")
	if monsters.is_empty():
		return

	var c4_to_detonate: Array[Vector3i] = []
	var wire_to_wear: Array[Vector3i] = []

	for cell_var in _trap_cells.keys():
		var cell: Vector3i = cell_var
		if not player_blocks.has(cell):
			continue
		var entry: Dictionary = player_blocks[cell]
		var bid: String = entry["id"]
		var bpos := Vector3(float(cell.x) + 0.5, float(cell.y) + 0.5, float(cell.z) + 0.5)

		if bid == "wire_trap":
			var cd_w: float = float(entry["cd"]) - delta
			if cd_w <= 0.0:
				var shocked := 0
				for m in monsters:
					if not is_instance_valid(m) or m.get("is_dead") == true:
						continue
					var mn := m as Node3D
					if Vector2(mn.global_position.x - bpos.x, mn.global_position.z - bpos.z).length() < 0.88:
						if mn.has_method("take_hit"):
							mn.take_hit(12.0, Vector3.ZERO)
						shocked += 1
				if shocked > 0:
					cd_w = 0.50
					spawn_voxel_debris(bpos, Color(0.35, 0.88, 1.0), 3)
					if sfx != null:
						sfx.play("zap_shock", -6.5, randf_range(0.95, 1.08))
					wire_to_wear.append(cell)
			entry["cd"] = cd_w

		elif bid == "c4_bomb":
			for m in monsters:
				if not is_instance_valid(m) or m.get("is_dead") == true:
					continue
				var mn := m as Node3D
				if mn.global_position.distance_to(bpos) < 1.65:
					c4_to_detonate.append(cell)
					break

	for wcell in wire_to_wear:
		damage_player_block(wcell, 3.0)
	for c4cell in c4_to_detonate:
		detonate_c4_at_cell(c4cell)


func spawn_tracer(p0: Vector3, p1: Vector3, col: Color) -> void:
	var d := p0.distance_to(p1)
	if d < 0.3 or _tracer_pool.is_empty():
		return
	var idx := _tracer_cursor
	_tracer_cursor = (_tracer_cursor + 1) % TRACER_POOL_SIZE
	var mi := _tracer_pool[idx]
	mi.material_override = McTextures.get_flat_mat(col, 2.8)
	mi.global_position = (p0 + p1) * 0.5
	mi.scale = Vector3.ONE
	mi.look_at(p1, Vector3.UP)
	mi.scale = Vector3(0.035, 0.035, d)
	mi.visible = true
	_tracer_timers[idx] = 0.045


func _tick_tracers(delta: float) -> void:
	for i in TRACER_POOL_SIZE:
		var rem := _tracer_timers[i]
		if rem > 0.0:
			rem -= delta
			_tracer_timers[i] = rem
			if rem <= 0.0:
				_tracer_pool[i].visible = false


func spawn_voxel_debris(pos: Vector3, col: Color, count: int = 10) -> void:
	if _debris_pool.is_empty():
		return
	if _debris_active > 96:
		count = mini(count, 4)
	var mat := McTextures.get_flat_mat(col, 0.4)
	for _i in range(count):
		var idx := _debris_cursor
		_debris_cursor = (_debris_cursor + 1) % DEBRIS_POOL_SIZE
		if _debris_life[idx] <= 0.0:
			_debris_active += 1
		var mi := _debris_pool[idx]
		mi.scale = Vector3.ONE * randf_range(0.11, 0.22)
		mi.material_override = mat
		mi.global_position = pos + Vector3(randf_range(-0.25, 0.25), randf_range(-0.1, 0.25), randf_range(-0.25, 0.25))
		mi.rotation = Vector3.ZERO
		mi.visible = true
		_debris_vel[idx] = Vector3(randf_range(-4.5, 4.5), randf_range(3.2, 7.2), randf_range(-4.5, 4.5))
		_debris_life[idx] = randf_range(0.38, 0.72)


func _tick_debris_particles(delta: float) -> void:
	if _debris_active <= 0:
		return
	for i in DEBRIS_POOL_SIZE:
		var life := _debris_life[i]
		if life <= 0.0:
			continue
		life -= delta
		if life <= 0.0:
			_debris_life[i] = 0.0
			_debris_pool[i].visible = false
			_debris_active = maxi(0, _debris_active - 1)
			continue
		_debris_life[i] = life
		var n := _debris_pool[i]
		var v := _debris_vel[i]
		v.y -= 22.0 * delta
		n.global_position += v * delta
		if n.global_position.y < 0.08:
			n.global_position.y = 0.08
			v.y = absf(v.y) * 0.35
			v.x *= 0.7
			v.z *= 0.7
		_debris_vel[i] = v
		n.rotation.x += delta * 6.0
		n.rotation.y += delta * 5.0
