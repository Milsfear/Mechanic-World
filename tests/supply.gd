extends "res://tests/logistics.gd"


func run():
	await scene_changed
	builder = current_scene.get_node("Construction")
	saves = current_scene.get_node("SaveGame")
	saves.path = "res://build/test_supply.mws"
	var t = current_scene.get_node("Transport")
	t.harbor.intro(27)
	t.sack = true
	await frames()
	var inv = t.inv
	inv.add(&"credits",200)
	t.player.position = Vector3(179,2,-4)
	var art = preload("res://game/ui/component_icons.gd")
	check(art.ART.size()==inv.COMPONENTS.size()+1 and art.texture(&"spool")!=null,"Component art inventory")
	for key in inv.COMPONENTS:
		check(t.trade.GOODS.has(key) and t.P.ITEMS.has(key) and Factory.CATALOG.any(func(plan): return plan.cost.has(key)),"Used market part "+str(key))
		check(art.texture(key)!=null and art.texture(key).get_size()==Vector2(96,96),"Component icon "+key)
	t.component_stock()
	await photo("component_inventory")
	t.trade.orders()
	await photo("component_market")
	t.scroll.scroll_vertical = 930
	await photo("updated_parts")
	t.scroll.scroll_vertical = 0
	t.close()
	var price = Factory.CATALOG[K.SOLAR].cost
	check(inv.COMPONENTS.size()==25 and not inv.can_pay(price),"Need imports")
	for spec in Factory.CATALOG:
		if spec.title!="Водяное колесо":
			check(not spec.cost.has(&"wood") and not spec.cost.has(&"stone"),"No raw materials "+spec.title)
	for key in price:
		if key!=&"credits":
			t.trade.change(key,price[key],false)
	t.trade.checkout()
	t.deliver(21)
	for key in price:
		if key!=&"credits":
			t.trade.pickup(key,false)
	t.close()
	check(inv.can_pay(price),"Buy circuit and cells")
	t.energy.ranks = [3,0,0]
	t.energy.sync()
	builder.toggle_menu()
	builder.hud.menu.inspect(K.SOLAR)
	await photo("solar_parts")
	builder.toggle_menu()
	builder.select(K.SOLAR)
	builder.preview.position = Vector3(141,2,-3)
	builder.commit()
	builder.select(-1)
	finish_jobs()
	check(inv.counts.cell==0 and inv.counts.inverter==0 and inv.counts.circuit==0,"Paid once")
	var panel = t.sites()[0]
	t.player.position = panel.position+Vector3(0,0,3)
	check(current_scene.get_node("Demolition").nearby_site()==panel,"Proximity")
	check(saves.save_game() and saves.load_game(),"Components persist")
	t.player.position = t.harbor.HOME+Vector3(1,0,-2.16)
	t.player.pivot.rotation.y = 0
	Input.action_press("move_right")
	for i in 45: await physics_frame
	Input.action_release("move_right")
	check(t.player.position.x>t.harbor.HOME.x+3,"Walk past rear corner")
	t.player.position = t.harbor.HOME+Vector3(3.35,0,-0.5)
	Input.action_press("move_forward")
	for i in 45: await physics_frame
	Input.action_release("move_forward")
	check(t.player.position.z<t.harbor.HOME.z-2.4,"Walk along right wall")
	check(Factory.CATALOG[K.WATER].cost.fiber==2,"Starter wheel")
	var machine = site(K.DYNAMO,141,-8)
	var dialog = current_scene.get_node("Demolition")
	inv.add(&"credits",100)
	for amount in [20,40]:
		var before = inv.counts.credits
		check(machine.upgrade_cost()=={&"credits":amount},"Dynamo price")
		dialog.ask_upgrade(machine)
		dialog.accept()
		finish_jobs()
		check(inv.counts.credits==before-amount,"Dynamo payment")
	check(machine.tier==3 and machine.kw==8,"Dynamo III")
	for part in machine.get_children():
		if part is MeshInstance3D:
			check(absf(part.position.z)<1.1,"Compact dynamo")
	t.jump(machine.position)
	t.player.pivot.distance = 13
	root.get_camera_3d().position.z = 13
	await photo("dynamo_three")
	print("Supply failures: ",failures)
	quit(failures)
