extends "res://tests/logistics.gd"

const Belt = preload("res://game/production/belt.gd")


func connect_belt(a,b):
	var line = Belt.new()
	builder.add_child(line)
	check(line.route(a,b,true,&"ore")=="","Compatible belt")
	line.paid=Factory.CATALOG[K.BELT].cost.duplicate()
	line.finish()
	return line


func run():
	await scene_changed
	central_fixture()
	await frames()
	builder=current_scene.get_node("Construction")
	saves=current_scene.get_node("SaveGame")
	var grid=current_scene.get_node("Grid")
	var player=current_scene.get_node("Player")
	var pivot=player.get_node("Pivot")
	camera=root.get_camera_3d()
	var start=site(K.STORE,-10,10)
	var corner=site(K.CORNER,0,10)
	var end=site(K.STORE,0,25)
	var first=connect_belt(start,corner)
	var second=connect_belt(corner,end)
	grid.spools = 1
	grid.wire(site(K.STATION,-8,17),site(K.POLE,-3,15))
	start.processor.stock.ore=24
	for i in 245:
		await physics_frame
		if second.slots.size()==3:
			break
	check(second.slots.size()==3 and end.processor.total()==0,"Three in transit before first delivery")
	check(corner.available(&"ore")==0,"Moving cargo reserved")
	var data=saves.snapshot()
	check(saves.restore(data),"Reload busy turn")
	var sites=get_nodes_in_group("buildings")
	start=sites[0]
	corner=sites[1]
	end=sites[2]
	first=start.outgoing[0]
	second=corner.outgoing[0]
	check(second.slots.size()==3 and corner.available(&"ore")==0,"Reservations after loading")
	end.processor.capacity=0
	for i in 250:
		first._physics_process(1.0/60)
		second._physics_process(1.0/60)
	check(corner.available(&"ore")==3 and second.slots.size()==3,"Queue fills under back pressure")
	end.processor.capacity=100
	for i in 3500:
		first._physics_process(1.0/60)
		second._physics_process(1.0/60)
	check(end.processor.stock.ore==24 and start.processor.total()==0 and corner.processor.total()==0,"No duplicates or losses")
	pivot.top_level=true
	pivot.rotation.y=0
	pivot.position=Vector3(-4,3,10)
	pivot.arm.rotation_degrees.x=-36
	pivot.distance=14
	camera.position.z=14
	player.position=Vector3(-4,2.1,13)
	await frames()
	Input.action_press("move_forward")
	var max_lift=0.0
	var bent=false
	var shot=false
	for i in 110:
		await physics_frame
		max_lift=maxf(max_lift,player.crossing)
		if player.crossing>0.4 and player.get_node("Mechanic").knees[0].rotation.x < -0.3:
			bent=true
		if not shot and player.crossing>0.83:
			shot=true
			await photo("crossing")
	Input.action_release("move_forward")
	check(bent and max_lift>=0.87 and player.position.z<9 and player.crossing<0.01,"Step up, bent knee and landing")
	player.position=Vector3(2.5,2.1,10)
	Input.action_press("move_left")
	var turn_height=0.0
	for i in 100:
		await physics_frame
		turn_height=maxf(turn_height,player.crossing)
	Input.action_release("move_left")
	check(turn_height>0.85 and player.position.x<0,"Turn is traversable")
	for device in sites.slice(3):
		device.free()
	grid.rebuild()
	var generator=site(K.STATION,-27,-10)
	var a=site(K.POLE,-21,-10)
	var b=site(K.POLE,-10,-10)
	var c=site(K.POLE,1,-10)
	var d=site(K.POLE,-10,-17)
	var furnace=site(K.SMELTER,6,-10)
	var extra=site(K.SMELTER,1,-15)
	var mine=site(K.MINE,1,-5)
	var press=site(K.PRESS,7,-5)
	generator.set_tier(3)
	a.set_tier(3)
	grid.spools=20
	for pair in [[generator,a],[a,b],[b,c],[c,furnace],[c,extra]]:
		grid.wire(pair[0],pair[1])
	furnace.kw=-80
	extra.kw=-30
	grid.rebuild()
	check(extra.description().contains("Доступно 20 из 30 кВт") and grid.load_kw==80 and b.through_kw==80,"Partial headroom stays unused and is reported")
	furnace.kw=-60
	extra.kw=-60
	var stock=grid.spools
	grid.wire(d,c)
	check(c.wire_count==3 and grid.spools==stock and not grid.connected(c,d),"Limit at second endpoint")
	c.set_tier(2)
	grid.wire(c,mine)
	grid.wire(c,press)
	check(c.wire_count==4 and not grid.connected(c,press),"Level II four cables")
	check(grid.load_kw==100 and b.through_kw==100 and not extra.powered and mine.powered,"Intermediate limit and rollback")
	check(extra.description().contains("Лимит опоры №2") and extra.description().contains("Доступно 0 из 60 кВт") and b.indicator.text.contains("№2"),"Report transit bottleneck after later loads")
	c.set_tier(3)
	grid.wire(c,d)
	grid.wire(a,d)
	grid.wire(c,press)
	check(c.wire_count==5 and not grid.connected(c,press),"Level III five cables")
	check(grid.load_kw==160 and b.through_kw+d.through_kw==160 and extra.powered,"Parallel routes split power")
	check(not b.indicator.text.contains("№") and not extra.description().contains("Лимит"),"Clear bottleneck after bypass")
	grid.wire(a,d)
	check(grid.load_kw==100 and not extra.powered,"Recompute after removal")
	b.set_tier(2)
	grid.rebuild()
	check(grid.load_kw==160 and b.through_kw==160,"Upgrade transit pole")
	check(c.kw_limit()==350 and b.kw_limit()==200 and d.kw_limit()==100,"Power ratings")
	var snapshot=saves.snapshot()
	snapshot.buildings[6].tier=1
	check(saves.restore(snapshot),"Legacy overloaded pole reload")
	check(grid.recovered==2 and grid.spools==snapshot.spools+2,"Extra cables refunded")
	print("Throughput failures: ",failures)
	quit(failures)
