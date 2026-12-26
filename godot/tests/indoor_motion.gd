extends SceneTree
var g

func _initialize():
	call_deferred("run")

func run():
	g = load("res://scenes/main.tscn").instantiate()
	g.storage.path = "res://.godot/indoor_motion.save"
	root.add_child(g)
	for i in 6: await physics_frame
	g._enter_game()
	g._start_new_run()
	g.player.set_physics_process(false)
	g.hud.hide()
	for room in ["ZjuCanteenInterior","ZjuDormInterior"]:
		var mesh = g.world.get_node(room).get_node("Furnishings").mesh
		var arrays = mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var planes := {}
		var bounds: Array[AABB] = []
		for i in range(0, indices.size(),6):
			var face := AABB(points[indices[i]],Vector3.ZERO)
			for j in 6: face = face.expand(points[indices[i+j]])
			bounds.append(face)
			var axis := face.size.min_axis_index()
			var a := (axis+1)%3
			var b := (axis+2)%3
			var key := Vector2i(axis,roundi(face.position[axis]*10000))
			var rect := Rect2i(roundi(face.position[a]*10000),roundi(face.position[b]*10000),roundi(face.size[a]*10000),roundi(face.size[b]*10000))
			if not planes.has(key): planes[key] = []
			for prev in planes[key]: assert(not rect.intersects(prev))
			planes[key].append(rect)
		var hits := 0
		var worst := 0.0
		var last: Vector3
		var cx := -12.5 if room.contains("Canteen") else 0.0
		for angle in 8:
			for step in 81:
				var x := 1.85 if angle%2==0 else -1.85
				if step<28: x *= step/28.0
				var at := Vector3(cx+x,0,6.35+step*0.078)
				var direction := Vector3(sin(angle*PI/4),0,cos(angle*PI/4))
				g.player.global_position = at
				g.player.cam_yaw_node.rotation.y = atan2(-direction.x,-direction.z)
				g.player.cam_pitch_node.rotation.x = -0.08
				g.player._update_camera_and_limbs(1.0/60.0)
				var eye: Vector3 = g.player.camera.global_position
				for box in bounds:
					if box.grow(0.09).has_point(eye):
						if hits<3: print("hit ",eye," ",box)
						hits+=1
						break
				if step: worst=maxf(worst,last.distance_to(eye))
				last=eye
				if angle==0 and DisplayServer.get_name()!="headless": await process_frame
		print(room," quads ",bounds.size()," camera intersections ",hits," worst step ",worst)
		assert(hits==0 and worst<0.5)
	print("INDOOR_MOTION_PASS")
	quit()
