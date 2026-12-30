extends "res://tests/logistics.gd"


func run():
	await scene_changed
	central_fixture()
	await frames()
	builder = current_scene.get_node("Construction")
	var grid = current_scene.get_node("Grid")
	grid.spools = 12
	var upstream = site(K.POLE,-6,5)
	var downstream = site(K.POLE,6,5)
	upstream.set_tier(5)
	downstream.set_tier(2)
	var station = site(K.STATION,-18,0)
	station.set_tier(3)
	grid.wire(upstream,station)
	grid.wire(upstream,site(K.STATION,-18,9))
	grid.wire(upstream,downstream)
	for x in [-12,-6]:
		for z in [-2,12]:
			grid.wire(upstream,site(K.MINE,x,z))
	for x in [2,8,14]:
		grid.wire(downstream,site(K.MINE,x,12))
	check(upstream.local_kw==160 and upstream.through_kw==280,"Four local drills plus three downstream")
	check(upstream.indicator.text=="280/750 кВт" and upstream.description().contains("Транзит  120 кВт"),"Mixed load caption")
	check(downstream.local_kw==120 and downstream.through_kw==120 and grid.load_kw==280,"No double counting")
	var pivot = builder.pivot
	pivot.top_level = true
	pivot.position = Vector3(0,5,5)
	pivot.rotation.y = 0
	pivot.arm.rotation_degrees.x = -38
	pivot.distance = 36
	root.get_camera_3d().position.z = 36
	builder.hud.hints.hide()
	await photo("grid-sum")
	grid.wire(upstream,downstream)
	check(upstream.through_kw==160 and downstream.local_kw==0 and not upstream.indicator.text.contains("+"),"Reset on disconnect")
	grid.wire(upstream,downstream)
	check(upstream.local_kw==160 and grid.load_kw==280,"Rebuild without accumulation")
	print("Grid sum failures: ",failures)
	quit(failures)
