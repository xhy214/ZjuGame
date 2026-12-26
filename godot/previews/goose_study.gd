extends SceneTree

# Standalone design study. Local +Z is the front of the bird.
const WHITE := "fcf9ee"
const COOL := "dbe5ec"
const ORANGE := "ff9327"
const RUST := "c94c18"
var stage: Node3D
var bird: Node3D
var camera: Camera3D
var grid: int
var cells := {}
var level: int
var part: Node3D

func _initialize():
	call_deferred("export_goose" if "--bake-goose" in OS.get_cmdline_user_args() else "render_study")

func box(parent: Node3D, at: Vector3, size: Vector3, color: String):
	var node := MeshInstance3D.new()
	node.mesh = BoxMesh.new()
	node.mesh.size = size
	node.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = 0.9
	node.material_override = mat
	parent.add_child(node)
	return node

func oval(center: Vector3, radius: Vector3, color: String, tilt := 0.0, sweep := 0.0):
	var pad := Vector3(absf(sweep),absf(tilt),0)*radius.z
	var start := Vector3i(((center-radius-pad)/grid).floor())
	var end := Vector3i(((center+radius+pad)/grid).ceil())
	for x in range(start.x,end.x):
		for y in range(start.y,end.y):
			for z in range(start.z,end.z):
				var p := (Vector3(x,y,z)+Vector3.ONE*0.5)*grid-center
				p.y -= p.z*tilt
				p.x -= p.z*sweep
				var q := (p/radius).abs()
				var power := 3.6 if level in [0,3] else 2.35
				if pow(q.x,power)+pow(q.y,power)+pow(q.z,power) <= 1:
					cells[Vector3i(x,y,z)] = color

func bake():
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.89
	st.set_material(mat)
	for cell in cells:
		var center := (Vector3(cell)+Vector3.ONE*0.5)*grid
		for n in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]:
			if cells.has(cell+Vector3i(n)): continue
			var u: Vector3 = Vector3.RIGHT if n.y else Vector3.UP
			var v: Vector3 = u.cross(n)
			var c := Color(cells[cell]).srgb_to_linear()
			for i in [0,1,2,0,2,3]:
				var du := u*(1 if i in [1,2] else -1)
				var dv := v*(1 if i in [2,3] else -1)
				var ao := 1.0
				for d in [du,dv,du+dv]:
					if cells.has(cell+Vector3i(n+d)): ao -= 0.085
				st.set_color(c.darkened(1-ao))
				st.set_normal(n)
				st.add_vertex(center+(n+du+dv)*grid*0.5)
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	part.add_child(mesh)

func group(label: String) -> Node3D:
	var node := Node3D.new()
	node.name = label
	bird.add_child(node)
	return node

func goose(split := false):
	bird = Node3D.new()
	stage.add_child(bird)
	part = group("Body") if split else bird
	cells.clear()
	grid = [4,2,1,3][level]
	oval(Vector3(0,16,-1),Vector3(10,9,16),WHITE,-0.04)
	oval(Vector3(0,19,-15),Vector3(6,4,7),COOL,-0.38)
	oval(Vector3(0,20,8),Vector3(6.7,8,6.7),WHITE)
	for i in 15:
		var t := i/14.0
		var w := 5.0-1.65*t
		oval(Vector3(0,23+t*17,10 if not level else 9+3*t-sin(t*PI)*2),Vector3(w,5,w+0.6),WHITE)
	if level == 3:
		oval(Vector3(0,40.5,12),Vector3(6.1,5.9,6.5),WHITE)
	else:
		oval(Vector3(0,41,13),Vector3(6,6,7),WHITE)
	if split:
		bake()
	for s in [-1,1]:
		var side := "L" if s < 0 else "R"
		if split:
			cells.clear()
			part = group("Wing" + side)
		# Folded shoulders and layered primary feathers.
		oval(Vector3(9*s,18,-2),Vector3(4.8,6,12),COOL,-0.12,-0.15*s)
		if level == 3:
			oval(Vector3(12*s,16.5,-6),Vector3(3,2.6,11),"e1e8f0",-0.18)
			oval(Vector3(12*s,20,-3),Vector3(3.6,3,11),WHITE,-0.16)
		elif level:
			for j in range(3 if level==1 else 5):
				var y := 15+j*(3 if level==1 else 2)
				oval(Vector3((12.8+j*0.18)*s,y,-8+j*1.8),Vector3(2.5,2.0,10-j*0.95),"e9edf0" if j%2 else "f9f8ee",-0.29,-0.17*s)
			oval(Vector3(11*s,20,3),Vector3(3.7,4,6),WHITE,-0.05)
		else:
			oval(Vector3(12*s,19,-6),Vector3(4,4,10),WHITE,-0.2)
		if split:
			bake()
			part = group("Leg" + side)
		# Legs and splayed webs
		var foot := Vector3(5*s,0,1-s*1.5)
		box(part,foot+Vector3(0,6,0),Vector3(3,10,3),"e86a16")
		box(part,foot+Vector3(0,1,2),Vector3(6,2,6),ORANGE)
		box(part,foot+Vector3(0,0.9,6),Vector3(8,1.8,3),ORANGE)
		if level:
			for j in [-1,0,1]:
				box(part,foot+Vector3(3*j,0.8,7.6),Vector3(2,1.6,3-abs(j)),ORANGE)
		if level==2:
			for y in [3,4.5,6]:
				box(part,foot+Vector3(0,y,1.55),Vector3(2.8,0.45,0.3),"ffb63a")
	if split:
		part = bird.get_node("Body")
	else:
		bake()
	# Orange forehead knob and broad bill.
	box(part,Vector3(0,40.4,21),Vector3(7.4,3.0,7),ORANGE)
	box(part,Vector3(0,42.5,19.6),Vector3(5,3.4,3.5),"f37b19")
	box(part,Vector3(0,38.4,21.3),Vector3(6.9,1.3,6.5),RUST)
	if level:
		box(part,Vector3(0,39.85,24.7),Vector3(6.5,2,1.6),"ffad30")
		box(part,Vector3(0,44.2,19.5),Vector3(3.5,1.2,2.6),"ff9924")
		box(part,Vector3(0,38.75,21.3),Vector3(7.15,0.5,7),"833219")
	for s in [-1,1]:
		var eye := Vector3(5.45*s if level==3 else 4.9*s,42,17)
		box(part,eye,Vector3(2.4,2.7,2.4),"281e29")
		box(part,eye+Vector3(0.65*s,0.55,0.95),Vector3(0.9,0.9,0.9),"fffdf3")
		if level:
			box(part,eye+Vector3(0.1*s,1.45,0.1),Vector3(2.5,0.65,3.8),"aebdcc").rotation.x=0.26
			box(part,Vector3(3.72*s,41.1,22.2),Vector3(0.23,0.65,1.4),"99401a")
		if level==2:
			box(part,eye+Vector3(0.6*s,-0.75,0.74),Vector3(1.32,0.65,1.1),"aa4b23")
			if s==1: box(part,Vector3(0,41.97,22.9),Vector3(5,0.19,1.4),"ffb843")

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
	box(stage,Vector3(0,-1,0),Vector3(1000,2,1000),"44667a")
	camera = Camera3D.new()
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 63
	camera.far = 650
	camera.position = Vector3(115,63,92)
	camera.look_at(Vector3(0,23,1))
	# Render each specimen, then put the actual 3D models side by side.
	var models := []
	for i in [0,3,1]:
		level = i
		goose()
		models.append(bird)
		if i == 3: await capture("AB")
		bird.hide()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(2100,780)
	viewport.msaa_3d = Viewport.MSAA_4X
	root.add_child(viewport)
	var wide := Camera3D.new()
	viewport.add_child(wide)
	wide.projection = Camera3D.PROJECTION_ORTHOGONAL
	wide.size = 66
	wide.global_transform = camera.global_transform
	wide.far = 650
	for i in 3:
		models[i].show()
		models[i].position = wide.global_basis.x * (i-1)*59
		var label := Label.new()
		viewport.add_child(label)
		label.text = ["A    粗颗粒","A+    简化版","B    中颗粒"][i]
		label.add_theme_font_size_override("font_size",32)
		label.position = Vector2(i*700+38,26)
		label.add_theme_constant_override("outline_size",6)
		label.add_theme_color_override("font_outline_color",Color("243d53"))
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await capture("compare_AB",viewport)
	quit()

func capture(tag: String, view: Viewport = root):
	for f in 6: await process_frame
	await RenderingServer.frame_post_draw
	var pic := view.get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://../screenshots/goose_%s.png" % tag)
	print(out," ",pic.get_size()," ",pic.save_png(out))


# Run with --headless --script res://previews/goose_study.gd -- --bake-goose
# to rebuild the shared A+ asset. No runtime voxel generation is needed.
func export_goose() -> void:
	stage = Node3D.new()
	root.add_child(stage)
	level = 3
	goose(true)
	var rig := Node3D.new()
	rig.name = "QizhenGoose"
	# The preview faces +Z, the moving enemies face -Z.
	rig.rotation.y = PI
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.9
	for group_node in bird.get_children():
		var pivot := Vector3.ZERO
		var sign_x := -1 if group_node.name.ends_with("L") else 1
		if group_node.name.begins_with("Wing"):
			pivot = Vector3(9 * sign_x, 20, 0)
		elif group_node.name.begins_with("Leg"):
			pivot = Vector3(5 * sign_x, 9, 1 - sign_x * 1.5)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(material)
		for piece in group_node.get_children():
			var arrays: Array = piece.mesh.surface_get_arrays(0)
			var indices = arrays[Mesh.ARRAY_INDEX]
			if indices == null:
				indices = range(arrays[Mesh.ARRAY_VERTEX].size())
			for id in indices:
				if arrays[Mesh.ARRAY_COLOR] != null:
					st.set_color(arrays[Mesh.ARRAY_COLOR][id])
				else:
					st.set_color(piece.material_override.albedo_color.srgb_to_linear())
				st.set_normal(piece.basis * arrays[Mesh.ARRAY_NORMAL][id])
				st.add_vertex((piece.transform * arrays[Mesh.ARRAY_VERTEX][id] - pivot) * 0.029)
		st.index()
		var instance := MeshInstance3D.new()
		instance.name = group_node.name
		instance.mesh = st.commit()
		instance.position = pivot * 0.029
		rig.add_child(instance)
		instance.owner = rig
	var packed := PackedScene.new()
	var result := packed.pack(rig)
	if result == OK:
		result = ResourceSaver.save(packed, "res://scenes/qizhen_goose.scn", ResourceSaver.FLAG_COMPRESS)
	rig.free()
	quit(result)
