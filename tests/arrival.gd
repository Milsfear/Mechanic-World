extends "res://tests/logistics.gd"


func run():
	await scene_changed
	var t = current_scene.get_node("Transport")
	var h = t.harbor
	var model = t.player.get_node("Mechanic")
	var parked = h.arm.transform
	check(not model.visible,"Player is inside the trailer")
	h.intro(9.7)
	check(not model.visible and h.home.position.y>2,"Landing")
	h.intro(10.3-h.opening)
	var start = t.player.position
	check(h.home.position==h.HOME and model.visible and h.door.rotation.y>1,"Open door after landing")
	for i in 35:
		await physics_frame
	await photo("arrival_exit")
	check(t.player.position.z>start.z and not h.arm.transform.is_equal_approx(parked),"Walk through doorway")
	h.intro(11.5-h.opening)
	check(t.by_home() and h.door.rotation.y==0,"Outside the door")
	h.intro(3)
	check(h.arm.transform.is_equal_approx(parked) and not h.hook.visible,"Park crane")
	t.workbench()
	await frames()
	await photo("dev_home")
	t.take_tools()
	await frames()
	var popup = t.get_child(-1)
	check(popup is AcceptDialog and popup.visible and popup.find_children("*","TextureRect",true,false).size()==4,"Chest receipt")
	await photo("arrival_chest")
	popup.confirmed.emit()
	t.close()
	await frames()
	var saves = current_scene.get_node("SaveGame")
	var record = saves.snapshot()
	var actual = t.player.position
	check(saves.restore(record) and t.player.position.is_equal_approx(actual),"Keep position")
	record.transport.erase("shore_home")
	check(saves.restore(record) and h.home.position==h.OLD_HOME,"Legacy trailer")
	t.player.position = h.HOME
	t.sewing = 9.5
	t.craft_menu()
	t._physics_process(1.2)
	check(t.column.get_children().any(func(row): return row.get_meta("craft_timer","")=="bag" and row.text.contains("9 с")),"Live bag timer")
	t.close()
	t.energy.branch(0)
	check(t.previous.visible and t.previous.get_parent() is HBoxContainer,"Single navigation row")
	await photo("dev_skills")
	t.previous.pressed.emit()
	t.close()
	t.player.position = t.anchor+Vector3(5.5,0,-4.5)
	t.inv.add(&"credits",500)
	t.trade.sale_menu()
	await photo("dev_sale")
	t.trade.orders()
	t.trade.change(t.trade.GOODS.keys()[0],1,false)
	await photo("dev_cart")
	t.cancel()
	await frames()
	var prompt = t.get_child(-1)
	check(prompt is ConfirmationDialog and prompt.visible,"Pending order")
	if prompt is ConfirmationDialog:
		await photo("dev_cart_confirm")
		prompt.canceled.emit()
	t.close()
	var world = current_scene.get_node("Island")
	var tree = world.home_tree_start
	var rock = tree+8
	world.schedule_regrowth(rock)
	check(not world.regrowth.has(rock),"Stone stays depleted")
	world.spawn_deposit(tree,0,true)
	var sapling = world.get_child(-1)
	check(sapling.scale.x<0.2,"Sapling")
	sapling.queue_free()
	check(not t.kit.handle(KEY_Z) and not t.kit.has_node("Dynamo"),"No legacy generator")
	t.close()
	t.inv.add(&"wood",5)
	t.inv.add(&"stone",3)
	t.inv.add(&"fiber",4)
	t.inv.add(&"credits",60)
	t.chest.ingot = 7
	t.pack.ore = 1
	t.player.position = Vector3(110,2,9)
	t.kit.cart.show()
	t.kit.pushing = true
	t.kit.cargo.wood = 2
	t.kit.cart.position = t.player.position
	t.hud.stock_button.pressed.emit()
	await frames()
	check(t.hud.stock_panel.visible and t.hud.stock_values.get(&"ingot")==7 and t.hud.stock_values.get(&"ore")==1,"All materials")
	check(t.hud.stock_values.get(&"wood")==t.inv.counts.wood+2,"Cart and inventory")
	check(t.hud.cart_info.visible and t.hud.load_info.text.contains("Рюкзак"),"Bags")
	await photo("dev_stock")
	for part in t.inv.COMPONENTS:
		t.inv.add(part,1)
	await frames()
	check(t.hud.stock_rows.get_child_count()>20 and t.hud.stock_scroll.get_v_scroll_bar().visible,"Scrollable components")
	t.hud.stock_scroll.scroll_vertical = 800
	await photo("dev_stock_parts")
	t.hud.stock_button.pressed.emit()
	t.kit.pushing = false
	await frames()
	check(not t.hud.cart_info.visible,"Hide parked cart")
	print("Arrival failures: ",failures)
	quit(1 if failures else 0)
