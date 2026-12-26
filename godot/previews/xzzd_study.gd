extends SceneTree

# A stack of spinning textbooks, authored in local voxel units.
const INK := "102544"
const GOLD := "ffbf39"
const PAPER := "fff1cb"
var stage: Node3D
var camera: Camera3D
var model := Node3D.new()
var cube := BoxMesh.new().surface_get_arrays(0)
var surface: SurfaceTool
var material := StandardMaterial3D.new()

func _initialize():
	call_deferred("render_study")

func begin():
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)

func block(pos: Vector3, size: Vector3, color: String):
	surface.set_color(Color(color).srgb_to_linear())
	for id in cube[Mesh.ARRAY_INDEX]:
		surface.set_normal(cube[Mesh.ARRAY_NORMAL][id])
		surface.add_vertex(pos + cube[Mesh.ARRAY_VERTEX][id]*size)

func finish(label: String, pos: Vector3, rot := Vector3.ZERO):
	surface.index()
	var part := MeshInstance3D.new()
	part.mesh = surface.commit()
	part.name = label
	part.position = pos
	part.rotation_degrees = rot
	model.add_child(part)
	part.owner = model

func book(label: String, pos: Vector3, width: float, height: float, color: String, edge: String, rot: Vector3):
	begin()
	var depth := width * 0.61
	var h := height * 0.5
	var w := width * 0.5
	var d := depth * 0.5
	var cover := minf(1.0,height*0.24)
	for sign_y in [-1,1]:
		block(Vector3(0,sign_y*(h-cover*0.5),0),Vector3(width,cover,depth),color)
	block(Vector3(0,0,0),Vector3(width-1,height-2*cover,depth-1),PAPER)
	block(Vector3(0,0,d-0.58),Vector3(width, height,1.2),color)
	block(Vector3(-w+1,0,d+0.04),Vector3(0.65,height,0.14),edge)
	block(Vector3(w-1.5,0,d+0.04),Vector3(1,height,0.14),edge)
	block(Vector3(0,0,-d+0.47),Vector3(width-1,0.28,0.22),"cbb88c")
	if width >= 14:
		for x in [-w+3,w-3]:
			block(Vector3(x,0,d+0.06),Vector3(0.55,height,0.15),GOLD)
		block(Vector3(0,0,d+0.05),Vector3(width*0.33,height*0.47,0.17),edge)
		for j in 3:
			block(Vector3((j-1)*width*0.087,0,d+0.16),Vector3(width*0.048,0.65,0.14),PAPER)
		block(Vector3(w-0.46,-0.1,0),Vector3(0.15,0.28,depth-1.1),"ccb989")
		block(Vector3(0,h+0.06,0),Vector3(width*0.48,0.17,depth*0.48),edge)
		block(Vector3(0,h+0.2,0),Vector3(width*0.44,0.14,depth*0.39),color)
	finish(label,pos,rot)

func paper(i: int, pos: Vector3, rot: Vector3):
	begin()
	block(Vector3.ZERO,Vector3(5.5,7,0.3),"fff9e6")
	block(Vector3(0,2.4,0.2),Vector3(3.8,0.6,0.16),"287cad")
	for j in 3:
		block(Vector3(-0.3,1.1-j,0.2),Vector3(3.2 if j!=1 else 2.5,0.35,0.16),"8097a9")
	for j in 3:
		block(Vector3(1.1+j*0.5,-2.4+j*0.5,0.3),Vector3(0.65,0.65,0.2),"e93630")
	block(Vector3(0.6,-1.9,0.3),Vector3(0.6,0.6,0.2),"e93630")
	finish("Sheet%d"%i,pos,rot)

func build():
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.84
	model.name = "XueZaiZheDa"
	book("Crown",Vector3(-1,44,0),12,3.4,"83cb35","358c40",Vector3(0,-14,-7))
	book("Blue",Vector3(0,37,0),34,5.8,"086bc3","003d8c",Vector3(0,5,-5))
	begin()
	block(Vector3.ZERO,Vector3(21,8.5,13),INK)
	block(Vector3(0,0,6.4),Vector3(18,6,0.7),"061629")
	for side in [-1,1]:
		for j in 3:
			block(Vector3(side*(2.6+j*1.65),-0.85+j*0.85,6.95),Vector3(1.8,2.1,0.55),"ffc12b")
			block(Vector3(side*(2.6+j*1.65),-0.48+j*0.85,7.26),Vector3(1.7,0.9,0.15),"fffad3")
		block(Vector3(10.5*side,0,0),Vector3(1.3,4.8,6),"164168")
	finish("Face",Vector3(0,30,0))
	book("Red",Vector3(-1,23.8,0),26,5,"df3443","9d1936",Vector3(0,-13,7))
	book("Slate",Vector3(1,17,0),20,4.8,"475975","233551",Vector3(0,26,-9))
	book("Ember",Vector3(-0.6,11.2,0),12,4,"ff7827","ce3a1c",Vector3(0,-18,8))
	begin()
	block(Vector3.ZERO,Vector3(6,2.5,6),"83cb35")
	block(Vector3(0,-1.9,0),Vector3(3,1.4,3),"418e37")
	finish("Tip",Vector3(0,5.2,0),Vector3(0,32,0))
	paper(0,Vector3(-21,20,1),Vector3(12,-18,-29))
	paper(1,Vector3(21,29,-2),Vector3(-12,13,28))
	paper(2,Vector3(13,9,5),Vector3(22,30,-31))
	begin()
	for j in 3:
		var radius := 12+j*5
		for i in 14:
			var a := 1.1*j+PI*0.62+i*0.13
			block(Vector3(cos(a)*radius,10+j*10+0.3*i,sin(a)*radius),Vector3(2.4,0.45,1.8),"a9dfef")
	for i in 14:
		var a := 2.4*i
		var radius := 10+i%5*3
		block(Vector3(cos(a)*radius,5+i*2.6+(-5 if i==10 else 0),sin(a)*radius),Vector3.ONE*(1.5 if i%3==0 else 0.9), GOLD if i%2 else "68d2ea")
	finish("Gust",Vector3.ZERO)


func render_study():
	stage = Node3D.new()
	root.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("304964")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d2e6ff")
	env.ambient_light_energy = 0.62
	env.ssao_enabled = true
	env.ssao_radius = 3
	env.ssao_intensity = 2.2
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	for i in 2:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-52,-35,0) if not i else Vector3(-30,135,0)
		light.light_color = Color("fff2da") if not i else Color("c2e6ff")
		light.light_energy = 0.64 if not i else 0.28
		light.shadow_enabled = not i
		light.directional_shadow_max_distance = 280
		stage.add_child(light)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	floor_mesh.mesh.size = Vector2(1000,1000)
	floor_mesh.material_override = StandardMaterial3D.new()
	floor_mesh.material_override.albedo_color = Color("36536c")
	stage.add_child(floor_mesh)
	build()
	stage.add_child(model)
	var packed := PackedScene.new()
	var err := packed.pack(model)
	if err == OK:
		err = ResourceSaver.save(packed,"res://previews/xzzd.scn",ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		quit(err)
		return
	camera = Camera3D.new()
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 63
	camera.far = 650
	camera.position = Vector3(45,58,136)
	camera.look_at(Vector3(0,23,1))
	await capture("xzzd")
	camera.position = Vector3(0,42,145)
	camera.look_at(Vector3(0,23,0))
	await capture("xzzd_front")
	quit()

func capture(tag: String, view: Viewport = root):
	for f in 6: await process_frame
	await RenderingServer.frame_post_draw
	var pic := view.get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://../screenshots/%s.png" % tag)
	print(out," ",pic.get_size()," ",pic.save_png(out))


