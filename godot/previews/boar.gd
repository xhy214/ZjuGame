extends SceneTree

# Mesh generator and studio view. Local +Z is the snout, +X the bag side.
const UNIT := 0.087
const COAT := "705448"
const CHEST := "856456"
const BROW := "49352d"
const MANE := "342a27"
const HOOF := "30292a"
const ROPE := "d49b50"
const IVORY := "ffe9ae"
const NAVY := "1d3457"
const BLUE := "365c89"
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

func torso():
	begin()
	block(0,8.2,-0.8,9.4,7.5,14.4,COAT)
	block(0,8.8,2.35,10.2,8.6,7.8,CHEST)
	block(0,9.8,1.1,8.5,8.1,8.1,"8b6b5a")
	block(0,12,-3.3,7.9,1.65,8.1,COAT)
	block(0,5.3,-0.5,7.9,2.7,10.2,"594137")
	block(0,8.3,-7.8,7.8,6.1,2,"63483d")
	for s in [-1,1]:
		block(4.38*s,7.6,-5.4,1.55,6.1,4.8,"73574a")
		block(4.7*s,8.6,2.6,1.5,6.35,4.75,COAT)
		block(4.55*s,11.6,1.8,1.38,2.3,4.75,"8e6b56")
		for patch in [Vector3(5.49,9.4,2.5),Vector3(5.2,7,-6.6),Vector3(5.2,8,-5.8),Vector3(4.72,6.3,-1.7)]:
			block(s*patch.x,patch.y,patch.z,0.14,0.85,0.84,"866657")
	# Swept-back crest. The dark center line stays visible from above.
	block(0,13.45,1.4,2.6,1.2,10,MANE)
	for i in 8:
		var h: float = [1.8,2.45,3.15,2.9,2.35,1.7,1.25,0.9][i]
		block(0,13.55+h/2-i*0.09,5.55-i*1.36,1.62,h+0.52,1.13,MANE,-16)
	# Rope around the shoulders, knotted under the jaw.
	for s in [-1,1]:
		block(3.4*s,13.96,2.6,2.35,0.58,0.65,ROPE)
		block(4.91*s,13.2,2.84,0.72,2.31,0.75,ROPE,-16,33*s)
		block(5.74*s,9.25,4.15,0.6,7.62,0.67,ROPE,-18)
		block(4.86*s,5.09,5.56,0.68,3.03,0.72,ROPE,-9,-45*s)
		block(2.23*s,3.93,5.9,4.1,0.58,0.65,ROPE,0,7*s)
		block(0.57*s,3.16,6.15,0.48,1.62,0.56,ROPE,0,24*s)
	block(0,3.9,6.15,1.3,1,1.05,"b97c36")
	finish("Body")

func satchel():
	begin(Vector3(4.45,12.3,-2.4))
	block(3.25,12.99,-2.6,3.15,0.56,0.94,NAVY)
	block(4.6,12.48,-2.6,1.06,1.35,1.65,NAVY)
	block(5.38,10.76,-2.57,2.35,5.55,6.02,NAVY)
	block(5.3,13.52,-2.57,1.55,0.65,3.91,NAVY)
	block(5.3,13.6,-2.57,1.61,0.39,2.5,"6286a3")
	block(6.35,11.94,-2.57,0.94,2.91,5.65,BLUE)
	block(6.58,9.25,-2.57,1.28,2.12,5.14,"28446d")
	block(7.21,9.64,-2.57,0.28,1.15,4.74,"426d93")
	for side in [-1,1]:
		block(7.4,9.17,-2.57+side*1.57,0.24,0.77,0.45,ROPE)
	# Pixel lettering on the flap, read left to right from +X.
	var rows := ["11111.111.1.1","...1....1.1.1","..1.....1.1.1",".1....1.1.1.1","11111.111.111"]
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "1":
				block(6.86,12.74-0.35*y,-2.57+(6-x)*0.34,0.13,0.36,0.36,"fff1c7")
	finish("Satchel")

func head():
	begin(Vector3(0,9.2,5.2))
	block(0,9.25,7.44,8.55,7.85,5.31,CHEST)
	block(0,12.67,7.45,7.15,1.57,4.5,"957464")
	block(0,9.72,9.51,7.42,5.65,2.32,COAT)
	block(0,6.26,10.54,5.4,2.85,4.38,"50362d")
	block(0,7.86,11.39,5.31,3.23,3.12,"866152")
	block(0,9.45,11.12,4.4,0.56,2.05,"987263")
	block(0,7.41,13.22,4.42,2.97,1.53,"ce8976")
	block(0,7.52,13.95,3.55,3.32,0.5,"e39e83")
	for s in [-1,1]:
		block(s*1.06,7.42,14.27,0.88,1.52,0.31,"552c2b")
		block(s*3.6,7.95,8.92,2.71,4.33,3.51,"79574a")
		block(s*2.34,10.6,10.74,2.23,1.88,0.56,"452627")
		block(s*2.59,10.53,11.04,1.83,1.42,0.31,"f44330")
		block(s*2.4,10.56,11.25,1.02,0.98,0.18,"fff6d9")
		block(s*2.22,11.59,11.12,3.63,0.95,1.09,BROW,0,s*21)
		block(s*4.39,12.95,7.65,1.96,2.8,1.14,BROW,0,-s*29)
		block(s*5.35,13.96,7.65,1.42,1.55,1.11,BROW)
		block(s*4.69,13.14,8.27,1.04,1.62,0.25,"b36c61",0,-s*29)
		# Thick root, stepped elbow and tapered ivory point.
		block(s*3.02,6.82,12.37,1.84,1.22,1.54,"dec38f")
		block(s*3.95,7.48,12.58,1.34,1.58,1.44,IVORY)
		block(s*4.34,8.89,12.53,0.98,1.92,1.04,"fff1c4")
		block(s*4.17,10.12,12.51,0.62,0.94,0.74,"fff7dc")
	finish("Head")
	begin(Vector3(0,7.4,14.35))
	for side in [-1,1]:
		block(side*1.07,7.06,15.18,0.38,0.37,1.95,"ffb6a1",21)
		block(side*1.07,6.6,16.26,0.94,0.97,0.97,"fff0d2")
		block(side*1.07,6.1,17.02,0.54,0.54,0.54,"ffe2c4")
	finish("Breath")
	var breath := model.get_node("Breath") as Node3D
	breath.owner = null
	model.remove_child(breath)
	model.get_node("Head").add_child(breath)
	breath.position -= model.get_node("Head").position
	breath.owner = model

func build():
	model.name = "LaoheBoar"
	model.rotation.y = PI
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.95
	torso()
	satchel()
	head()
	for side in [-1,1]:
		for front in [true,false]:
			var x: float = 3.5*side
			var z := 3.43 if front else -5.48
			begin(Vector3(x,6.1,z))
			block(x,5.01,z,3.2,4.75,3.61,COAT)
			block(x,2.74,z+0.28,2.73,2.72,2.73,"62463a")
			block(x,0.78,z+0.65,2.69,1.56,2.95,HOOF)
			block(x,0.52,z+2.15,0.24,1.01,0.18,"17151a")
			finish(("Front" if front else "Rear")+("L" if side<0 else "R"))
	begin(Vector3(0,9.8,-8.45))
	block(0,9.86,-9.92,0.8,0.85,3.26,COAT)
	block(0,10.56,-11.98,0.8,0.86,2.13,COAT,42)
	block(0,11.66,-13.1,1.14,1.32,2.22,MANE,43)
	block(0,12.56,-13.73,0.86,1.62,0.8,MANE,30)
	finish("Tail")


func render():
	build()
	var packed := PackedScene.new()
	var err := packed.pack(model)
	if err == OK:
		err = ResourceSaver.save(packed,"res://scenes/boar.scn",ResourceSaver.FLAG_COMPRESS)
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
	model.get_node("FrontR").rotation.x = -0.46
	model.get_node("RearR").rotation.x = 0.46
	model.get_node("FrontL").rotation.x = 0.46
	model.get_node("RearL").rotation.x = -0.46
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.78
	cam.position = Vector3(4.6,2.72,4.2)
	cam.look_at(Vector3(0,0.71,0.1))
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../screenshots/boar.png")
	var result := root.get_texture().get_image().save_png(path)
	quit(result)
