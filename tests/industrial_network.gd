extends "res://tests/logistics.gd"


func run():
	await scene_changed
	builder = current_scene.get_node("Construction")
	saves = current_scene.get_node("SaveGame")
	saves.path = "res://build/test_industrial_network.mws"
	var t = current_scene.get_node("Transport")
	t.harbor.intro(27)
	t.sack = true
	await frames()
	t.inv.add(&"wood",40)
	t.inv.add(&"stone",40)
	t.inv.add(&"credits",100)
	t.energy.level = 1
	t.energy.industry = 2
	t.energy.ranks = [2,2,4]
	t.chest = {&"gear":2,&"ingot":2}
	var home = site(K.PORT,174,0)
	t.explore()
	t.energy.start(2,4)
	check(t.islands.is_empty() and not t.energy.known(K.MINE) and t.inv.counts.credits==50,"No early expedition or incomplete purchase")
	t.pack[&"copper"] = 1
	t.energy.start(2,4)
	t.energy.tick(180)
	check(t.energy.industry==3 and t.chest.gear==2 and t.pack.copper==1 and t.inv.counts.credits==50,"Research paid")
	await photo("industrial_research")
	t.close()
	check(t.energy.known(K.PRESS) and builder.hud.menu.locked(K.AUTO),"Heavy machines before assembly skill")
	t.explore()
	check(t.trade.unlocked(7) and not t.trade.unlocked(8),"Island contracts")
	t.explore()
	t.close()
	var iron = site(K.PORT,268,-84)
	var copper = site(K.PORT,268,84)
	var mine = site(K.MINE,298,-84)
	var cu = site(K.COPPER_MINE,298,84)
	var local = site(K.MINE,148,-8)
	for machine in [mine,cu,local]:
		machine.processor.tick(2,true)
	check(mine.processor.stock.ore==2 and cu.processor.stock.copper_ore==2 and local.processor.stock.ore==1,"Island bonus")
	t.production_overview()
	await photo("industrial_overview")
	t.close()
	home.processor.stock.gear = 3
	iron.processor.stock.car = 15
	t.make(0)
	check(t.fleet[0]==0 and home.available(&"gear")==3,"Remote stock unavailable to garage")
	t.make(1)
	t.close()
	t.launch(0,1,&"gear",&"car")
	var ship = t.routes[0]
	t.drive(ship,80)
	check(ship.returning and ship.load==12 and iron.available(&"car")==3 and iron.available(&"gear")==3,"Backhaul reservation")
	t.drive(ship,1)
	t.garage()
	await photo("industrial_garage")
	t.route_info(ship)
	await photo("industrial_return")
	t.close()
	var invalid = saves.snapshot()
	invalid.transport.routes[0].back = &"coil"
	check(not saves.restore(invalid),"Reject unavailable return cargo")
	check(saves.save_game() and saves.load_game(),"Loaded return trip")
	ship = t.routes[0]
	home = t.port()
	iron = t.port(1)
	check(t.energy.industry==3 and ship.returning and ship.back==&"car" and iron.available(&"car")==3,"Reservation and study persisted")
	home.processor.stock.coal = home.processor.capacity-2
	t.drive(ship,80)
	check(t.route_status(ship)=="Получатель заполнен","Blocked status")
	check(ship.load==10 and home.available(&"car")==2 and iron.available(&"car")==3,"Partial unloading")
	home.processor.stock.coal = 0
	t.drive(ship,1)
	check(not ship.returning and home.available(&"car")==12 and iron.available(&"car")==3,"Conservation")
	t.drive(ship,80)
	check(ship.returning and ship.load==3,"Empty outbound pickup")
	t.remove_route(ship)
	check(iron.available(&"car")==3 and t.fleet[1]==1,"Release backhaul")
	home.processor.stock.gear = 1
	t.make(0)
	check(t.fleet[0]==1 and home.available(&"car")==11,"Imported car becomes truck")
	home.processor.stock.gear = 4
	t.trade.accept(9)
	t.trade.submit(&"car")
	t.trade.submit(&"gear")
	check(t.trade.completed==1 and home.available(&"car")==8 and t.inv.counts.credits==970,"Automotive contract")
	t.close()
	var old = saves.snapshot()
	old.transport.erase("industry_v2")
	old.transport.erase("research")
	old.transport.industry = 2
	check(saves.restore(old) and t.energy.industry==3,"Existing industrial world")
	print("Industrial network failures: ",failures)
	quit(failures)
