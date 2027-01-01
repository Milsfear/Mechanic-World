extends "res://tests/logistics.gd"

func run():
	await scene_changed
	builder = current_scene.get_node("Construction")
	var t = current_scene.get_node("Transport")
	t.harbor.intro(27)
	t.sack = true
	await frames()
	var e = t.energy
	t.player.position = t.harbor.HOME
	t.inv.add(&"credits",500)
	for i in 3:
		t.home_rank = i+1
		e.start(2,i)
		check(e.remaining==180-i*30,"Research duration")
		e.tick(181)
		check(e.known(K.DRILL) and e.known(K.SAW)==(i>=1) and e.known(K.ORE_KILN)==(i>=2),"Separate studies")
	t.close()
	var mill = site(K.CHARCOAL,138,4)
	var station = site(K.COAL_POWER,145,4)
	check(station.processor.input_label()=="уголь","Coal prompt")
	check(station.kw==75 and station.processor.accepts(&"coal") and not station.processor.accepts(&"fuel"),"Coal only")
	check(not mill.processor.accepts(&"ore"),"Reject ore")
	mill.processor.stock.timber = 2
	for i in 130:
		mill.processor.tick(0.1,true)
	check(mill.processor.stock.coal==1 and mill.processor.stock.timber==0,"Two logs to one coal")
	var grid = current_scene.get_node("Grid")
	station.processor.stock.coal = 1
	check(grid.generation(station)==75,"Coal supply")
	t.home_rank = 1
	check(t.by_home(),"Home")
	t.player.position.x += 3.8
	check(not t.by_home(),"Outside one metre")
	t.player.position = t.harbor.HOME
	t.sack = true
	t.backpack = false
	check(t.carry_limit()==30,"Sack")
	t.backpack = true
	check(t.carry_limit()==45,"Pack")
	var art = preload("res://game/ui/menu_art.gd")
	for key in [&"home",K.ORE_KILN,K.CU_ORE_KILN,K.DRILL,K.SAW,K.CHARCOAL,K.COAL_POWER]:
		check(art.art(key)!=null,"Icon "+str(key))
	t.player.position = t.anchor+Vector3(5.5,0,-4.5)
	t.trade.pier = {&"spool":3,&"gear":2}
	var wires = t.grid.spools
	var gears = t.pack.get(&"gear",0)
	t.trade.pickup_menu()
	t.trade.collect_order()
	check(t.trade.pier.is_empty() and t.grid.spools==wires+3 and t.pack.get(&"gear",0)==gears+2,"Collect all")
	t.close()
	t.player.position = t.harbor.HOME
	t.forge.built.furnace = true
	t.forge.jobs.furnace = {"id":"copper","left":0.2}
	t.chest.copper = 3
	t.forge.menu()
	var old_header = t.column.get_child(0)
	t.forge.tick(0.3)
	check(t.chest.copper==4 and old_header!=t.column.get_child(0),"Live furnace")
	t.close()
	t.inv.counts.credits = 0
	e.branch(0)
	e.tick(0)
	await photo('study_before')
	var locked_row = t.column.get_child(0)
	t.inv.add(&"credits",100)
	e.tick(0.1)
	check(locked_row!=t.column.get_child(0),"Refresh study after payment")
	t.close()
	var avatar = t.player.get_node("Mechanic")
	avatar.work(&"ore",true,0.0,Vector3.FORWARD)
	var angle = avatar.limbs[2].rotation.x
	avatar.work(&"ore",true,0.25,Vector3.FORWARD)
	check(avatar.rotation.x==0 and avatar.limbs[2].rotation.x!=angle and avatar.limbs[0].rotation.x==0,"Pick swing")
	var land = current_scene.get_node("Island")
	var points = []
	for n in range(land.home_tree_start,land.placements.size()):
		if land.reserved(n):
			continue
		var pos = land.placements[n].at
		for other in points:
			check(pos.distance_to(other)>2,"Spacing")
		points.append(pos)
		check(land.is_rock(n)==(n>=land.home_tree_start+8),"Stone distribution")
		check(absf(pos.z-land.stream_z(pos.x))>1.5,"Outside stream")
	check(points.size()==6,"Starter resources")
	t.kit.cart.position = t.player.position
	t.kit.cart.show()
	t.kit.pushing = false
	check(not t.kit.handle(KEY_E) and not t.kit.pushing,"No E cart")
	check(t.kit.handle(KEY_Q) and t.kit.pushing,"Take cart")
	check(t.kit.handle(KEY_Q) and not t.kit.pushing,"Park cart")
	var pallet = t.harbor.pallet
	for x in [-1.0,1.0]:
		for z in [-1.0,1.0]:
			check(land.elevation(Vector2(pallet.x+x,pallet.z+z))>=1.99,"Pallet on land")
	var legacy = {"ranks":[5,3,1],"active":-1,"remaining":0.0}
	e.restore(legacy)
	check(e.known(K.STATION) and e.known(K.COAL_POWER) and e.known(K.SAW) and e.known(K.ORE_KILN),"Prior unlocks")
	e.restore(e.snapshot())
	check(e.ranks==[6,3,3],"No duplicate conversion")
	t.trade.pier = {&"gear":5}
	t.player.position = t.anchor+Vector3(5.5,0,-4.5)
	for item in t.inv.carried: t.inv.carried[item] = 0
	t.pack = {&"gear":2}
	t.sack = false
	t.backpack = false
	t.trade.collect_order()
	check(t.pack.gear==3 and t.trade.pier.gear==4,"Keep excess")
	t.close()
	t.player.position = t.anchor+Vector3(5.5,0,-4.5)
	t.pack.clear()
	for item in t.inv.carried: t.inv.carried[item] = 0
	t.inv.counts.wood = 5
	t.inv.carried.wood = 5

	t.inv.counts.credits = 0
	t.trade.sell(&"wood",5)
	check(not t.order.is_empty(),"Ship sent")
	t.close()
	t.player.position = t.harbor.HOME
	e.ranks = [0,0,0]
	e.sync()
	e.branch(0)
	e.tick(0)
	var disabled = t.column.get_child(1)
	check(disabled.disabled,"Before sale")
	t.deliver(28)
	e.tick(0.1)
	await photo('study_paid')
	check(t.inv.counts.credits==15 and not t.column.get_child(1).disabled,"Payment without reopening")
	t.close()
	var storage = current_scene.get_node("SaveGame")
	var record = storage.snapshot()
	record.transport.research = legacy
	check(storage.restore(record),"Load old world")
	check(e.known(K.STATION) and e.known(K.SAW),"Study retained on restore")
	await frames()
	check(art.art(K.COAL_POWER)!=art.art(K.STATION),"Distinct station art")
	check(art.art(K.CHARCOAL)!=art.art(K.CU_ORE_KILN),"Distinct charcoal art")
	t.player.position = t.harbor.HOME
	e.branch(0)
	await photo("study_coal")
	t.close()
	t.workbench()
	await photo("home_icon")
	t.close()
	print("Checklist failures: ",failures)
	quit(1 if failures else 0)
