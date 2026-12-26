extends "res://scripts/interior_fixture.gd"

const NAMES := ["图书馆","金工训练中心","学生活动中心"]
const HUES := ["234361","864438","306052"]
const C := "f3e4c6"
const D := "293747"
const GOLD := "ecb654"
var kind: int

func _ready():
	var hue: String = HUES[kind]
	name = "Hall%d"%kind
	_shell(hue)
	var sign := Label3D.new()
	sign.text = NAMES[kind]
	sign.rotation.y = PI
	sign.font_size = 64
	sign.pixel_size = 0.0074
	sign.outline_size = 3
	sign.double_sided = false
	sign.position = Vector3(0,4.36,-5.065)
	add_child(sign)
	for z in [-2,1.8]:
		block(0,3.93,z,3.7,0.07,0.24,"fff2c7")
	var light := OmniLight3D.new()
	light.position = Vector3(0,3,0)
	light.light_color = Color("ffedc8")
	light.omni_range = 6
	light.light_energy = 1.75
	add_child(light)
	block(0,0.52,0.5,4.8,1.04,1,hue)
	block(0,1.08,0.5,4.96,0.1,1.14,C)
	for i in 15: block(i*0.32-2.24,0.47,-0.025,0.05,0.77,0.05,"ac764a")
	for x in [-2.6,0,2.6]:
		block(x,1.56,3.68,2.39,3.12,0.63,D)
		if kind==0:
			for row in 5:
				block(x,0.2+row*0.57,3.33,2.39,0.06,0.38,"ba8051")
				for k in 12:
					var h := 0.35+0.047*((row+k)%4)
					var bx: float = x-1.02+k*0.184
					block(bx,0.24+row*0.57+h/2,3.31,0.166,h,0.29,["995141","c59f5a","49867a","44689a"][(k+row)%4])
					block(bx,0.32+row*0.57,3.16,0.14,0.043,0.02,C)
		elif kind==1:
			block(x,0.82,3.27,2.31,1.64,0.47,hue)
			for j in 4:
				block(x,0.34+j*0.35,3,2.21,0.27,0.09,"5a6771")
				block(x,0.37+j*0.35,2.93,0.62,0.05,0.07,C)
			for j in 5:
				block(x-0.86+0.43*j,2.29,3.28,0.09,0.83,0.15,GOLD)
				block(x-0.86+0.43*j,2.68,3.26,0.33,0.17,0.17,"aebcca")
		else:
			block(x,1.98,3.31,2.17,1.96,0.12,"ba8960")
			for j in 6:
				var px: float = x-0.69+(j%3)*0.69
				block(px,1.56+floori(j/3.0)*0.86,3.21,0.52,0.69,0.08,C)
				block(px,1.65+floori(j/3.0)*0.86,3.156,0.45,0.4,0.04,["517677","b2886c","58718a"][j%3])
	barrier("Cabinets",Vector3(0,1.55,3.54),Vector3(7.7,3.1,1.15))
	if kind==0:
		for j in 3:
			block(1.3,1.2+j*0.13,0.41,0.69,0.12,0.44,[D,hue,GOLD][j])
	elif kind==1:
		block(0,1.27,0.5,1.6,0.28,0.49,D)
		block(-0.61,1.72,0.5,0.29,0.7,0.44,hue)
		block(0,1.88,0.5,1.16,0.16,0.16,"8396a8")
	else:
		for x in [-1.56,1.56]:
			block(x,1.23,0.5,0.52,0.19,0.39,D)
			block(x,1.48,0.5,0.12,0.35,0.12,GOLD)
			block(x,1.8,0.5,0.48,0.37,0.36,GOLD)
	# Service wings leave the central entrance and both side aisles open.
	for side in [-1,1]:
		var u:float = side*3.5
		if kind==0:
			# Window reading desks and shaded brass lamps.
			block(u,0.81,-2.25,1.08,0.12,1.95,"ae7042")
			for z in [-3.08,-1.42]:
				block(u,0.37,z,0.89,0.75,0.09,"6a4230")
			block(u,0.9,-2.15,0.6,0.06,0.8,C)
			block(u,0.94,-2.15,0.61,0.02,0.023,"af7c48")
			block(u,1.14,-2.94,0.057,0.57,0.057,GOLD)
			block(u,1.41,-2.94,0.44,0.17,0.31,"36816b")
			barrier("Reading",Vector3(u,0.45,-2.25),Vector3(1.08,0.9,1.95))
		elif kind==1:
			# Steel stock and orange machine guards.
			block(u,0.45,-2.4,1.09,0.9,2.26,D)
			block(u,0.96,-2.4,1.15,0.14,2.34,"c87e45")
			for j in 4:
				for k in 3-j:
					block(u+(j-1.5)*0.23,1.12+k*0.19,-2.36,0.21,0.18,1.74,"9caeb5" if k%2 else "667982")
			barrier("Stock",Vector3(u,0.77,-2.4),Vector3(1.15,1.54,2.34))
			for k in 5:
				block(side*(0.96+0.26*k),1.15,0.43,0.12,0.047,0.7,GOLD)
		else:
			# Sports lockers.
			for k in 3:
				var z := -2.98+k*0.69
				block(u,1.04,z,0.8,2.08,0.67,hue if k!=1 else "2b5684")
				for j in 3:
					block(u-side*0.415,1.63+j*0.09,z,0.04,0.035,0.39,D)
				block(u-side*0.43,1,z-0.19,0.056,0.19,0.06,C)
			barrier("Locker",Vector3(u,1.04,-2.3),Vector3(0.8,2.08,2.1))
	if kind==1:
		for x in [-0.39,0.39]:
			block(x,1.51,0.48,0.25,0.19,0.44,"8698a4")
		block(-0.6,1.76,0.25,0.12,0.12,0.08,"78d792")
	finish("Hall",Vector3.ZERO)
	bake_room()

# Use the original campus masonry at one texture tile per metre.
var masonry := {}

func _tile(key:String,x:float,y:float,z:float,w:=1.0,h:=1.0,depth:=1.0):
	if not masonry.has(key): masonry[key]=[]
	masonry[key].append(Transform3D(Basis.from_scale(Vector3(w,h,depth)),Vector3(x,y,z)))

func _shell(hue:String):
	for n in range(-4,5):
		for level in 4:
			var tex := "red_brick" if level==0 else "cream_plaster"
			_tile(tex,n,level+0.5,4.3,1,1,0.4)
			if abs(n)==4 or (abs(n)>=2 and level in [0,3]):
				_tile("red_brick" if abs(n)==4 else tex,n,level+0.5,-4,1,1,0.4)
		for z in range(-4,5):
			_tile("dark_roof",n,4.5,z)
		_tile("dark_roof",n,4.5,-4.75,1,1,0.5)
	barrier("Back",Vector3(0,2,4.3),Vector3(9,4,0.4))
	barrier("Roof",Vector3(0,4.5,-0.25),Vector3(9,1,9.5))
	barrier("Header",Vector3(0,3.5,-4),Vector3(3,1,0.4))
	block(0,3.5,-4,3,1,0.4,"dfdacd")
	for side in [-1,1]:
		for level in 4:
			for j in 8:
				_tile("red_brick" if level==0 else "cream_plaster",side*4.3,level+0.5,-3.30625+j*0.9875,0.4,1,0.9875)
			_tile(["slate","red_brick","red_brick","cream_plaster"][level],side*1.9,level+0.5,-4.59,0.8,1,0.78)
		barrier("Side",Vector3(side*4.3,2,0.15),Vector3(0.4,4,7.9))
		barrier("Window",Vector3(side*3,2,-4),Vector3(3,4,0.4))
		barrier("Pillar",Vector3(side*1.9,2,-4.59),Vector3(0.8,4,0.78))
		var u:float = side*2.92
		for k in 4: block(u-0.61+0.407*k,2,-4.08,0.055,2,0.09,D)
		for y in [1.03,2.45,2.96]: block(u,y,-4.08,1.28,0.075,0.1,D)
		_tile("glass_pane",u,2,-3.98,1.29,2,0.05)
		block(u,1,-4.25,1.37,0.12,0.44,"ddd7c8")
		for y in [0.16,0.94,3.06,3.8]:
			block(side*1.9,y,-4.59,0.88,0.12,0.87,"bbb6aa")
		block(side*1.9,3.42,-5.03,0.28,0.49,0.15,D)
		block(side*1.9,3.42,-5.12,0.17,0.36,0.06,"ffe3a1")
	block(0,4.39,-5.01,6.9,0.8,0.07,hue)
	block(0,4.81,-5.04,9.46,0.055,0.15,"bf995b")
	block(0,4.99,-5,9.52,0.24,0.55,D)
	block(0,4.02,-5,9.31,0.095,0.23,"523d34")
	for j in 19:
		block(j*0.5-4.5,5.16,-4.62,0.48,0.14,1.53,"394b5d")
		block(j*0.5-4.5,5.26,-4.62,0.09,0.08,1.55,"576c7c")
	_tile("dark_roof",0,5.18,0,7.9,0.36,7.68)
	for key in masonry:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		var cube := BoxMesh.new()
		cube.material = McTextures.get_mat(key,false)
		batch.mesh = cube
		batch.instance_count = masonry[key].size()
		for j in batch.instance_count:
			batch.set_instance_transform(j,masonry[key][j])
		var part := MultiMeshInstance3D.new()
		part.multimesh = batch
		add_child(part)
	masonry.clear()
