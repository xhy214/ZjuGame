extends SceneTree

# +Z faces the viewer in the studio; the packed model faces -Z in combat.
const UNIT := 0.087
const RED := "c55240"
const LINE := "fff3ce"
const EDGE := "8d342c"
const BASE := "583132"
const IRON := "3d3c42"
const DIGITS := [
 ["###","#.#","#.#","#.#","###"],
 [".#.","##.",".#.",".#.","###"],
 ["###","..#","###","#..","###"],
 ["###","..#","###","..#","###"],
 ["#.#","#.#","###","..#","..#"]
]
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

# The profile runs from the lower lip to the raised tail in (z,y) coordinates.
func road(points: Array):
	for i in range(points.size()-1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i+1]
		var center := (a+b)*0.5
		var length := a.distance_to(b)
		var angle := -rad_to_deg((a-b).angle())
		var up := Vector2(-(a-b).y,(a-b).x).normalized()
		var low := center-up*0.57
		block(0,low.y,low.x,12.08,1.2,length+0.28,EDGE,angle)
		block(0,center.y,center.x,12,0.43,length+0.12,RED,angle)
		var mark := center+up*0.236
		for x in [-5.85,-3,0,3,5.85]:
			block(x,mark.y,mark.x,0.17,0.09,length+0.12,LINE,angle)

func build():
	model.name = "TwelveRun"
	model.rotation.y = PI
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.92
	begin()
	road([Vector2(8,5),Vector2(3,4.6),Vector2(0,4),Vector2(-2,4.35),Vector2(-4,5.55),Vector2(-6,7.4),Vector2(-8,8.6),Vector2(-10,8.98),Vector2(-12.5,8.7)])
	block(0,8.78,5.18,11.65,8.78,7.4,BASE)
	block(0,9.12,8.94,11.12,7.85,0.34,"351e26")
	for s in [-1,1]:
		block(s*5.68,5.78,6.68,0.93,1.54,2.06,IRON)
		block(s*5.68,12.72,4.27,0.87,2.5,1.43,IRON)
		# Checkpoint arch and striped hurdle.
		block(5*s,6.19,-1.4,0.32,3.53,0.41,IRON)
		block(s*5.5,15,4.7,0.64,3.55,0.72,IRON)
		block(s*5.5,16.64,4.7,0.93,0.59,0.93,"e6a233")
	block(0,7.95,-1.4,10.45,0.83,0.6,IRON)
	for x in [-4,-2,0,2,4]:
		block(x,7.95,-1.4,1,0.87,0.64,"ffbc35")
	for i in 3:
		var x := (i-1)*4.23-0.86
		block(x,10.46,-9.6,0.27,3.75,0.32,"5a5551")
		block(x+0.99,11.64,-9.6,1.92,1.49,0.36,"b32c26")
		var dx := x+0.99
		if i==0:
			pixels(DIGITS[1],dx-0.43,11.64,-9.38,0.215,LINE)
			dx += 0.4
		pixels(DIGITS[2 if i!=1 else 1],dx,11.64,-9.38,0.215,LINE)
	finish("Track")
	begin()
	var lit := StandardMaterial3D.new()
	lit.vertex_color_use_as_albedo = true
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.set_material(lit)
	for i in 4:
		var x := (i-1.5)*2.29 + (-0.42 if i<2 else 0.42)
		var bits: int = [36,93,119,119][i]
		for j in 3:
			if bits & (1 << (3*j)):
				block(x,10.52-j*1.43,9.21,1.43,0.31,0.1,"ff7451")
		for j in 2:
			for k in 2:
				if bits & (1 << (1+3*j+k)):
					block(x+(k-0.5)*1.35,9.81-1.43*j,9.21,0.31,1.09,0.1,"ff5739")
	for y in [8.52,9.66]:
		block(0,y,9.21,0.42,0.42,0.1,"ff8562")
	finish("Timer")
	begin(Vector3(0,12.6,3.6))
	road([Vector2(11.4,13.05),Vector2(8.0,14.38),Vector2(5.5,14.75),Vector2(3,14.52),Vector2(1.5,13.57)])
	block(0,14.61,7.99,11.88,0.1,0.27,LINE,21.36)
	for lane in 4:
		for j in 5:
			for k in 3:
				if DIGITS[lane+1][j][k]=="#":
					block((lane-1.5)*3+(k-1)*0.49,14.02-(j-2)*0.181,9.74+(j-2)*0.46,0.5,0.11,0.51,LINE,21.36)
	teeth(11.92,-1)
	finish("Upper")
	begin(Vector3(0,5,5))
	road([Vector2(11.3,5.08),Vector2(8,5.02)])
	block(0,4.04,10.98,12,2.23,0.87,RED,12)
	for x in [-5.85,-3,0,3,5.85]:
		block(x,4.04,11.44,0.17,2.25,0.11,LINE,12)
	teeth(5.52,1)
	finish("Lower")
	for s in [-1,1]:
		begin(Vector3(s*5.5,9,9.05))
		for j in 5:
			block(s*(5.94+j*0.85),9+sin(j*1.52)*0.51,9.1-j*0.23,1.05,0.94,0.18,LINE if j%2==0 else "e85b4a",0,0)
		finish("RibbonL" if s<0 else "RibbonR")
		for i in 4:
			var x: float = s*4.18
			var z := 6.55-i*4.7
			var h: float = [4.1,3.75,4.65,7.97][i]
			begin(Vector3(x,h,z))
			block(x,(h+1.32)*0.5,z,1.05,h-1.05,1.13,IRON)
			block(x,1.55,z,1.38,0.92,1.47,"e9dfca")
			block(x,1.04,z+0.44,1.98,1.18,2.83,"a6372d")
			block(x,0.98,z+1.78,1.96,0.7,0.75,LINE)
			block(x,0.33,z+0.61,2.04,0.56,3.25,"fff4dc")
			for k in 2:
				block(x,1.67,z+0.69+k*0.46,1.27,0.12,0.22,LINE)
			finish(("Left" if s<0 else "Right")+str(i))

func teeth(y: float, direction: int):
	for j in 6:
		var x := (j-2.5)*1.94
		block(x,y,10.51,1.65,0.72,1.11,"ffca5e")
		block(x,y+0.53*direction,10.51,1.09,0.54,0.91,"ffdf84")
		block(x,y+0.99*direction,10.51,0.54,0.45,0.65,"fff0bc")

func render():
	build()
	var packed := PackedScene.new()
	var err := packed.pack(model)
	if err == OK:
		err = ResourceSaver.save(packed,"res://scenes/twelve_run.scn",ResourceSaver.FLAG_COMPRESS)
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
	for i in 4:
		var angle := 0.30 * (-1 if i%2 else 1)
		model.get_node("Right"+str(i)).rotation.x = angle
		model.get_node("Left"+str(i)).rotation.x = -angle
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.94
	cam.position = Vector3(4.55,2.76,5.3)
	cam.look_at(Vector3(0,0.73,0.06))
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../screenshots/twelve_run.png")
	var result := root.get_texture().get_image().save_png(path)
	quit(result)
