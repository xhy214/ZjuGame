extends Node3D

const IVORY := "f4e2bc"
const DARK := "26374a"
const GOLD := "e7b75c"
const COLORS := ["ad392c","204f80","14735e"]
const ICONS := [
	["0101010","0010100","0000000","1111111","0111110","0011100","0111110"],
	["0000000","1100011","1110111","1110111","1110111","1101011","0001000"],
	["0010100","0100010","1111111","0101010","0101010","0111110","0000000"]
]
var cube := BoxMesh.new()
var shapes: Array[Transform3D] = []
var colors: Array[Color] = []


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.76
	cube.material = mat
	for i in 3:
		var x := (i-1)*12.5
		front(i)
		finish("Facade%d"%i, Vector3(x,0,0))
	tower()
	finish("Pavilion",Vector3.ZERO)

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
	fixture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	add_child(fixture)


func front(i:int):
	var half := 1.0 if i==1 else 1.5
	var span := 10.0 if i==1 else 13.0
	var tint:String = COLORS[i]
	# Layered fascia, tile courses and timber tails.
	block(0,4.98,3.98,span,0.17,0.56,DARK)
	block(0,4.86,3.88,span,0.06,0.38,GOLD)
	block(0,4.02,3.94,span,0.13,0.36,"543c33")
	for j in int(span*2):
		var u := -span/2+0.25+j*0.5
		block(u,5.1,4.38,0.48,0.16,1.64,"35495c" if j%2 else "40566a")
		block(u,5.2,4.38,0.09,0.08,1.7,"617489")
		block(u,3.89,4.35,0.14,0.14,1.12,"895439")
	for side in [-1,1]:
		var px = side*(half+0.5)
		for y in [0.16,0.93,3.03,3.78]:
			block(px,y,4.5,1.09,0.15,1.1,"9b9588" if y<1 else IVORY)
		block(px,3.4,3.91,0.32,0.55,0.2,DARK)
		block(px,3.4,3.8,0.22,0.39,0.08,"ffda83")
		block(px,3.4,3.75,0.035,0.4,0.03,"8c5929")
		block(side*(half-0.04),1.49,4.21,0.08,2.98,0.32,"674231")
		var wx = side*[3.5,2.5,4.0][i]
		var w = [2,1,3][i]
		var bottom := 0.05 if i==2 else 1.0
		for z in [5.39,5.62]:
			for k in range(w*2+1):
				block(wx-w*0.5+k*0.5,(bottom+3)/2,z,0.055,3-bottom,0.06,DARK)
			for y in [bottom,2.48,2.96]:
				block(wx,y,z,w+0.06,0.07,0.08,DARK)
		block(wx,3.09,5.01,w+0.34,0.17,0.5,IVORY)
		if i!=2:
			block(wx,0.96,5.1,w+0.32,0.14,0.85,IVORY)
			block(wx,0.83,4.77,w,0.28,0.43,"925237")
			for n in w*6:
				var bx = wx-w*0.5+n*0.165+0.08
				block(bx,1.03,4.75,0.16,0.18+(n%3)*0.08,0.31,["39704b","628b46","89a653"][n%3])
				if n%3==1: block(bx,1.2,4.69,0.11,0.13,0.12,"ffbc57" if i==0 else "eeeefc")
		if i==1:
			for n in 5:
				block(wx,3.28+n*0.1,4.78,1.25,0.055,0.19,"73513d")
		else:
			for n in (w+1)*2:
				var bx = wx-(w+1)*0.5+0.25+n*0.5
				var cloth := tint if n%2==0 or i==0 else IVORY
				for step in 4:
					block(bx,3.68-step*0.12,4.82-step*0.31,0.5,0.13,0.34,cloth)
				block(bx,3.16,3.83,0.495,0.22,0.09,cloth)
				block(bx,3.06,3.77,0.495,0.045,0.05,GOLD)
		# Pixel badges flank the proximity-based building name.
		for r in 7:
			for c in 7:
				if ICONS[i][r][c]=="1":
					block(side*(half+1.05)+(c-3)*0.085,4.46+(3-r)*0.085,3.94,0.086,0.086,0.08,IVORY)
	block(0,2.95,4.45,2*half,0.1,0.98,"66422f")
	block(0,0.016,5.19,half*1.8,0.03,1.53,tint)
func tower():
	for side in [-1,1]:
		for y in [6.16,9.82]:
			block(side*2.5,y,5.45,1.35,0.26,1.42,"b9b2a2")
		for n in 3:
			block(side*2.5+0.28*(n-1),8,4.96,0.105,3.42,0.12,"dcd4bd")
	for level in 3:
		var width := 8-level*2
		var front_z := 5.0+level
		block(0,10.02+level,front_z,width+0.36,0.17,0.7,DARK)
		block(0,10.16+level,front_z,width+0.3,0.07,0.63,GOLD)
		for n in width*2:
			var bx = -width*0.5+0.25+n*0.5
			block(bx,10.53+level,front_z-0.04,0.09,0.85,0.13,"4b6172")
			block(bx,10.94+level,front_z+0.45,0.48,0.18,1.52,"384e60")
	block(0,13.16,8,4.55,0.26,0.38,DARK)
