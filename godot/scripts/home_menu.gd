extends CanvasLayer

signal new_game
signal resume_game

const GOLD := Color("ffca55")
const INK := Color("142e46")
const PAPER := Color("fff3d4")
const MUTED := Color("546372")
const GUIDE := {
	"course": ["选课系统", "你没选上它，它倒是选中了你。"],
	"twelve_run": ["十二分钟跑", "以前是你绕着操场跑，现在轮到操场追你了。"],
	"ddl_warrior": ["DDL战士", "左手电脑盾，右手键盘剑，今晚谁也别想拦他交稿。"],
	"qizhen_goose": ["启真湖大鹅", "启真湖边，它有自己的通行规则。"],
	"ebike_rider": ["狂飙小电驴", "07:58，离早八还有两分钟，包子才咬第一口。"],
	"cc98": ["CC98", "本来只想吃个瓜，一刷新，自己上了十大。"],
	"502": ["502", "23:59，作业上传了。00:00，学在浙大回了个 502。"],
	"laohe_boar": ["老和山野猪", "翻过老和山，只为赶上食堂的晚饭。"]
}
var page: Control
var camera: Camera3D
var saved: Dictionary
var can_resume := false
var index := 0
var status := ""
var book_open := false
var detail: Control
var cards: Array[Button] = []
var _thumb_cache: Dictionary = {}
var _detail_cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	camera = Camera3D.new()
	camera.fov = 49
	add_child(camera)
	camera.position = Vector3(-13, 2.9, -11)
	camera.look_at(Vector3(-9, 4.4, -36.5))
	hide()


func open(data: Dictionary, note: String = "") -> void:
	saved = data
	can_resume = not data.is_empty()
	status = note
	camera.make_current()
	show()
	_home()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for host in _detail_cache.values():
			if is_instance_valid(host) and host.get_parent() == null:
				host.free()
		_detail_cache.clear()


func _detach_cached_detail() -> void:
	if is_instance_valid(detail):
		for child in detail.get_children():
			if child.has_meta("preview_key"):
				detail.remove_child(child)


func _page(book := false) -> void:
	if page:
		_detach_cached_detail()
		page.hide()
		page.queue_free()
	book_open = book
	cards.clear()
	page = Control.new()
	add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	page.offset_left = -800
	page.offset_top = -450
	page.offset_right = 800
	page.offset_bottom = 450
	var shade := TextureRect.new()
	var texture := GradientTexture2D.new()
	texture.width = 1024
	texture.height = 2
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array([0, 0.38, 0.75, 1])
	texture.gradient.colors = PackedColorArray([Color("07192bff"), Color("0d2239bd"), Color("10253d09"), Color("10243c35")])
	texture.fill_from = Vector2(0, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	shade.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	page.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.offset_left = -3000
	shade.offset_right = 3000
	shade.offset_top = -2000
	shade.offset_bottom = 2000
	texture.fill_from.x = 3000.0 / 7600.0
	texture.fill_to.x = 4600.0 / 7600.0
	if book:
		_rect(page, Rect2(-3000,-2000,7600,4900), Color("07182998"))


func _rect(parent: Control, rect: Rect2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = rect.position
	r.size = rect.size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _text(parent: Control, value: String, x: int, y: int, size: int, color: Color, width := 0) -> Label:
	var label := Label.new()
	label.text = value
	label.position = Vector2(x,y)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if width:
		label.size.x = width
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _style(bg: Color, border: Color, depth := 5) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(2)
	box.border_width_bottom = depth
	box.set_corner_radius_all(6)
	box.corner_detail = 1
	return box


func _button(parent: Control, title: String, area: Rect2, action: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = title
	b.position = area.position
	b.size = area.size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 28 if area.size.y > 70 else 21)
	b.add_theme_stylebox_override("normal", _style(GOLD, Color("b2702c"), 7) if primary else _style(Color("21486b"), Color("112a44"), 7))
	b.add_theme_stylebox_override("hover", _style(Color("ffe397"), GOLD))
	b.add_theme_stylebox_override("pressed", _style(Color("ffc256"), GOLD, 2))
	b.add_theme_stylebox_override("disabled", _style(Color("23374a"), Color("172a40")))
	b.add_theme_color_override("font_color", INK if primary else Color.WHITE)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_disabled_color", Color("94a6b7"))
	b.pressed.connect(action)
	parent.add_child(b)
	return b


# Pixel silhouettes use the same color as their button label.
func _glyph(b: Button, rows: Array) -> void:
	b.draw.connect(func():
		var color := b.get_theme_color("font_disabled_color" if b.disabled else "font_color")
		if b.is_hovered() and not b.disabled:
			color = INK
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] == "#":
					b.draw_rect(Rect2(30+x*4, 21+y*4, 4, 4), color)
		if not b.disabled:
			for i in 5:
				b.draw_rect(Rect2(b.size.x-41+mini(i,4-i)*4, 27+i*4, 4, 4),color)
	)


func _title(value: String, y: int, size: int, color: Color) -> void:
	var label := _text(page, value, 111, y, size, color)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color("081d32"))
	label.add_theme_color_override("font_shadow_color", Color("081424"))
	label.add_theme_constant_override("shadow_offset_y", 9)
	label.add_theme_constant_override("shadow_offset_x", 4)


func _home() -> void:
	_page()
	_rect(page, Rect2(116,106,40,5), GOLD)
	_text(page, "ZJU   /   CAMPUS NIGHT DEFENSE", 174, 90, 21, GOLD)
	_title("浙大校园", 122, 97, PAPER)
	_title("守夜", 222, 117, GOLD)
	_text(page, "紫金港沦陷  ·  校门洞开，守住基地", 116, 365, 22, PAPER)
	var emblem := Control.new()
	page.add_child(emblem)
	emblem.draw.connect(func():
		var moon := Vector2(429, 307)
		for y in range(-8,9):
			for x in range(-8,9):
				if x*x+y*y <= 65 and (x-4)*(x-4)+(y+3)*(y+3) > 46:
					emblem.draw_rect(Rect2(moon+Vector2(x,y)*5,Vector2(5,5)),GOLD)
		for pt in [Vector2(451,289),Vector2(493,317),Vector2(401,261)]:
			emblem.draw_rect(Rect2(pt-Vector2(8,2),Vector2(16,4)),PAPER)
			emblem.draw_rect(Rect2(pt-Vector2(2,8),Vector2(4,16)),PAPER)
	)
	var start := _button(page, "新游戏", Rect2(116,420,406,78), _confirm if can_resume else new_game.emit, not can_resume)
	_glyph(start, ["...##...","...##...","...##...","########","########","...##...","...##...","...##..."])
	var resume := _button(page, "继续游戏", Rect2(116,513,406,78), resume_game.emit, can_resume)
	resume.disabled = not can_resume
	_glyph(resume, ["##......","####....","######..","########","########","######..","####....","##......"])
	var guide := _button(page, "怪物图鉴", Rect2(116,606,406,78), _guide)
	_glyph(guide, ["###..###","########","#..##..#","#..##..#","#..##..#","#..##..#","########","...##..."])
	var info := "暂无存档" if not can_resume else "第 %d 天   /   %s   /   已击退 %d 只" % [saved.day, "夜晚" if saved.night else "白天", saved.player.kills]
	_text(page, status if status else info, 116, 715, 20, PAPER, 406)
	if OS.has_feature("web"):
		var fs_btn := _button(page, _fs_label(), Rect2(1310, 44, 174, 48), _toggle_fullscreen)
		fs_btn.focus_mode = Control.FOCUS_NONE


func _fs_label() -> String:
	var mode := DisplayServer.window_get_mode()
	var is_fs := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	return "退出全屏" if is_fs else "全屏游玩"


func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	var is_fs := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if is_instance_valid(page) and not book_open:
		_home()


func _confirm() -> void:
	_page(true)
	book_open = false
	_rect(page, Rect2(500,290,600,320), INK)
	_rect(page, Rect2(500,290,600,6), GOLD)
	_text(page,"开始新游戏？",500,330,38,PAPER,600)
	_text(page,"新游戏将覆盖第 %d 天的进度。" % saved.day,500,402,23,Color.WHITE,600)
	_button(page,"取消，保留进度",Rect2(548,490,240,64),_home,true)
	_button(page,"确认开始新游戏",Rect2(812,490,240,64),new_game.emit)



func _guide() -> void:
	_page(true)
	_rect(page,Rect2(108,76,1384,766),Color("08192d"))
	_rect(page,Rect2(108,64,1384,764),Color("265076"))
	for x in [127,802]:
		_rect(page,Rect2(x,96,671,715),Color("b5996d"))
		_rect(page,Rect2(x,88,671,715),Color("dfc79c"))
		_rect(page,Rect2(x,82,671,715),PAPER)
	for i in 12:
		_rect(page, Rect2(752+i*4,82,4,715),Color(0.4,0.23,0.08,i*0.016))
		_rect(page, Rect2(844-i*4,82,4,715),Color(0.4,0.23,0.08,i*0.016))
	for y in [166,275,384,493,602,711]:
		for x in [769,819]:
			_rect(page,Rect2(x,y,12,20),Color("513c30"))
		_rect(page,Rect2(773,y+4,54,13),Color("536577"))
		_rect(page,Rect2(773,y+4,54,6),Color("d2e2df"))
	_text(page,"怪物图鉴",177,117,44,INK)
	_text(page,"守夜手册    /    敌情篇",493,138,20,MUTED)
	_rect(page,Rect2(179,193,555,3),INK)
	var kinds := GameConfig.MONSTERS.keys()
	for i in kinds.size():
		var kind: String = kinds[i]
		var b := _button(page,"",Rect2(176+(i%3)*192,208+floori(i/3.0)*155,174,145),_select.bind(i))
		b.focus_mode = Control.FOCUS_NONE
		cards.append(b)
		_preview(b,kind,true)
		_text(b,GUIDE[kind][0],0,106,19,INK,174)
		_text(b,"%02d" % (i+1),10,7,15,MUTED)
	_rect(page,Rect2(179,676,555,2),Color("bea982"))
	_text(page,"点击头像查看档案",178,711,20,MUTED)
	_button(page,"返回首页",Rect2(552,699,180,58),_home)
	_select(index)


func _select(i: int) -> void:
	index = i
	for j in cards.size():
		var selected := _style(Color("ffda83"),Color("ac5d28"))
		cards[j].add_theme_stylebox_override("normal",selected if i == j else _style(Color("e3e8da"),Color("b4bba8")))
		cards[j].add_theme_stylebox_override("hover",selected if i == j else _style(Color("e3e8da"),Color("729085")))
	if is_instance_valid(detail):
		_detach_cached_detail()
		detail.hide()
		detail.queue_free()
	detail = Control.new()
	detail.position = Vector2(867,107)
	page.add_child(detail)
	var kind: String = GameConfig.MONSTERS.keys()[i]
	var data: Dictionary = GameConfig.MONSTERS[kind]
	_text(detail,"NO. %02d" % (i+1),461,10,21,Color("a45034"))
	var scene := _rect(detail,Rect2(0,54,545,310),Color("a8d6e1"))
	scene.draw.connect(_landscape.bind(scene))
	_preview(scene,kind,false)
	_text(detail,GUIDE[kind][1],0,382,20,Color("894927"),545)
	_rect(detail,Rect2(0,435,545,2),Color("bea982"))
	var stats := [
		["生命值", str(int(data.hp))], ["攻击", str(int(data.attack))],
		["移速", "%.2f 格/秒" % data.speed], ["击杀奖励", "¥ %d" % data.coins]
	]
	for j in stats.size():
		var x := (j%2)*289
		var y := 456+floori(j/2.0)*64
		_text(detail,stats[j][0],x,y,23,MUTED)
		_text(detail,stats[j][1],x+118,y,24,INK)
	_button(detail,"上一只",Rect2(0,604,146,56),_step.bind(-1))
	_text(detail,"%02d    /    %02d" % [index+1,cards.size()],152,615,21,MUTED,241)
	_button(detail,"下一只",Rect2(399,604,146,56),_step.bind(1))


func _landscape(scene: Control) -> void:
	for pos in [Vector2(42,42),Vector2(403,66)]:
		scene.draw_rect(Rect2(pos,Vector2(94,12)),Color("ecf6ee"))
		scene.draw_rect(Rect2(pos+Vector2(22,-12),Vector2(42,12)),Color("ecf6ee"))
	for layer in 2:
		for x in range(0,545,12):
			var h := 44 + layer*38 + 12*roundi(2*sin(x*0.025+layer*3)+sin(x*0.061))
			scene.draw_rect(Rect2(x,256-h,mini(12,545-x),h),Color("598978") if layer else Color("7bb2b0"))
	scene.draw_rect(Rect2(0,238,545,72),Color("94b857"))
	scene.draw_rect(Rect2(0,238,545,6),Color("c7d87e"))
	scene.draw_rect(Rect2(174,265,197,14),Color("658d48"))


func _step(direction: int) -> void:
	_select(posmod(index + direction, cards.size()))


func _preview(parent: Control, kind: String, small: bool) -> void:
	if small and _thumb_cache.has(kind):
		var tr := TextureRect.new()
		tr.texture = _thumb_cache[kind]
		tr.position = Vector2(15, 4)
		tr.size = Vector2(144, 104)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(tr)
		return
	if not small and _detail_cache.has(kind) and is_instance_valid(_detail_cache[kind]):
		var cached_host: SubViewportContainer = _detail_cache[kind]
		if cached_host.get_parent() != null:
			cached_host.get_parent().remove_child(cached_host)
		parent.add_child(cached_host)
		return

	var host := SubViewportContainer.new()
	host.position = Vector2(15,4) if small else Vector2(84,0)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not small:
		host.set_meta("preview_key", kind)
		_detail_cache[kind] = host
	parent.add_child(host)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.size = Vector2i(144,104) if small else Vector2i(378,310)
	host.add_child(view)
	var model := ModernMonster.new()
	view.add_child(model)
	model.setup_preview(kind)
	var light := DirectionalLight3D.new()
	view.add_child(light)
	light.rotation_degrees = Vector3(-42, 150, 0)
	light.light_energy = 1.4
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.8 if kind != "qizhen_goose" else 2.15
	var y := 0.76 if kind == "qizhen_goose" else 1.0
	if kind in ["ddl_warrior", "502", "ebike_rider", "laohe_boar", "cc98", "twelve_run", "course"]:
		var ambient := Environment.new()
		ambient.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		ambient.ambient_light_color = Color("d8eaff")
		ambient.ambient_light_energy = 0.45
		cam.environment = ambient
		light.light_energy = 0.85
		if kind == "ddl_warrior":
			cam.size = 2.48 if small else 2.42
			cam.position = Vector3(-3.1, 2.35, -5.2)
			y = 1.02
		elif kind == "course":
			cam.size = 2.43
			cam.position = Vector3(-2.65,2.46,-5.3)
			y = 0.9
		elif kind == "twelve_run":
			cam.size = 2.35 if small else 2.54
			cam.position = Vector3(-4.1, 2.65, -5.3)
			y = 0.74
		elif kind == "cc98":
			cam.size = 2.83 if small else 2.49
			cam.position = Vector3(-2.15, 2.28, -5.5)
		elif kind == "laohe_boar":
			cam.size = 3.25 if small else 2.96
			cam.position = Vector3(-4.6, 2.9, -4.2)
			y = 0.86
		elif kind == "ebike_rider":
			cam.size = 2.84
			cam.position = Vector3(-4, 2.6, -3.7)
		else:
			cam.size = 2.1
			y = 0.8
			cam.position = Vector3(-1.25, y + 0.85, -4)
	else:
		cam.position = Vector3(2.2, y+1.15, -4)
	cam.look_at(Vector3(0, y, 0))
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	if small:
		RenderingServer.frame_post_draw.connect(func():
			if is_instance_valid(view) and not _thumb_cache.has(kind):
				var img := view.get_texture().get_image()
				if img != null and not img.is_empty():
					_thumb_cache[kind] = ImageTexture.create_from_image(img)
		, CONNECT_ONE_SHOT)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_home()
	elif book_open and event.is_action_pressed("ui_left"):
		_step(-1)
	elif book_open and event.is_action_pressed("ui_right"):
		_step(1)
	else:
		return
	get_viewport().set_input_as_handled()

