extends SceneTree

# +Z faces the viewer in the studio; the packed model faces -Z in combat.
const UNIT := 0.087
const NAVY := "233c5c"
const BLUE := "416da3"
const STEEL := "8796a0"
const DARK := "354257"
const SHELL := "e2e6d9"
const GOLD := "ffbf43"
var model := Node3D.new()
var surface: SurfaceTool
var cube := BoxMesh.new().surface_get_arrays(0)
var material := StandardMaterial3D.new()
var origin := Vector3.ZERO

func _initialize():
	call_deferred("render")

func begin(pivot := Vector3.ZERO):
	origin = pivot
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)

func block(x,y,z,w,h,d,color,pitch := 0.0,roll := 0.0):
	var rot := Basis(Vector3.RIGHT,deg_to_rad(pitch))*Basis(Vector3.BACK,deg_to_rad(roll))
	surface.set_color(Color(color).srgb_to_linear())
	for id in cube[Mesh.ARRAY_INDEX]:
		surface.set_normal(rot*cube[Mesh.ARRAY_NORMAL][id])
		surface.add_vertex((Vector3(x,y,z)-origin+rot*(cube[Mesh.ARRAY_VERTEX][id]*Vector3(w,h,d)))*UNIT)

func finish(label: String):
	surface.index()
	var part := MeshInstance3D.new()
	part.mesh = surface.commit()
	part.name = label
	part.position = origin*UNIT
	model.add_child(part)
	part.owner = model

# Blocks form the glyphs so the lettering also works on the tiny guide cards.
func pixels(rows: Array, x: float, y: float, z: float, step: float, color: String):
	for j in rows.size():
		for i in rows[j].length():
			if rows[j][i] == "#":
				block(x+(i-(rows[j].length()-1)*0.5)*step,y+((rows.size()-1)*0.5-j)*step,z,step*1.015,step*1.015,0.09,color)

func build():
	model.name = "CC98"
	model.rotation.y = PI
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.8
	begin()
	block(0,10,0,11.5,11.4,7.6,BLUE)
	block(0,10,-4.5,10,9.8,2.1,NAVY)
	block(0,10,-5.7,8.5,8.6,1.4,BLUE)
	block(0,4.37,0,11.7,0.72,8.4,NAVY)
	block(0,10.05,4,12.18,11.75,1.16,SHELL)
	block(0,10.05,4.52,12.4,10.62,0.43,"b2bfc4")
	block(0,10,4.77,11.9,11.12,0.42,SHELL)
	block(0,10.7,5.02,10.61,8.75,0.35,STEEL)
	block(0,10.7,5.23,10.15,8.26,0.24,"172439")
	block(0,10.7,5.39,9.52,7.75,0.12,"233146")
	for i in 2:
		block(-4.64+i*1.14,5.5,5.04,0.69,0.5,0.2,"55c495" if i else STEEL)
	block(1,5.51,5.03,1.85,0.36,0.19,DARK)
	block(2.7,5.51,5.03,0.67,0.36,0.19,DARK)
	block(4.41,5.49,5.13,1.18,1.01,0.51,GOLD)
	for s in [-1,1]:
		for j in 3:
			block(s*5.8,13.94-j*0.66,0.55,0.15,0.27,3.7,NAVY)
			block(s*5.07,11.5-j*0.68,-4.7,0.16,0.32,1.22,DARK)
		block(s*5.96,10,0,0.92,2.68,2.7,SHELL)
		block(s*6.51,10,0,0.63,1.68,1.68,DARK)
		block(s*2.8,3.6,0,2.8,0.9,2.8,STEEL)
		block(s*2.8,2.97,0,2.28,0.57,2.32,DARK)
		block(s*3.04,17.67,0.17,0.49,4.73,0.53,DARK,0,-s*36)
		block(s*4.4,19.58,0.17,1.24,1.21,1.21,GOLD)
	block(0,15.97,0,6,0.62,3.1,DARK)
	block(0,17.08,3.13,4.65,2.98,1.36,NAVY)
	block(0,17.1,3.84,4.19,2.55,0.19,BLUE)
	pixels(["###.###","#.#.#.#","###.###","..#.#.#","###.###"],0,17.1,4,0.39,"e6ffff")
	# Power cable with a trailing red connector.
	block(5.46,7.2,-4.56,1.9,0.6,0.65,DARK)
	block(6.71,6.27,-4.56,0.56,2.32,0.65,"bb3936",0,16)
	block(7.48,5.16,-4.56,1.16,0.68,0.72,DARK)
	finish("Monitor")
	begin(Vector3(0,19.1,0))
	pixels(["..#####..",".#.....#.","#..###..#","..#...#..","....#...."],0,20.37,0.25,0.5,"349ace")
	finish("Signal")

	begin()
	var glow := StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo = true
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.set_material(glow)
	pixels(["####.####.####.####","#....#....#..#.#..#","#....#....####.####","#....#.......#.#..#","####.####.####.####"],0,12.48,5.5,0.445,"ff7565")
	pixels(["...#.......#...","...#.......#...","#######.#######","...#.......#...","...#......#.#..","...#.....#...#.","...#....#.....#"],0,9.05,5.5,0.41,"ff7565")
	finish("Screen")

	begin(Vector3(-6.5,10,0))
	block(-7.66,9.15,0.3,1,3.12,1.05,DARK,0,-53)
	block(-9.13,8.02,1.85,1.18,1.04,4.14,STEEL)
	block(-9.14,8.24,4.22,3.98,1.07,2.4,SHELL)
	block(-9.14,7.63,4.22,2.92,0.43,1.82,STEEL)
	# Stepped rind and flesh on a crescent of watermelon.
	for i in 9:
		var edge := absi(i-4)
		var x := -9.14+(i-4)*0.77
		var y := 9.1+maxi(0,edge-1)*0.69
		block(x,y,4.2,0.8,0.85,1.66,"328541")
		block(x,y+0.64,4.2,0.8,0.51,1.69,"b9e36d")
		var h := 12.59-y-0.82
		if h > 0:
			block(x,y+0.82+h/2,4.2,0.8,h,1.63,"fb5247")
		if edge<4 and i%2==1:
			block(x,11.97 if edge==3 else 11.21,5.05,0.32,0.4,0.14,"4d2827")
	finish("MelonArm")

	begin(Vector3(6.5,10,0))
	block(7.87,9.06,0.47,1.04,3.4,1.14,DARK,-18,51)
	block(9.02,7.14,1.1,0.91,2.52,1.02,STEEL)
	block(9,5.7,1.18,2.19,2.24,2.06,SHELL)
	for s in [-1,1]:
		block(9+s*1.08,4.36,1.54,0.75,1.7,1.16,STEEL,-23,s*22)
		block(9+s*1.27,3.57,1.92,0.83,0.72,1.03,SHELL)
	finish("Claw")
	begin(Vector3(0,2.8,0))
	for s in [-1,1]:
		block(s*2.8,2.18,0,1.74,1.23,1.73,"ff8227")
		block(s*2.8,1.36,0,1.1,1.15,1.11,"ffd045")
		block(s*2.8,0.61,0,0.54,0.81,0.52,"ffefae")
	finish("Jets")
	for s in [-1,1]:
		var x: float = s*10.3
		begin(Vector3(x,15.6,0))
		block(x,15.6,0,5.15,3.45,0.57,NAVY)
		block(x,15.6,0.24,4.86,3.18,0.43,"f4f8ee")
		block(x-s*1.45,13.8,0,1.13,0.97,0.47,"edf5f0")
		if s<0:
			pixels([".......#.","..#...##.","#####..#.","..#....#.","......###"],x,15.6,0.54,0.435,NAVY)
		else:
			pixels(["##..##.","#.#.#.#","##..#.#","#.#.#.#","##..##."],x,15.6,0.54,0.49,NAVY)
		finish("Reply" if s<0 else "BD")

func render():
	build()
	var packed := PackedScene.new()
	var err := packed.pack(model)
	if err == OK:
		err = ResourceSaver.save(packed,"res://scenes/cc98.scn",ResourceSaver.FLAG_COMPRESS)
	if err != OK or DisplayServer.get_name() == "headless":
		model.free()
		quit(err)
		return
	root.add_child(model)
	model.rotation.y = 0
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d2e6ff")
	env.ambient_light_energy = 0.52
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	for i in 2:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-52,-35,0) if not i else Vector3(-30,135,0)
		light.light_color = Color("fff2da") if not i else Color("c2e6ff")
		light.light_energy = 0.95 if not i else 0.4
		light.shadow_enabled = not i
		light.directional_shadow_max_distance = 15
		root.add_child(light)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	floor_mesh.mesh.size = Vector2(80,80)
	floor_mesh.material_override = StandardMaterial3D.new()
	floor_mesh.material_override.albedo_color = Color("f8d68d")
	floor_mesh.position.y = -0.055
	root.add_child(floor_mesh)
	begin()
	block(0,-0.38,0,14,0.75,66,"ae8153")
	for side in [-1,1]:
		block(side*7.9,-0.41,0,1.8,0.78,66,"95b74d")
		for z in [-11,-4,3,10]:
			block(side*7.7,0.58,z,0.5,1.2,0.55,"73943b")
			block(side*7.68,0.27,z+0.7,0.55,0.58,0.52,"547a32")
			block(side*5.8,0,z+2,1.1,0.08,1.6,"92673e")
	finish("Trail")
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.78
	cam.position = Vector3(2.95,2.54,5.5)
	cam.look_at(Vector3(0,0.87,0.1))
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../screenshots/cc98.png")
	var result := root.get_texture().get_image().save_png(path)
	quit(result)
