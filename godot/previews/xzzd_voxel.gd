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

# The A+ goose uses a 3-unit voxel pitch and 0.029 world units per unit.
const PITCH := 3.0
const UNIT := 0.029

func brick(at: Vector3, size: Vector3, color: String):
	block(at * PITCH, size * PITCH, color)

func book(label: String, pos: Vector3, width: int, depth: int, color: String, edge: String, rot: Vector3):
	begin()
	var w := width * 0.5
	var d := depth * 0.5
	brick(Vector3.ZERO,Vector3(width,2,depth),color)
	# Broad inset page edge and a single square label on the spine.
	for side in [-1,1]:
		brick(Vector3(side*(w+0.01),0,-0.5),Vector3(0.08,1,depth-1),PAPER)
		brick(Vector3(side*(w-1.5),0,d),Vector3(1,2,0.08),edge)
	brick(Vector3(0,0,d),Vector3(2,1,0.1),PAPER)
	finish(label,pos*PITCH,rot)

func sheet(id: int, pos: Vector3, roll: float):
	begin()
	brick(Vector3.ZERO,Vector3(2.5,3,0.25),PAPER)
	brick(Vector3(0,0.55,0.15),Vector3(1.5,0.5,0.1),"5096bb")
	brick(Vector3(0.45,-0.65,0.16),Vector3(0.75,0.75,0.12),"ea4138")
	finish("Sheet%d"%id,pos*PITCH,Vector3(5,15,roll))

func build():
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.84
	model.name = "Study"
	begin()
	brick(Vector3.ZERO,Vector3(4,1,2),"8cca32")
	brick(Vector3(0,-0.5,0),Vector3(2,1,2),"489b35")
	finish("Crown",Vector3(-1,45,0),Vector3(0,-15,-6))
	book("Blue",Vector3(0,12.5,0),12,6,"086bc3","004997",Vector3(0,5,-5))
	begin()
	brick(Vector3.ZERO,Vector3(7,3,4),INK)
	for side in [-1,1]:
		brick(Vector3(side*1.15,-0.24,2.03),Vector3(1,1,0.2),"ffbf29")
		brick(Vector3(side*2.15,0.26,2.03),Vector3(1,1,0.2),"ffda58")
	finish("Face",Vector3(0,30,0))
	book("Red",Vector3(-0.35,7.7,0),9,5,"e63343","a71b30",Vector3(0,-15,6))
	book("Slate",Vector3(0.3,5.2,0),7,4,"51627c","273955",Vector3(0,27,-7))
	begin()
	brick(Vector3.ZERO,Vector3(4,1.5,3),"ff7424")
	brick(Vector3(0,-0.75,0),Vector3(2,0.5,2),"cd4319")
	finish("Orange",Vector3(0,9,0),Vector3(0,-14,5))
	begin()
	brick(Vector3.ZERO,Vector3(2,1,2),"81c333")
	finish("Tip",Vector3(0,3.6,0),Vector3(0,30,0))
	sheet(0,Vector3(-6.7,7.5,1),-28)
	sheet(1,Vector3(6.4,9.4,-1),27)
	begin()
	for pos in [Vector3(-5,4,1),Vector3(4.5,3,1),Vector3(-7,10,-1),Vector3(5,6,-1)]:
		brick(pos,Vector3.ONE*0.8,GOLD if pos.x < 0 else "76d4ef")
	finish("Pixels",Vector3.ZERO)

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
		var target := "res://scenes/502.scn" if "--bake-502" in OS.get_cmdline_user_args() else "res://previews/xzzd_voxel.scn"
		err = ResourceSaver.save(packed, target, ResourceSaver.FLAG_COMPRESS)
	if err != OK or "--bake-502" in OS.get_cmdline_user_args():
		quit(err)
		return
	camera = Camera3D.new()
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 63
	camera.far = 650
	camera.position = Vector3(45,58,136)
	camera.look_at(Vector3(0,23,1))
	await capture("xzzd_voxel")
	camera.position = Vector3(0,42,145)
	camera.look_at(Vector3(0,23,0))
	await capture("xzzd_voxel_front")
	var wide := SubViewport.new()
	wide.size = Vector2i(1800,960)
	wide.msaa_3d = Viewport.MSAA_4X
	root.add_child(wide)
	var cam := Camera3D.new()
	wide.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 62
	cam.position = Vector3(55,57,139)
	cam.look_at(Vector3(0,23,0))
	var goose := preload("res://scenes/qizhen_goose.scn").instantiate()
	stage.add_child(goose)
	goose.scale = Vector3.ONE / UNIT
	goose.rotation.y = deg_to_rad(-27)
	goose.position = -cam.global_basis.x * 29
	model.position = cam.global_basis.x * 24
	wide.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await capture("xzzd_scale",wide)
	quit()

func capture(tag: String, view: Viewport = root):
	for f in 6: await process_frame
	await RenderingServer.frame_post_draw
	var pic := view.get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://../screenshots/%s.png" % tag)
	print(out," ",pic.get_size()," ",pic.save_png(out))


