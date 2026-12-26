extends SceneTree

# +Z faces the viewer in the studio; the packed model faces -Z in combat.
const UNIT := 0.079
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

var ink := StandardMaterial3D.new()

func print_line(row:int,x,y,z,w,h,roll:=0.0,pitch:=0.0,column:=-1):
	var width := 1.0 if row==0 else (0.5 if row==7 else 1.0/3)
	var rot := Basis(Vector3.RIGHT,deg_to_rad(pitch))*Basis(Vector3.BACK,deg_to_rad(roll))
	for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		surface.set_uv(Vector2((uv.x if column<0 else (column+uv.x)*0.5)*width,(row+uv.y)/8.0))
		surface.set_normal(rot*Vector3.BACK)
		surface.add_vertex((Vector3(x,y,z)+rot*Vector3((uv.x-0.5)*w,(0.5-uv.y)*h,0))*UNIT)

func build():
	model.name="Course"
	model.rotation.y=PI
	material.vertex_color_use_as_albedo=true
	var brass := "e8ac51"
	var wood := "814026"
	var dark := "48252a"
	var cream := "ffe7ad"
	begin()
	block(0,9,0,14,11,9,dark)
	for i in 7:
		block(0,4.6+i*1.46,0,14.2,1.39,9.1,wood if i%2 else "934e2c")
	for side in [-1,1]:
		for z in [-4.55,4.55]:
			block(side*6.65,9,z,0.68,11,0.82,brass)
			for y in [4,14]:
				block(side*6.65,y,z,1.65,1.65,1.6,brass)
				block(side*6.65,y,z+0.83,0.44,0.44,0.16,wood)
		block(side*4.95,5.65,4.78,1.55,1.55,0.62,dark)
		block(side*4.95,5.65,5.18,1.16,1.16,0.52,"478cca" if side<0 else "ef4533")
		for y in [3.9,14.1]:
			block(0,y,side*4.66,12,0.54,0.75,brass)
			block(side*6.95,y,0,0.58,0.54,8,brass)
	block(0,10,4.85,12,6.6,0.7,brass)
	block(0,10,5.21,11.5,6.05,0.55,dark)
	for i in 3:
		var x := (i-1)*3.74
		block(x,10,5.68,3.48,2.8,1.6,"fff4dc")
		for side in [-1,1]:
			block(x,10+side*2.07,5.66,3.48,1.5,1.26,"e6c996",side*-24)
			block(x,10+side*2.1,6.32,0.88,0.54,0.2,"d84a36" if i==2 else "e59538",side*-24)
	block(0,5.6,4.88,7,1.65,0.7,brass)
	block(0,5.6,5.25,6.4,0.94,0.4,dark)
	block(0,4.54,6.79,4.2,0.22,3.5,"ff9981",36)
	block(0,15.45,0,12.3,2.15,6.8,wood)
	block(0,16.1,3.75,12.6,3.7,1.4,brass)
	block(0,16.1,4.49,12,3.05,0.24,dark)
	for i in 10:
		for y in [14.59,17.61]:
			block(i*1.24-5.58,y,4.7,0.32,0.32,0.24,"fff18a")
	for i in 3:
		block((i-1)*3.78,19.06,0,3.05,6.5,0.56,"dfa154",0,-18*(i-1))
		block((i-1)*3.78,19.06,0.3,2.73,6.18,0.12,"ffda88",0,-18*(i-1))
	block(7.54,9,0,1.25,3.1,3.1,brass)
	block(8.25,9,0,0.65,2,2,wood)
	finish("Cabinet")
	begin(Vector3(8.7,9,0))
	block(8.7,11.7,0,0.65,6,0.68,"85848a")
	block(8.7,14.85,0,1.83,1.85,1.83,"373139")
	block(9.18,15.27,0.91,0.57,0.52,0.13,"a89b89")
	finish("Lever")
	for side in [-1,1]:
		begin(Vector3(side*4.5,3.6,0))
		block(side*4.5,2.48,0,1.6,2.3,1.73,"52464a")
		for y in [1.98,2.81]:
			block(side*4.5,y,0,1.97,0.36,1.97,"91857d")
		block(side*4.5,0.88,0.6,3.36,1.45,4.22,wood)
		block(side*4.5,0.28,0.6,3.51,0.5,4.4,brass)
		finish("Left" if side<0 else "Right")
	ink.albedo_texture=ImageTexture.create_from_image(Image.load_from_file("res://previews/course_text.png"))
	ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	begin()
	surface.set_material(ink)
	print_line(0,0,16.1,4.66,11.32,2.32)
	for i in 3:
		print_line([3,1,2][i],(i-1)*3.74,10,6.52,3.32,1.98)
		for j in 2:
			print_line(i+4,(i-1)*3.78+(1-2*j)*(i-1)*0.42,19.06+(1-2*j)*1.14,0.45,2.22,2.22,-18*(i-1),0,j)
	print_line(7,0,4.68,6.89,4,1.8,0,-54)
	finish("Text")

func render():
	build()
	var packed := PackedScene.new()
	var err := packed.pack(model)
	if err == OK:
		err = ResourceSaver.save(packed,"res://scenes/course.scn",ResourceSaver.FLAG_COMPRESS)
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
	model.get_node("Left").rotation.x=-0.38
	model.get_node("Right").rotation.x=0.38
	model.get_node("Lever").rotation.x=0.42
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.25
	cam.position = Vector3(2.65,2.46,5.3)
	cam.look_at(Vector3(0,0.9,0.06))
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../screenshots/course.png")
	var result := root.get_texture().get_image().save_png(path)
	quit(result)
