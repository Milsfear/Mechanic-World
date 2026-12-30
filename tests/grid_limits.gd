extends "res://tests/logistics.gd"


func run():
	await scene_changed
	central_fixture()
	await frames()
	builder = current_scene.get_node("Construction")
	var grid = current_scene.get_node("Grid")
	grid.spools = 20
	var source = site(K.POLE,-12,0)
	var transit = site(K.POLE,0,0)
	var branch = site(K.POLE,0,12)
	var local = site(K.POLE,12,0)
	source.set_tier(5)
	transit.set_tier(3)
	branch.set_tier(5)
	local.set_tier(5)
	for z in [-5,5]:
		var station = site(K.STATION,-18,z)
		station.set_tier(3)
		grid.wire(source,station)
	grid.wire(source,transit)
	grid.wire(transit,branch)
	grid.wire(transit,local)
	for x in [-9,-3,3,9]:
		grid.wire(branch,site(K.SMELTER,x,18))
	grid.wire(local,site(K.SMELTER,12,-6))
	grid.wire(local,site(K.PRESS,18,-6))
	var first = site(K.PRESS,18,0)
	var second = site(K.PRESS,18,6)
	grid.wire(local,first)
	grid.wire(local,second)
	check(grid.supply==550 and grid.load_kw==330 and grid.stopped==2,"Generation exceeds demand")
	check(local.through_kw==90 and local.kw_limit()==750 and transit.through_kw==330,"Local and transit loads")
	for machine in [first,second]:
		check(machine.status=="Лимит опоры №2\nДоступно 20 из 30 кВт","Identify upstream restriction")
	transit.set_tier(4)
	grid.rebuild()
	check(grid.load_kw==390 and local.through_kw==150 and first.powered and second.powered,"Upstream upgrade powers both machines")
	print("Grid limit failures: ",failures)
	quit(failures)
