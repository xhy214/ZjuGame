extends SceneTree

# One block matches the 3 x 0.029 pitch of the goose and 502.
const UNIT := 0.087
const DARK := "343238"
var model := Node3D.new()
var surface: SurfaceTool
var cube := BoxMesh.new().surface_get_arrays(0)
var material := StandardMaterial3D.new()

func _initialize():
	call_deferred("render")

func begin():
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)

func block(x,y,z,w,h,d,color,angle := 0.0):
	var rot := Basis(Vector3.RIGHT, deg_to_rad(angle))
	surface.set_color(Color(color).srgb_to_linear())
	for id in cube[Mesh.ARRAY_INDEX]:
		surface.set_normal(rot * cube[Mesh.ARRAY_NORMAL][id])
		surface.add_vertex((Vector3(x,y,z) + rot * (cube[Mesh.ARRAY_VERTEX][id] * Vector3(w,h,d))) * UNIT)

func finish(label: String, pivot := Vector3.ZERO):
	surface.index()
	var part := MeshInstance3D.new()
	part.mesh = surface.commit()
	part.position = pivot * UNIT
	part.name = label
	model.add_child(part)
	part.owner = model

const TEAL := "51b8b9"
const TRIM := "307a85"
const IVORY := "fff5d9"
const METAL := "746d68"
const SKIN := "ffce9d"
const HAIR := "482e28"
const RUBBER := "353139"
const DENIM := "406183"
const BAG := "284b72"
const YELLOW := "ffbf30"

func wheel(label: String, z: float):
	begin()
	block(0,0,0,2.1,6,3,RUBBER)
	block(0,0,0,2.1,3,6,RUBBER)
	block(0,0,0,2.1,4.9,4.9,RUBBER)
	for s in [-1,1]:
		block(s*1.07,0,0,0.15,3.7,2.1,METAL)
		block(s*1.07,0,0,0.15,2.1,3.7,METAL)
		block(s*1.18,0,0,0.2,2.8,2.8,"a6a7a1")
		block(s*1.29,0,0,0.2,1.5,1.5,"57565b")
		block(s*1.33,1,0,0.1,0.6,0.65,IVORY)
	finish(label,Vector3(0,3,z))

func basket():
	# Open lattice with two upright textbooks visible between the bars.
	block(0,7.62,9.1,5.2,0.42,3.3,METAL)
	for s in [-1,1]:
		for j in 4:
			block(s*2.52,8.95,7.6+j,0.28,2.75,0.28,METAL)
		for j in 3:
			block(s*2.52,8.35+j*0.91,9.1,0.31,0.26,3.35,METAL)
	for i in 7:
		block((i-3)*0.84,8.95,10.63,0.26,2.8,0.26,METAL)
	for i in 3:
		block(0,8.35+i*0.91,10.64,5.25,0.26,0.28,METAL)
	block(0,10.37,10.65,5.8,0.45,0.46,"948b78")
	block(0,10.37,7.5,5.8,0.45,0.46,"948b78")
	for s in [-1,1]:
		block(s*2.66,10.37,9.1,0.42,0.45,3.2,"948b78")
	block(0.32,9.6,8.35,3.85,3.7,0.82,BAG)
	block(0.32,11.47,8.35,3.5,0.1,0.56,IVORY)
	block(-0.42,9.55,9.55,3.4,3.45,0.92,"bf3e3e")
	block(-0.42,11.31,9.55,3.1,0.1,0.65,IVORY)

func build():
	model.name = "CampusScooter"
	model.rotation.y = PI
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.88
	wheel("Front",7)
	wheel("Rear",-6.6)
	begin()
	block(0,3.05,0,5,0.65,9,TRIM)
	block(0,3.7,0,5.5,0.85,9.8,IVORY)
	block(0,4.22,0,5.5,0.3,9.8,RUBBER)
	block(0,5.65,-4.8,5.4,3.5,6.8,IVORY)
	block(0,7.55,-3.2,5.6,1.5,8.4,RUBBER)
	block(0,7.55,-8.9,5.1,0.46,3.3,METAL)
	block(0,6.55,-9,4.6,0.9,1.0,IVORY)
	block(0,6.7,-9.6,3.6,0.85,0.4,"e34432")
	for s in [-1,1]:
		block(s*1.54,4.9,6.44,0.7,4.5,0.75,"979997",-17)
		block(s*1.62,3,-5.9,0.74,1.3,4.6,"888680")
		block(s*2.74,5.65,-6.53,0.85,2.15,5.4,TEAL)
		block(s*2.74,6.8,-6.53,0.82,0.7,3.4,TEAL)
		block(s*2.7,4.88,-6.53,0.76,0.72,6.5,TRIM)
	block(0,6.5,7.4,3.5,0.75,5.2,TEAL)
	block(0,7,7.3,3.5,0.4,3.6,"79d3c9")
	block(0,7.05,5.1,5.5,7.1,1.35,IVORY,-9)
	block(0,8.7,5.94,3.6,3.4,1.5,TEAL)
	block(0,10.8,5,2.2,3.5,1.8,TRIM)
	block(0,12.02,5.5,10.3,0.58,0.68,RUBBER)
	block(0,12.15,6.15,3.7,2.3,2,TEAL)
	block(0,12.14,7.19,2.58,1.9,0.28,TRIM)
	block(0,12.13,7.4,2.05,1.44,0.28,"ffe091")
	block(0,12.32,7.57,1.57,0.73,0.12,"fffbce")
	for s in [-1,1]:
		block(s*3.36,13.1,5.56,0.36,2.1,0.4,METAL)
		block(s*3.52,14.18,5.56,1.58,1.32,0.55,RUBBER)
		block(s*3.52,14.18,5.27,1.29,1.03,0.08,"b3d5d5")
	basket()
	finish("Frame")
	begin()
	# Student, cream tee, denim, brown shoes and blue canvas schoolbag.
	block(0,9,-1.6,5,2.2,4,DENIM)
	block(0,12.3,-0.8,5.45,5.7,3.9,"f6e2aa",11)
	block(0,15,0,2.6,1.5,2.7,SKIN)
	block(0,12.65,-4.15,5.55,5.8,2.95,BAG,11)
	block(0,12.15,-5.5,4.65,3.4,1.3,DENIM,11)
	block(0,14.8,-4.95,5.6,1.14,1.9,"44729c",11)
	for s in [-1,1]:
		block(s*2.21,9,0.5,2.05,2.14,5.1,DENIM,4)
		block(s*2.21,7.35,2.18,2.05,3.65,2.08,DENIM,-6)
		block(s*2.21,5.95,2.35,2.1,0.59,2.12,"8691a0")
		block(s*2.21,5.12,2.72,2.16,1.23,3.1,"78452d")
		block(s*2.21,4.53,2.72,2.24,0.41,3.23,"49302b")
		block(s*2.03,12.77,1.23,0.8,4.5,0.55,BAG,11)
		block(s*2.03,14.84,-0.54,0.82,0.86,4.22,BAG,11)
		block(s*3.37,13.67,0.49,1.8,2.54,2.45,"fff1c2",21)
		block(s*3.52,12.55,2.1,1.56,1.6,2.33,SKIN,19)
		block(s*3.65,12.16,3.85,1.53,1.4,2.1,SKIN)
		block(s*4.04,12.1,5.4,1.53,1.3,1.55,SKIN)
		block(s*4.04,12.08,6.16,0.96,0.6,0.26,"eda37d")
	finish("Student")
	begin()
	block(0,0,0,5.2,1.28,4.3,TRIM)
	block(0,0.22,-3.95,3.2,0.85,4.7,TEAL,-8)
	block(0,0.7,-7.1,2.4,0.78,2.6,"62c1cf",23)
	block(0,1.42,-9,2.1,0.78,2.2,TEAL,3)
	finish("Scarf",Vector3(0,15.2,-0.16))
	begin()
	# Open helmet and fringe, with a steamed bun held at the mouth.
	block(0,-0.69,0.35,5.66,4.6,5.18,SKIN)
	block(0,-0.6,-1.77,6.15,4.58,2.8,HAIR)
	block(0,0.93,2.91,5.8,1.1,0.53,HAIR)
	block(-1.37,0.42,2.96,0.76,0.91,0.44,HAIR)
	for s in [-1,1]:
		block(s*1.25,-0.86,3,0.53,1.35,0.23,"35272a")
		block(s*2.04,-1.66,2.97,0.8,0.46,0.15,"f49a78")
		block(s*2.89,-0.19,1.86,0.56,2.9,1.43,HAIR)
		block(s*2.97,-1.31,0.99,0.5,1.48,1.15,SKIN)
		block(s*3.1,-1.61,0.2,0.38,2.8,0.62,HAIR)
		block(s*3.15,0.41,-0.56,1.08,3.6,4.3,YELLOW)
		block(s*3.71,-0.11,0.21,0.24,1.25,1.4,"cf7920")
	block(0,1.8,0,7.3,1.7,6.73,YELLOW)
	block(0,2.91,0,6.34,0.85,5.87,"ffd14d")
	block(0,3.53,0,4.93,0.52,4.5,"ffda67")
	block(0,1.22,3.56,7.16,0.68,2.13,"ffcf44")
	block(0,1.8,3.3,5.62,0.62,0.7,"f5a920")
	block(0,-2.55,3.96,2.32,1.21,2.28,"fff6dc")
	block(0,-1.86,3.94,1.78,0.49,1.77,"fffde9")
	for x in [-0.55,0,0.55]:
		block(x,-1.59,4.15,0.19,0.12,0.88,"d9b388")
	finish("Helmet",Vector3(0,18.6,1.06))


	begin()
	block(0,0,0,5.4,2.9,1.44,"c04742")
	block(0,0,0.76,4.78,2.22,0.18,"e6f7df")
	for side in [-1,1]:
		block(side*1.72,1.65,0,1.4,0.62,1.25,YELLOW)
		block(side*1.72,-1.64,0,0.52,0.5,0.62,METAL)
		block(0,0.29*side,0.91,0.18,0.2,0.12,DARK)
	for i in 4:
		var digit: int = [119,37,107,127][i]
		var x: float = [-1.69,-0.7,0.7,1.69][i]
		for j in 3:
			if digit & (1 << (j*3)):
				block(x,0.68-j*0.68,0.91,0.7,0.15,0.12,DARK)
		for j in 2:
			for k in 2:
				if digit & (1 << (1+j*3+k)):
					block(x-0.28+k*0.56,0.34-j*0.68,0.91,0.15,0.66,0.12,DARK)
	finish("Alarm",Vector3(0,19.8,-10.6))
	model.get_node("Alarm").rotation_degrees = Vector3(-6,14,-10)
	begin()
	block(0,0,0,1.5,1.5,1.5,"d3d0be")
	block(0.75,0.72,-1.35,1.15,1.15,1.15,"fff6dc")
	block(-0.63,1.91,-2.9,1.77,1.77,1.77,"ece7d5")
	block(1.32,3.6,-4.18,0.96,0.96,0.96,"fff6e4")
	finish("Dust",Vector3(0,1.15,-10.65))

func render():
	build()
	var packed := PackedScene.new()
	var err := packed.pack(model)
	if err == OK:
		err = ResourceSaver.save(packed,"res://scenes/ebike.scn",ResourceSaver.FLAG_COMPRESS)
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
		light.light_energy = 0.78 if not i else 0.31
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
	block(0,-0.29,0,11,0.58,80,"575661")
	for side in [-1,1]:
		block(side*5.28,0.015,0,0.38,0.06,80,IVORY)
		block(side*6.74,-0.34,0,2.5,0.58,80,"a5c559")
		for z in [-12, -5, 4, 12]:
			block(side*6.6,0.55,z,0.45,1.13,0.47,"83ac48")
			block(side*6.6,0.28,z+0.72,0.42,0.59,0.41,"6a943e")
	finish("DisplayRoad")
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.86
	cam.position = Vector3(4,2.8,4.05)
	cam.look_at(Vector3(0,0.96,-0.08))
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../screenshots/ebike.png")
	var result := root.get_texture().get_image().save_png(path)
	quit(result)
