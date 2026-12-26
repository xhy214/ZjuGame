extends Node

const HALL := preload("res://scripts/campus_hall.gd")
const DAYS := [2,6,11]
const BONUS := 200.0
const STEEL := {"shotgun": 10, "rifle": 15}
var game
var player: StudentPlayer
var halls: Array[Node3D] = []
var active := -1
var overlay := ColorRect.new()
var rows := VBoxContainer.new()

func setup(owner_game):
	game = owner_game
	player = game.player
	game.hud._root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color("071323a8")
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	panel.add_theme_stylebox_override("panel",game.hud._make_style(Color("17283b"),Color("d59753"),6,22))
	panel.add_child(rows)
	rows.add_theme_constant_override("separation",12)
	overlay.hide()
	player.facility_requested.connect(open)

func reset():
	close()
	for hall in halls:
		hall.free()
	halls.clear()
	game.world.base_footprints.resize(3)
	game.world.dorm_max_hp = 1000.0
	player.upgrades = {}

func unlock(day:int):
	while halls.size()<DAYS.size() and day>=DAYS[halls.size()]:
		var i := halls.size()
		var hall := HALL.new()
		hall.kind = i
		hall.position = Vector3((i-1)*13,0,25)
		var local := player.global_position-hall.position
		if absf(local.x)<5 and absf(local.z)<5:
			player.global_position = hall.position+Vector3(0,0.05,-6)
		game.world.add_child(hall)
		halls.append(hall)
		game.world.base_footprints.append(Rect2(hall.position.x-4.5,20.5,9,9))
		if i==1:
			var desk = game.world._make_interact_hotspot(hall.position+Vector3(0,0,0.5),Vector3(4.96,1.9,1.14),"facility",{"index":i,"title":"金工工作台"},true)
			desk.reparent(hall)
		else:
			hall.barrier("Desk",Vector3(0,0.57,0.5),Vector3(4.96,1.14,1.14))
		game.world.dorm_max_hp += BONUS
		game.world.dorm_hp += BONUS
		game.world.dorm_damaged.emit(game.world.dorm_hp,game.world.dorm_max_hp)

func notice() -> String:
	var index := DAYS.find(game.current_day)
	if index>=0: return "%s已建成 · 基地生命 +200" % HALL.NAMES[index]
	if halls.size()<3: return "守过第 %d 夜解锁%s" % [DAYS[halls.size()]-1,HALL.NAMES[halls.size()]]
	return "天亮了！"

func snapshot() -> Dictionary:
	return {"upgrades":player.upgrades.duplicate()}

func restore(data:Dictionary):
	unlock(game.current_day)
	player.upgrades = data.get("upgrades",{}).duplicate()

func close():
	active = -1
	overlay.hide()

func open(index:int):
	if index!=1 or halls.size()<2: return
	active = 1
	overlay.show()
	player.ui_modal_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	refresh("钢块可在启真超市购买")

func label(value:String,size:int,color:Color):
	var text := Label.new()
	text.text = value
	text.add_theme_font_size_override("font_size",size)
	text.add_theme_color_override("font_color",color)
	rows.add_child(text)

func refresh(message:String):
	for node in rows.get_children():
		rows.remove_child(node)
		node.queue_free()
	label("金工训练中心     /     武器工作台",23,Color("ffcc79"))
	label("库存   %d 钢块       %s" % [steel_count(),message],15,Color("c9deed"))
	for id in ["pistol","shotgun","rifle"]:
		var button := Button.new()
		var action := "制造"
		if owns(id):
			action = "强化 +%d   伤害 +20%%" % (int(player.upgrades.get(id,0))+1)
		button.text = "%s     %s     %d 钢块" % [GameConfig.ITEMS[id].name,action,price(id)]
		if int(player.upgrades.get(id,0))>=3:
			button.text = "%s     已满级 +3" % GameConfig.ITEMS[id].name
			button.disabled = true
		button.custom_minimum_size = Vector2(510,50)
		button.pressed.connect(craft.bind(id))
		rows.add_child(button)
	var leave := Button.new()
	leave.text = "返回  [E]"
	leave.pressed.connect(game._close_all_modals)
	rows.add_child(leave)

func owns(id:String) -> bool:
	for slot in player.hotbar+player.backpack:
		if slot.id==id: return true
	return false

func steel_count() -> int:
	var n := 0
	for slot in player.hotbar+player.backpack:
		if slot.id=="steel_block": n+=slot.count
	return n

func price(id:String) -> int:
	return 5*(int(player.upgrades.get(id,0))+1) if owns(id) else STEEL.get(id,5)

func craft(id:String):
	if active!=1 or int(player.upgrades.get(id,0))>=3: return
	var need := price(id)
	if steel_count()<need:
		refresh("钢块不足")
		return
	var upgrade := owns(id)
	var slots := player.hotbar+player.backpack
	var space := false
	for slot in slots:
		if slot.id=="" or (slot.id=="steel_block" and slot.count<=need):
			space=true
			break
	if not upgrade and not space:
		refresh("背包已满，未消耗材料")
		return
	for slot in slots:
		if slot.id!="steel_block": continue
		var used := mini(slot.count,need)
		slot.count-=used
		need-=used
		if slot.count==0: slot.id=""
		if need==0: break
	if upgrade:
		player.upgrades[id]=int(player.upgrades.get(id,0))+1
	else:
		player.give_item(id,1)
	player.select_hotbar_slot(player.active_slot)
	player.stats_changed.emit()
	game.sfx.play("forge_clang", -2.5, randf_range(0.96, 1.04))
	refresh("强化完成" if upgrade else "制造完成")
