extends "res://tests/logistics.gd"


func connect_line(a,b):
	var line = preload("res://game/production/belt.gd").new()
	builder.add_child(line)
	var reason = line.route(a,b)
	check(reason=="","Route "+reason)
	line.paid = Factory.CATALOG[K.BELT].cost.duplicate()
	line.finish()
	return line


func run():
	await scene_changed
	builder = current_scene.get_node("Construction")
	saves = current_scene.get_node("SaveGame")
	saves.path = "res://build/test_industry.mws"
	var t = current_scene.get_node("Transport")
	var g = current_scene.get_node("Grid")
	t.harbor.intro(27)
	t.sack = true
	await frames()
	t.inv.add(&"wood",50)
	t.inv.add(&"stone",40)
	t.inv.add(&"credits",200)
	t.chest = {&"part":2,&"wire":1,&"gear":2,&"coil":2}
	var e = t.energy
	check(not e.known(K.ORE_KILN) and not e.known(K.CU_ORE_KILN),"No ore furnace before study")
	for i in 2:
		e.start(1,i)
		e.tick(180)
	for step in 3:
		e.start(2,step)
		e.tick(180)
	t.close()
	check(e.industry==1 and e.known(K.DRILL) and not e.known(K.BELT) and t.chest.part==2,"Credit research")
	check(e.known(K.ORE_KILN) and e.known(K.CU_ORE_KILN),"Separate ore furnaces")
	check(t.inv.can_pay({&"credits":8}) and t.trade.GOODS.has(&"lining") and t.trade.GOODS.has(&"fasteners"),"Starter kiln supplies")
	for entry in [[K.ORE_KILN,&"ore",&"ingot"],[K.CU_ORE_KILN,&"copper_ore",&"copper"]]:
		var station = site(entry[0],126,-20)
		var unit = station.processor
		check(unit.accepts(entry[1]) and not unit.accepts(&"coal"),"Direct ore smelting")
		check(-station.kw-Factory.CATALOG[K.DRILL].kw<=Factory.CATALOG[K.WATER].kw,"Starter hydro capacity")
		unit.stock[entry[1]]=2
		unit.tick(12,false)
		check(unit.stock[entry[2]]==0,"No unpowered smelting")
		unit.tick(12,true)
		check(unit.stock[entry[2]]==1 and unit.stock[entry[1]]==0,"One ingot")
		station.free()
	t.inv.add(&"bit",1)
	t.inv.add(&"fasteners",2)
	builder.select(K.DRILL)
	builder.preview.position = Vector3(137,2,1)
	check(builder.validate_site()!="","Reject bare land")
	builder.preview.position = Vector3(148,2,-8)
	var reason = builder.validate_site()
	check(reason=="","Drill "+reason)
	var drill = builder.preview
	drill.show()
	builder.commit()
	builder.select(-1)
	finish_jobs()
	var copper = site(K.DRILL,148,8)
	check(copper.processor.output==&"copper_ore" and drill.processor.output==&"ore","Different veins")
	var crusher = site(K.CRUSHER,141,-8)
	var kiln = site(K.KILN,134,-8)
	var pole = site(K.POLE,138,-3)
	pole.set_tier(4)
	var wheel = site(K.STATION,138,t.land.stream_z(138))
	g.spools = 10
	for machine in [wheel,drill,crusher,kiln]:
		g.wire(machine,pole)
	check(g.load_kw==15 and drill.powered,"Small line load")
	drill._physics_process(6.01)
	t.player.position = Vector3(145,2,-5)
	t.transfer(drill,&"ore",true)
	t.transfer(crusher,&"ore",false)
	t.close()
	check(crusher.processor.stock.ore==1 and drill.processor.stock.ore==0,"Hand feeding")
	e.start(2,3)
	e.tick(180)
	t.close()
	check(e.industry==2 and t.chest.coil==2 and e.known(K.BELT),"Automation unlocked")
	builder.toggle_menu()
	builder.hud.menu.inspect(K.KILN)
	await photo("industry_catalog")
	builder.toggle_menu()
	var store = site(K.STORE,126,-8)
	var a = connect_line(drill,crusher)
	var b = connect_line(crusher,kiln)
	var c = connect_line(kiln,store)
	g.rebuild()
	check(g.load_kw==18 and c.powered,"Three powered belts")
	drill._physics_process(6.01)
	a._physics_process(0.1)
	g.switch_station(wheel)
	var distance = a.travel
	a._physics_process(5)
	check(distance>0 and a.travel==distance and drill.available(&"ore")==0,"Frozen reservation")
	check(saves.save_game() and saves.load_game(),"Load stopped line")
	var sites = get_nodes_in_group("buildings")
	var lines = get_nodes_in_group("belts")
	check(e.industry==2 and not lines[0].powered and is_equal_approx(lines[0].travel,distance),"Power and cargo restored")
	g.switch_station(sites[5])
	for i in 200:
		for machine in [sites[2],sites[3]]:
			machine._physics_process(0.1)
		for line in lines:
			line._physics_process(0.1)
	check(sites[6].processor.stock.ingot==1 and sites[0].processor.stock.ore==0 and sites[2].processor.total()==0 and sites[3].processor.total()==0,"Two ore to one ingot")
	t.jump(Vector3(138,2,-7))
	builder.hud.toast.hide()
	for entry in builder.hud.floats:
		entry[1] = 2.0
	builder.hud.hints.hide()
	await photo("industry_line")
	var data = saves.snapshot()
	data.transport.erase("industry")
	for line in data.belts:
		line.erase("electric")
	check(saves.restore(data) and e.industry==2 and not get_first_node_in_group("belts").electric,"Legacy belts")
	check(get_first_node_in_group("belts").powered,"Legacy belt remains active")
	var cu = Factory.production_recipe(K.COPPER_CRUSHER)
	var oven = Factory.production_recipe(K.COPPER_KILN)
	check(not cu.accepts(&"ore") and not oven.accepts(&"fe_dust"),"Metal filters")
	cu.stock.copper_ore = 2
	cu.tick(4,true)
	cu.tick(4,true)
	oven.stock.cu_dust = cu.stock.cu_dust
	oven.tick(6,true)
	check(oven.stock.copper==1 and oven.stock.cu_dust==0,"Copper yield")
	var tree
	for d in get_nodes_in_group("deposits"):
		if d.kind==&"wood":
			tree = d
			break
	var saw = site(K.SAW,tree.position.x,tree.position.z)
	saw.powered = true
	var amount = tree.amount
	saw.tree_target = tree
	saw._physics_process(4.01)
	check(tree.amount==amount-1 and saw.processor.stock.timber==1,"Finite trees")
	var wood = t.inv.counts.wood
	t.deposit_home(&"timber",1)
	check(t.inv.counts.wood==wood+2,"Timber unpacking")
	print("Industry failures: ",failures)
	quit(failures)
