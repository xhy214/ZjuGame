extends Node3D

# Zijingang south gate, viewed from campus (+Z).
const PITCH := GameConfig.GATE_PITCH
const STONE := "eedec0"
const LIGHT := "fff3d6"
const SAND := "baa78b"
const BRICK := "a34734"
const DARK := "63362f"
const IRON := "25313d"
var beacons: Array[OmniLight3D] = []
var body := StaticBody3D.new()
var cube := BoxMesh.new()
var shapes: Array[Transform3D] = []
var colors: Array[Color] = []


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.76
	cube.material = mat
	name = "ZijingangGate"
	add_child(body)
	for lane in range(-2,3):
		arch(lane*PITCH)
	for i in 6:
		pier((i-2.5)*PITCH)
	for side in [-1,1]:
		wing(side)
	cornice(0,37.4,7.45)
	block(0,8.68,0,14.8,1.66,2.12,BRICK)
	block(0,8.7,1.09,11.56,1.58,0.16,STONE)
	block(0,8.7,1.19,11.18,1.36,0.08,LIGHT)
	cornice(0,15.15,9.5)
	finish("Masonry",Vector3.ZERO)
	var title := Label3D.new()
	title.font = preload("res://fonts/gate_serif_sc.ttf")
	title.font_size = 128
	title.pixel_size = 0.0098
	title.text = "浙 江 大 学"
	title.outline_size = 0
	title.modulate = Color("ae211b")
	title.position = Vector3(0,8.69,1.26)
	title.double_sided = false
	add_child(title)
	approach()
	finish("Approach",Vector3.ZERO)

func block(x: float, y: float, z: float, w: float, h: float, d: float, tint: String) -> void:
	shapes.append(Transform3D(Basis.from_scale(Vector3(w, h, d)), Vector3(x, y, z)))
	colors.append(Color(tint))


func finish(title: String, pos: Vector3) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = cube
	batch.instance_count = shapes.size()
	for i in shapes.size():
		batch.set_instance_transform(i, shapes[i])
		batch.set_instance_color(i, colors[i])
	shapes.clear()
	colors.clear()

	var fixture := MultiMeshInstance3D.new()
	fixture.name = title
	fixture.position = pos
	fixture.multimesh = batch
	if title == "Approach": fixture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	add_child(fixture)



func solid(x:float,y:float,w:float,h:float,d:float):
	var shape := BoxShape3D.new()
	shape.size = Vector3(w,h,d)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = Vector3(x,y,0)
	body.add_child(col)

func cornice(x:float,w:float,y:float):
	block(x,y,0,w,0.18,2.53,SAND)
	block(x,y+0.15,0,w+0.35,0.13,2.78,LIGHT)
	block(x,y+0.3,0,w+0.55,0.18,2.95,STONE)
	block(x,y+0.43,0,w+0.68,0.1,3.06,"615753")

func arch(x:float):
	# Equal-width stepped voussoirs form a continuous, open vault.
	const N := 22
	const START := 3.58
	const R := 2.75
	const STEP := 2*R/N
	for j in N:
		var dx := (j+0.5)*STEP-R
		var sill := START+snappedf(sqrt(R*R-dx*dx),0.125)
		var top := START+snappedf(sqrt(3.17*3.17-dx*dx),0.125)
		var key := absf(dx)<0.26
		if key: top+=0.22
		block(x+dx,(sill+top)/2,0,STEP,top-sill,2.25,LIGHT if key or j%3==1 else STONE)
		block(x+dx,(top+7.36)/2,0,STEP,7.36-top,2.0,BRICK)
	block(x,7.12,1.025,5.5,0.09,0.09,"d68b67")
	solid(x,6.98,5.5,1.26,2)
	# Two wrought iron leaves folded back along the opening.
	for side in [-1,1]:
		var rail_x:float = x+side*2.42
		for i in 8:
			block(rail_x,1.42,0.84-i*0.34,0.075,2.84,0.075,IRON)
			block(rail_x,2.87,0.84-i*0.34,0.12,0.14,0.12,"ae8654")
		for y in [0.21,0.54,2.51]:
			block(rail_x,y,-0.34,0.105,0.09,2.57,IRON)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(x,3.85,3.2)
	lamp.light_color = Color("ffad66") if x==0 else Color("ff7045")
	lamp.light_energy = 3.4
	lamp.omni_range = 8.3
	lamp.visible = false
	add_child(lamp)
	beacons.append(lamp)

func pier(x:float):
	block(x,3.68,0,1.5,7.36,2.0,BRICK)
	solid(x,3.68,1.94,7.36,2.56)
	block(x,0.39,0,1.96,0.78,2.78,"998e81")
	block(x,0.86,0,2.05,0.16,2.88,STONE)
	block(x,1.02,0,1.79,0.16,2.64,SAND)
	block(x,3.37,0,1.94,0.18,2.63,LIGHT)
	block(x,3.54,0,1.76,0.16,2.44,STONE)
	for side in [-1,1]:
		block(x,3.91,side*1.26,1.16,5.62,0.52,STONE)
		block(x,3.91,side*1.55,0.92,5.62,0.13,LIGHT)
		for u in [-0.37,0.37]:
			block(x+u,3.95,side*1.625,0.075,5.24,0.033,"d1c2a9")
	for j in 3:
		block(x,6.76+j*0.14,0,1.27+j*0.2,0.14,3.25+j*0.14,LIGHT if j%2==0 else SAND)
	block(x,7.27,0,1.82,0.16,3.62,STONE)

func wing(side:int):
	var x := side*23.0
	block(x,3.12,0,9.5,6.24,2,BRICK)
	solid(x,3.12,9.5,6.24,2)
	cornice(x,9.5,6.27)
	block(x,0.46,0,9.5,0.92,2.15,SAND)
	for i in 3:
		var u := side*(20.1+2.92*i)
		block(u,3.49,1.05,2.18,3.63,0.16,STONE)
		block(u,3.55,1.16,1.84,3.18,0.1,"253948")
		for k in [-1,0,1]:
			block(u+0.46*k,3.55,1.235,0.067,3.17,0.065,SAND)
		for k in [2.97,4.29]:
			block(u,k,1.24,1.85,0.085,0.065,STONE)
		block(u,1.7,1.17,2.42,0.2,0.56,LIGHT)
	# Restrained brick bond along the side returns.
	for j in 16:
		block(x,1.13+0.32*j,1.008,9.47,0.023,0.012,"c37b5c")
	for j in 2:
		var u := side*(5.03+j*1.37)
		block(u,8.7,1.07,0.18,1.05,0.09,STONE)

func approach():
	# Opaque fog at the back of the arch hides the spawn corridor even at noon.
	var veil := MeshInstance3D.new()
	veil.name = "GateMist"
	var quad := QuadMesh.new()
	quad.size = Vector2(42,7.3)
	veil.mesh = quad
	veil.position = Vector3(0,3.55,-1.04)
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fog := ShaderMaterial.new()
	fog.shader = preload("res://scripts/gate_mist.gdshader")
	veil.material_override = fog
	add_child(veil)
	# Enclose the hidden corridor for high and oblique views.
	block(0,6.58,-4.28,42,0.45,6.55,BRICK)
	for side in [-1,1]:
		block(side*20.68,3.2,-4.28,0.63,6.4,6.55,BRICK)

	for i in range(-2,3):
		var x := i*PITCH
		for j in range(7):
			block(x,0.012,2.1+0.41*j,4.45,0.024,0.18,"c3bcaa")
		for side in [-1,1]:
			var u:float = x+side*2.79
			block(u,0.018,3.71,0.082,0.036,4.47,"e4bd6d")
			block(u,0.27,2.32,0.24,0.54,0.24,IRON)
			block(u,0.57,2.32,0.25,0.12,0.25,"e8b45d")
