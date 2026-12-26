extends Node3D

# Bake once per room. Work on a tenth-millimetre grid so adjacent parts
# agree on shared edges even when their local coordinate systems differ.
const GRID := 10000.0
const CAMERA_LAYER := 8
var _boxes: Array[AABB] = []
var _colors: Array[Color] = []
var _planes := {}

func block(x: float, y: float, z: float, w: float, h: float, d: float, tint: String) -> void:
	var size := Vector3(w,h,d)
	_boxes.append(AABB(Vector3(x,y,z)-size*0.5,size))
	_colors.append(Color(tint))

func finish(title: String, pos: Vector3, col_size := Vector3.ZERO, col_offset := Vector3.ZERO) -> void:
	for i in _boxes.size():
		var lo := Vector3i(((_boxes[i].position+pos)*GRID).round())
		var hi := Vector3i(((_boxes[i].end+pos)*GRID).round())
		for axis in 3:
			var u := (axis+1)%3
			var v := (axis+2)%3
			var rect := Rect2i(lo[u],lo[v],hi[u]-lo[u],hi[v]-lo[v])
			for side in 2:
				var key := Vector3i(axis,side,hi[axis] if side else lo[axis])
				if not _planes.has(key): _planes[key] = []
				_planes[key].append([rect,_colors[i]])
	_boxes.clear()
	_colors.clear()
	if col_size != Vector3.ZERO:
		barrier(title,pos+Vector3.UP*col_size.y*0.5+col_offset,col_size)

func barrier(title: String, center: Vector3, size: Vector3, layer := 1) -> void:
	var body := StaticBody3D.new()
	body.name = title
	body.position = center
	body.collision_layer = layer
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)

# Keep only the uncovered strips. Later trim takes priority over its backing.
func _cut(parts: Array[Rect2i], cover: Rect2i) -> void:
	for i in range(parts.size()-1,-1,-1):
		var r := parts[i]
		if not r.intersects(cover): continue
		var cut := r.intersection(cover)
		parts.remove_at(i)
		if cut.position.x > r.position.x:
			parts.append(Rect2i(r.position.x,r.position.y,cut.position.x-r.position.x,r.size.y))
		if cut.end.x < r.end.x:
			parts.append(Rect2i(cut.end.x,r.position.y,r.end.x-cut.end.x,r.size.y))
		if cut.position.y > r.position.y:
			parts.append(Rect2i(cut.position.x,r.position.y,cut.size.x,cut.position.y-r.position.y))
		if cut.end.y < r.end.y:
			parts.append(Rect2i(cut.position.x,cut.end.y,cut.size.x,r.end.y-cut.end.y))

func bake_room() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.82
	surface.set_material(mat)
	for key: Vector3i in _planes:
		var faces: Array = _planes[key]
		var back: Array = _planes.get(Vector3i(key.x,1-key.y,key.z),[])
		var normal := Vector3.ZERO
		normal[key.x] = key.y*2-1
		var order := [0,2,1,0,3,2] if key.y else [0,1,2,0,2,3]
		for i in faces.size():
			var parts: Array[Rect2i] = [faces[i][0]]
			for j in range(i+1,faces.size()):
				_cut(parts,faces[j][0])
			for other in back:
				_cut(parts,other[0])
			surface.set_normal(normal)
			surface.set_color(faces[i][1])
			for rect in parts:
				var corners := [rect.position,Vector2i(rect.end.x,rect.position.y),rect.end,Vector2i(rect.position.x,rect.end.y)]
				for n in order:
					var point := Vector3.ZERO
					point[key.x] = key.z
					point[(key.x+1)%3] = corners[n].x
					point[(key.x+2)%3] = corners[n].y
					surface.add_vertex(point/GRID)
	_planes.clear()
	surface.index()
	var fixture := MeshInstance3D.new()
	fixture.name = "Furnishings"
	fixture.mesh = surface.commit()
	fixture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fixture)
