extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var g = load("res://scenes/main.tscn").instantiate()
	g.storage.path = "res://.godot/full_inventory_test.save"
	root.add_child(g)
	for i in 5: await physics_frame
	g._enter_game()
	g._start_new_run()
	var p = g.player
	for slots in [p.hotbar, p.backpack]:
		for i in slots.size():
			slots[i] = {"id":"red_brick", "count":2}
	var before := [p.hotbar, p.backpack].duplicate(true)
	var cash = p.coins
	var ammo = p.reserve_ammo
	for i in 6:
		g._aim_player_for_shot(Vector3(-12.5,0,12),Vector3(-12.5,1.35,13.86),true)
		await physics_frame
	p._try_interact_hovered()
	assert(g.hud._toast_lbl.text.contains("背包已满"))
	assert(p.coins == cash and before == [p.hotbar, p.backpack])
	g._open_market_shop()
	for order in ["shop_steel", "shop_concrete"]:
		g.hud.shop_order_clicked.emit(order)
		assert(g.hud._shop_status_lbl.text.contains("背包已满"))
		assert(p.coins == cash and p.reserve_ammo == ammo)
		assert(before == [p.hotbar, p.backpack])
	g.hud.shop_order_clicked.emit("shop_brick")
	assert(p.hotbar[0].count == 26 and p.coins == cash - 15)
	g.hud.shop_order_clicked.emit("shop_ammo")
	assert(p.reserve_ammo == ammo + 60 and p.coins == cash - 33)
	p.backpack[-1] = {"id":"", "count":0}
	g.hud.shop_order_clicked.emit("shop_steel")
	assert(p.backpack[-1].id == "steel_block" and p.coins == cash - 68)
	print("FULL_INVENTORY_PASS")
	quit()
