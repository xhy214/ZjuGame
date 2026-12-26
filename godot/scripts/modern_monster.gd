extends CharacterBody3D
class_name ModernMonster

const STUDY_SCENE := preload("res://scenes/502.scn")
const COURSE_SCENE := preload("res://scenes/course.scn")
const TRACK_SCENE := preload("res://scenes/twelve_run.scn")
const CC98_SCENE := preload("res://scenes/cc98.scn")
const BOAR_SCENE := preload("res://scenes/boar.scn")
const EBIKE_SCENE := preload("res://scenes/ebike.scn")
const GOOSE_SCENE := preload("res://scenes/qizhen_goose.scn")

signal died(monster: ModernMonster, coins_reward: int, pos: Vector3)

var mtype: String = "cc98_senior"
var is_dead: bool = false

var max_hp: float = 78.0
var hp: float = 78.0
var move_speed: float = 2.85
var attack: float = 12.0
var coins_reward: int = 7
var body_scale: float = 1.0

var player_ref: StudentPlayer = null
var world: CampusVoxelWorld = null
var sfx: SfxManager = null

var model_root: Node3D = null
var arm_l: Node3D = null
var arm_r: Node3D = null
var leg_l: Node3D = null
var leg_r: Node3D = null
var wing_l: Node3D = null
var wing_r: Node3D = null
var _upper_jaw: Node3D
var _lower_jaw: Node3D
var _shoes: Array[Node3D] = []
var _ribbons: Array[Node3D] = []
var _terminal: Node3D
var _claw: Node3D
var _melon: Node3D
var _jets: Node3D
var _signal_icon: Node3D
var _boar_head: Node3D
var _boar_tail: Node3D
var _boar_breath: Node3D
var _boar_bag: Node3D
var _boar_legs: Array[Node3D] = []
var _front_wheel: Node3D
var _rear_wheel: Node3D
var _helmet: Node3D
var _helmet_rest: Vector3
var _scarf: Node3D
var _alarm: Node3D
var _dust: Node3D
var _alarm_rest: Vector3
var _dust_rest: Vector3
var _study: Node3D
var _blue_book: Node3D
var _red_book: Node3D
var _papers: Array[Node3D] = []
var _hp_bg: MeshInstance3D = null
var _hp_fill: MeshInstance3D = null

var _anim_t: float = 0.0
var _atk_cd: float = 0.0
var _swing_t: float = 0.0
var _bark_cd: float = 2.0
var _kb_vel: Vector3 = Vector3.ZERO
var _hit_punch: float = 0.0

static var _capsule_cache: Dictionary = {}


func setup(p_type: String, day_num: int, spawn_pos: Vector3, p_player: StudentPlayer, p_world: CampusVoxelWorld, p_sfx: SfxManager) -> void:
	mtype = p_type
	global_position = spawn_pos
	player_ref = p_player
	world = p_world
	sfx = p_sfx
	add_to_group("monster")

	collision_layer = 2
	collision_mask = CampusVoxelWorld.LAYER_STATIC_WORLD

	var cfg: Dictionary = GameConfig.MONSTERS.get(mtype, GameConfig.MONSTERS["cc98_senior"])
	var day_mult := 1.0 + float(day_num - 1) * 0.12
	max_hp = float(cfg["hp"]) * day_mult
	hp = max_hp
	move_speed = float(cfg["speed"])
	attack = float(cfg["attack"]) * (1.0 + float(day_num - 1) * 0.07)
	coins_reward = int(cfg["coins"])
	body_scale = float(cfg["scale"])

	var cs := CollisionShape3D.new()
	var cap: CapsuleShape3D
	if _capsule_cache.has(mtype):
		cap = _capsule_cache[mtype]
	else:
		cap = CapsuleShape3D.new()
		cap.radius = (0.42 if mtype in ["laohe_boar", "ebike_rider"] else 0.34) * body_scale
		cap.height = (1.35 if mtype in ["qizhen_goose", "laohe_boar"] else 1.76) * body_scale
		if mtype == "course":
			cap.radius = 0.52
		elif mtype == "twelve_run":
			cap.radius = 0.47
			cap.height = 1.42
		elif mtype == "502":
			cap.radius = 0.42 * body_scale
			cap.height = 1.44 * body_scale
		_capsule_cache[mtype] = cap
	cs.shape = cap
	cs.position = Vector3(0, cap.height * 0.5, 0)
	add_child(cs)

	_build_zju_monster_visuals()
	_anim_t = randf() * TAU
	_bark_cd = randf_range(0.7, 2.8)


func setup_preview(kind: String) -> void:
	set_physics_process(false)
	mtype = kind
	body_scale = GameConfig.MONSTERS[kind]["scale"]
	_build_zju_monster_visuals()


func _build_zju_monster_visuals() -> void:
	model_root = Node3D.new()
	model_root.scale = Vector3.ONE * body_scale
	add_child(model_root)

	var top_bar_y := 2.24

	match mtype:
		"course":
			top_bar_y = 1.95
			var machine := COURSE_SCENE.instantiate()
			model_root.add_child(machine)
			leg_l = machine.get_node("Left")
			leg_r = machine.get_node("Right")
			arm_r = machine.get_node("Lever")
		"twelve_run":
			top_bar_y = 1.75
			var track := TRACK_SCENE.instantiate()
			model_root.add_child(track)
			_upper_jaw = track.get_node("Upper")
			_lower_jaw = track.get_node("Lower")
			for side in ["Left","Right"]:
				for pair in 4:
					_shoes.append(track.get_node(side+str(pair)))
			_ribbons = [track.get_node("RibbonL"),track.get_node("RibbonR")]
		"502":
			top_bar_y = 1.8
			_study = STUDY_SCENE.instantiate()
			model_root.add_child(_study)
			_study.scale = Vector3.ONE * 0.029
			_study.rotation.y = PI
			_blue_book = _study.get_node("Blue")
			_red_book = _study.get_node("Red")
			_papers = [_study.get_node("Sheet0"), _study.get_node("Sheet1")]
		"qizhen_goose":
			top_bar_y = 1.68
			var goose := GOOSE_SCENE.instantiate()
			model_root.add_child(goose)
			wing_l = goose.get_node("WingL")
			wing_r = goose.get_node("WingR")
			leg_l = goose.get_node("LegL")
			leg_r = goose.get_node("LegR")

		"laohe_boar":
			top_bar_y = 1.74
			var boar := BOAR_SCENE.instantiate()
			model_root.add_child(boar)
			_boar_head = boar.get_node("Head")
			_boar_breath = boar.get_node("Head/Breath")
			_boar_tail = boar.get_node("Tail")
			_boar_bag = boar.get_node("Satchel")
			for limb in ["FrontL", "RearR", "FrontR", "RearL"]:
				_boar_legs.append(boar.get_node(limb))

		"ebike_rider":
			top_bar_y = 2.28
			var bike := EBIKE_SCENE.instantiate()
			model_root.add_child(bike)
			_front_wheel = bike.get_node("Front")
			_rear_wheel = bike.get_node("Rear")
			_helmet = bike.get_node("Helmet")
			_helmet_rest = _helmet.position
			_scarf = bike.get_node("Scarf")
			_alarm = bike.get_node("Alarm")
			_dust = bike.get_node("Dust")
			_alarm_rest = _alarm.position
			_dust_rest = _dust.position

		"cc98":
			top_bar_y = 2.1
			_terminal = CC98_SCENE.instantiate()
			model_root.add_child(_terminal)
			_claw = _terminal.get_node("Claw")
			_melon = _terminal.get_node("MelonArm")
			_jets = _terminal.get_node("Jets")
			_signal_icon = _terminal.get_node("Signal")

		_:
			# 【赶DDL学长】(White Lab Coat / ZJU Tee + Black Glasses + Blue-Screen Laptop!)
			_build_humanoid_base(Color(0.18, 0.22, 0.32), Color(0.92, 0.94, 0.97))
			# ZJU Blue lanyard & ID badge on chest!
			VoxelProps.add_part(model_root, Vector3(0, 1.20, -0.145), Vector3(0.14, 0.20, 0.02), Color(0.12, 0.42, 0.86))
			# Black-rimmed glasses on head
			VoxelProps.add_part(model_root, Vector3(0, 1.72, -0.25), Vector3(0.44, 0.08, 0.03), Color(0.10, 0.10, 0.12))
			# Glowing Blue-Screen Laptop held forward between hands!
			VoxelProps.add_part(arm_r, Vector3(-0.36, -0.06, -0.56), Vector3(0.46, 0.04, 0.32), Color(0.24, 0.26, 0.30))
			VoxelProps.add_part(arm_r, Vector3(-0.36, 0.14, -0.70), Vector3(0.46, 0.32, 0.04), Color(0.14, 0.46, 0.96), 2.2)

	# Show the health bar only after damage.
	_hp_bg = VoxelProps.add_part(model_root, Vector3(0, top_bar_y, 0), Vector3(0.92, 0.09, 0.05), Color(0.10, 0.12, 0.15))
	_hp_fill = VoxelProps.add_part(model_root, Vector3(0, top_bar_y, 0), Vector3(0.88, 0.11, 0.07), Color(0.94, 0.24, 0.22), 1.4)
	_hp_bg.visible = false
	_hp_fill.visible = false


func _build_humanoid_base(pants_col: Color, shirt_col: Color) -> void:
	leg_l = Node3D.new()
	leg_l.position = Vector3(-0.12, 0.72, 0)
	model_root.add_child(leg_l)
	VoxelProps.add_part(leg_l, Vector3(0, -0.36, 0), Vector3(0.22, 0.72, 0.22), pants_col)

	leg_r = Node3D.new()
	leg_r.position = Vector3(0.12, 0.72, 0)
	model_root.add_child(leg_r)
	VoxelProps.add_part(leg_r, Vector3(0, -0.36, 0), Vector3(0.22, 0.72, 0.22), pants_col)

	VoxelProps.add_part(model_root, Vector3(0, 1.09, 0), Vector3(0.50, 0.74, 0.27), shirt_col)

	var head_mi := MeshInstance3D.new()
	head_mi.mesh = McTextures.make_head_mesh(Vector3(0.48, 0.48, 0.48), "zombie_face", Color(0.18, 0.19, 0.18))
	head_mi.position = Vector3(0, 1.70, 0)
	model_root.add_child(head_mi)

	arm_l = Node3D.new()
	arm_l.position = Vector3(-0.36, 1.38, 0)
	model_root.add_child(arm_l)
	VoxelProps.add_part(arm_l, Vector3(0, -0.10, -0.28), Vector3(0.20, 0.20, 0.64), shirt_col)

	arm_r = Node3D.new()
	arm_r.position = Vector3(0.36, 1.38, 0)
	model_root.add_child(arm_r)
	VoxelProps.add_part(arm_r, Vector3(0, -0.10, -0.28), Vector3(0.20, 0.20, 0.64), shirt_col)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if _atk_cd > 0.0:
		_atk_cd -= delta
	_bark_cd -= delta
	if _bark_cd <= 0.0 and sfx != null:
		_bark_cd = randf_range(4.2, 8.2)
		_play_voice_cue()

	_swing_t = move_toward(_swing_t, 0.0, delta * 4.5)
	_kb_vel = _kb_vel.move_toward(Vector3.ZERO, delta * 24.0)

	if not is_on_floor():
		velocity.y -= 23.0 * delta

	var target_pt := CampusVoxelWorld.DORM_GATE_POS
	var chasing_player := false
	if global_position.z < GameConfig.GATE_EXIT_Z:
		# Cross the arch before turning toward a player on another lane.
		var lane := clampf(roundf(global_position.x / GameConfig.GATE_PITCH),-2,2)
		target_pt = Vector3(lane * GameConfig.GATE_PITCH,0,GameConfig.GATE_EXIT_Z+3.0)
	elif player_ref != null and not player_ref.is_dead:
		var dp := global_position.distance_to(player_ref.global_position)
		if dp < 11.5:
			target_pt = player_ref.global_position
			chasing_player = true

	var to_t := target_pt - global_position
	var flat_to := Vector3(to_t.x, 0.0, to_t.z)
	var flat_dist := flat_to.length()
	var dir := flat_to.normalized() if flat_dist > 0.05 else Vector3(0, 0, 1)

	model_root.rotation.y = lerp_angle(model_root.rotation.y, atan2(-dir.x, -dir.z), delta * 10.0)

	var on_wire := world != null and world.is_pos_on_wire_trap(global_position)
	var spd := move_speed * (0.45 if on_wire else 1.0)

	# Smash any blocking player-built 1x1x1 block with MC Crack progression!
	var probe_pos := global_position + dir * (0.66 * body_scale)
	var block_cell := world.get_blocking_player_cell_near(probe_pos, 0.72) if world != null else Vector3i(-999, -999, -999)

	if block_cell.x > -900:
		velocity.x = _kb_vel.x
		velocity.z = _kb_vel.z
		if _atk_cd <= 0.0:
			_atk_cd = 0.85
			_swing_t = 1.0
			world.damage_player_block(block_cell, attack)
			if randf() < 0.36:
				_play_voice_cue(-2.0, 1.07)
	elif chasing_player and flat_dist <= 1.60 * body_scale and absf(to_t.y) < 1.85:
		velocity.x = _kb_vel.x
		velocity.z = _kb_vel.z
		if _atk_cd <= 0.0:
			_atk_cd = 0.95
			_swing_t = 1.0
			player_ref.take_damage(attack)
			if randf() < 0.45:
				_play_voice_cue(-1.5, 1.08)
	elif world.within_base_reach(global_position) or (not chasing_player and global_position.distance_to(CampusVoxelWorld.DORM_GATE_POS) <= 2.1):
		velocity.x = _kb_vel.x
		velocity.z = _kb_vel.z
		if _atk_cd <= 0.0:
			_atk_cd = 0.95
			_swing_t = 1.0
			world.damage_dorm(attack)
			if randf() < 0.35:
				_play_voice_cue(-2.0, 1.06)
	else:
		velocity.x = dir.x * spd + _kb_vel.x
		velocity.z = dir.z * spd + _kb_vel.z

	move_and_slide()
	_animate_limbs(delta)


func _animate_study() -> void:
	# Only the decorative layers stall. The hitbox and attack clock stay continuous.
	var phase := fposmod(_anim_t, 26.0)
	var t := _anim_t - (phase - 22.0 if phase > 22.0 and phase < 24.0 else 0.0)
	_study.position.y = 0.065 + sin(_anim_t * 0.48) * 0.05
	_study.position.z = -0.16 * sin(PI * _swing_t)
	_blue_book.rotation.y = deg_to_rad(5) + 0.3 * sin(t * 0.5)
	_red_book.rotation.y = deg_to_rad(-15) - 0.4 * sin(t * 0.5)
	_papers[0].position.y = 22.5 + 3 * sin(t)
	_papers[1].position.y = 28.2 - 3 * sin(t)
	_papers[0].rotation.z = -0.49 + 0.3 * cos(t)
	_papers[1].rotation.z = 0.47 - 0.3 * cos(t)


func _animate_boar(speed: float) -> void:
	var pace := clampf(speed / move_speed, 0.0, 1.0)
	var swing := sin(_anim_t) * pace
	var impact := sin(PI * _swing_t)
	# Diagonal pairs share the same phase during the trot.
	for i in _boar_legs.size():
		_boar_legs[i].rotation.x = swing * (0.49 if i < 2 else -0.49)
	_boar_head.rotation.x = 0.055 * sin(2.0 * _anim_t) * pace + 0.24 * impact
	_boar_bag.rotation.x = 0.08 * swing
	_boar_tail.rotation.y = sin(_anim_t * 0.8) * 0.33
	_boar_breath.visible = impact > 0.08
	_boar_breath.scale = Vector3(1.0, 0.5 + impact * 0.5, 0.08 + impact * 0.34)


func _animate_limbs(delta: float) -> void:
	var hspd := Vector2(velocity.x, velocity.z).length()
	_anim_t += delta * (3.8 + hspd * 2.5)
	var stride := sin(_anim_t) * clampf(hspd / 3.2, 0.1, 0.8)
	if _upper_jaw != null:
		var bite := sin(PI * _swing_t)
		_upper_jaw.rotation.x = 0.31 * bite
		_lower_jaw.rotation.x = -0.34 * bite
		var pace := clampf(hspd / move_speed, 0.0, 1.0)
		for i in _shoes.size():
			var phase := _anim_t + (i%4)*2.45 + (PI if i>=4 else 0.0)
			_shoes[i].rotation.x = sin(phase) * pace * (0.28 if i%4 == 3 else 0.44)
		_ribbons[0].rotation.z = sin(_anim_t) * 0.21
		_ribbons[1].rotation.z = cos(_anim_t) * 0.21
	elif _terminal != null:
		var strike := sin(PI * _swing_t)
		_terminal.position = Vector3(0, 0.055 + sin(_anim_t * 0.55) * 0.047, -0.16 * strike)
		_claw.rotation.x = -1.22 * strike + 0.1 * sin(_anim_t)
		_claw.rotation.z = -0.46 * strike
		_melon.rotation.x = 0.09 * cos(_anim_t * 0.6)
		_jets.scale.y = 0.84 + 0.16 * sin(_anim_t * 2.4)
		_signal_icon.visible = fposmod(_anim_t, 16.0) < 13.0
	elif _boar_head != null:
		_animate_boar(hspd)
	elif _front_wheel != null:
		var travel := velocity.dot(-model_root.global_basis.z.normalized()) * delta
		var radius := _front_wheel.position.y * body_scale
		_front_wheel.rotate_x(travel / radius)
		_rear_wheel.rotation.x = _front_wheel.rotation.x
		var lunge := sin(PI * _swing_t)
		var moving := clampf(hspd / move_speed, 0.0, 1.0)
		_helmet.position = _helmet_rest + Vector3(0, 0.014 * sin(_anim_t) * moving - 0.05 * lunge, 0.08 * lunge)
		_helmet.rotation.x = 0.045 * moving + 0.15 * lunge
		_scarf.rotation.x = 0.08 * moving * sin(_anim_t)
		_alarm.position.x = _alarm_rest.x + 0.52
		_alarm.position.y = _alarm_rest.y + 0.032 * sin(_anim_t * 0.55)
		_alarm.rotation.z = -0.16 + 0.09 * sin(_anim_t * 1.5)
		_dust.visible = moving > 0.2
		var puff := fposmod(_anim_t * 0.14, 1.0)
		_dust.position = _dust_rest + Vector3(0, 0.09, -0.28) * puff
		_dust.scale = Vector3.ONE * (1.0 - 0.55 * puff)
	elif _study != null:
		_animate_study()
	elif mtype == "qizhen_goose":
		# Keep the long webbed toes flat on the ground during the planted half-step.
		var amount := clampf(hspd / 3.7, 0.0, 1.0)
		var swing := sin(_anim_t) * amount
		var lift := cos(_anim_t) * amount
		leg_l.position.z = 2.5 * 0.029 + swing * 0.12
		leg_r.position.z = -0.5 * 0.029 - swing * 0.12
		leg_l.position.y = 9 * 0.029 + maxf(lift, 0.0) * 0.065
		leg_r.position.y = 9 * 0.029 + maxf(-lift, 0.0) * 0.065
	elif leg_l != null and leg_r != null:
		leg_l.rotation.x = stride
		leg_r.rotation.x = -stride

	if wing_l != null and wing_r != null:
		var flap := sin(_anim_t * 1.8) * 0.45
		wing_l.rotation.z = flap
		wing_r.rotation.z = -flap

	var smash := -sin(_swing_t * PI) * 1.10
	if mtype == "course":
		arm_r.rotation.x = 0.22 + stride * 0.12 - smash
	elif arm_l != null and arm_r != null:
		arm_l.rotation.x = -stride * 0.20 + smash * 0.6
		arm_r.rotation.x = stride * 0.20 + smash

	if _hit_punch > 0.0:
		_hit_punch = move_toward(_hit_punch, 0.0, delta * 10.0)
		var sx := body_scale * (1.0 + _hit_punch * 0.08)
		var sy := body_scale * (1.0 - _hit_punch * 0.08)
		model_root.scale = Vector3(sx, sy, sx)

	if _hp_bg.visible and player_ref != null and player_ref.camera != null:
		var cp := player_ref.camera.global_position
		_hp_bg.look_at(Vector3(cp.x, _hp_bg.global_position.y, cp.z), Vector3.UP)
		_hp_fill.rotation = _hp_bg.rotation


func take_hit(dmg: float, knockback: Vector3, _is_headshot: bool = false) -> void:
	if is_dead:
		return
	set_health(hp - maxf(1.0, dmg))
	_kb_vel += knockback / body_scale
	_kb_vel.y = 0.0
	_hit_punch = 1.0
	model_root.scale = Vector3(body_scale * 1.08, body_scale * 0.92, body_scale * 1.08)

	if hp <= 0.0:
		_die()


func set_health(value: float) -> void:
	hp = value
	_hp_bg.visible = hp < max_hp
	_hp_fill.visible = hp < max_hp
	_hp_fill.scale.x = clampf(hp / maxf(1.0, max_hp), 0.04, 1.0)


func _play_voice_cue(vol_add: float = 0.0, pitch_mul: float = 1.0) -> void:
	if sfx == null:
		return
	match mtype:
		"cc98_senior":
			sfx.play("senior_ddl", -9.0 + vol_add, randf_range(0.94, 1.07) * pitch_mul, 450)
		"qizhen_goose":
			sfx.play("goose_honk", -8.0 + vol_add, randf_range(0.95, 1.10) * pitch_mul, 400)
		"ebike_rider":
			sfx.play("ebike_horn", -9.0 + vol_add, randf_range(0.98, 1.05) * pitch_mul, 420)
		"cc98":
			sfx.play("cc98_chirp", -9.5 + vol_add, randf_range(0.95, 1.08) * pitch_mul, 450)
		"502":
			sfx.play("error_502", -9.2 + vol_add, randf_range(0.96, 1.04) * pitch_mul, 450)
		"course":
			sfx.play("course_buzz", -9.0 + vol_add, randf_range(0.96, 1.05) * pitch_mul, 480)
		"twelve_run":
			sfx.play("run_whistle", -9.8 + vol_add, randf_range(0.97, 1.05) * pitch_mul, 450)
		"laohe_boar":
			sfx.play("boar_grunt", -8.0 + vol_add, randf_range(0.93, 1.06) * pitch_mul, 420)


func _die() -> void:
	is_dead = true
	var dcol := Color(0.95, 0.95, 0.95) if mtype == "qizhen_goose" else (Color(0.14, 0.52, 0.94) if mtype in ["ebike_rider", "cc98"] else Color(0.75, 0.22, 0.18))
	if world != null:
		world.spawn_voxel_debris(global_position + Vector3(0, 0.8, 0), dcol, 14)
	died.emit(self, coins_reward, global_position)
	queue_free()
