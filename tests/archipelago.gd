extends "res://tests/logistics.gd"

var t
var hud
var pivot
var inv
var grid


func view(at: Vector3,d=45):
	t.jump(at)
	pivot.rotation.y=0
	pivot.arm.rotation_degrees.x=-62
	pivot.distance=d
	camera.position.z=d
	await frames()


func put(kind,at):
	key(KEY_B)
	builder.select(kind)
	await place(at)
	if builder.preview:
		push_error("Build %s at %s failed: %s" % [kind,at,hud.build_status.text])
		quit(1)
		return
	var site = get_nodes_in_group("buildings").back()
	check(not site.work.is_empty(),"Construction time")
	return site


func complete(site):
	for child in site.get_children():
		if child.has_method("update_job") and not child.is_queued_for_deletion():
			child.update_job(12.0)


func run():
	expedite=false
	await scene_changed
	await frames()
	builder=current_scene.get_node("Construction")
	hud=builder.hud
	inv=builder.inventory
	pivot=builder.pivot
	camera=root.get_camera_3d()
	t=current_scene.get_node("Transport")
	grid=current_scene.get_node("Grid")
	saves=current_scene.get_node("SaveGame")
	saves.path="res://build/archipelago.mws"
	var h = t.harbor
	h.intro(6.7)
	check(h.home.position.y>5,"Crane lift")
	await photo("home-incoming")
	h.intro(22)
	# Construction is available after the opening tasks.
	t.sack = true
	check(h.home.position==h.HOME,"Delivered home")
	if "--photos" in OS.get_cmdline_user_args():
		await view(Vector3(170,2,6),30)
		await photo("mechanic-house")
	t.bonus()
	for component in t.inv.COMPONENTS:
		t.inv.add(component,100)
	t.energy.level = 4
	t.energy.industry = 3
	t.energy.ranks = [6,3,5]
	check(inv.counts.wood==100 and t.supplies.gear==100,"All resources")
	t.player.position = h.HOME+Vector3(0,0,2.4)
	t.improve_home()
	h._physics_process(6.0)
	check(t.home_rank==2 and t.carry_limit()==35,"Home upgrade")
	builder.record_product(&"copper")
	builder.select(K.DRAWBENCH)
	check(builder.preview==null,"Research gate")
	t.energy.start(2,5)
	t.energy.tick(180)
	check(builder.learned==1,"Paid study")
	await photo("research")
	t.close()
	await view(t.anchor)
	var dock = await put(K.PORT,t.anchor)
	check(not t.port(),"Unfinished port")
	complete(dock)
	var store = await put(K.STORE,Vector3(159,2,0))
	for job in store.get_children():
		if job.has_method("update_job"):
			job.update_job(store.work.duration*0.32)
	await photo("building")
	check(saves.save_game() and saves.load_game(),"Save during work")
	dock=t.port()
	store=get_nodes_in_group("buildings")[1]
	check(store.work.left>0,"Restored work")
	complete(store)
	await frames()
	t.buy(&"gear")
	t.deliver(16)
	check(dock.processor.total()==0,"No early unload")
	await view(Vector3(185,3,0),55)
	t.deliver(1)
	hud.toast.hide()
	for entry in hud.floats:
		entry[1]=2.0
	await photo("port-unload")
	t.deliver(4)
	check(dock.processor.stock.gear==5 and t.merchant.visible,"Ship stays")
	t.deliver(4)
	check(t.merchant.position.x>200,"Departure")
	t.deliver(15)
	current_scene.get_node("Player").position=Vector3(170,2.1,0)
	for i in 10:
		t.transfer(dock,&"gear",true)
	check(t.burden()<=t.carry_limit() and t.pack.gear==5,"Carry")
	t.close()
	dock.processor.stock.ore=20
	for i in 10:
		t.transfer(dock,&"ore",true)
	check(t.burden()==32,"Weight limit")
	t.close()
	check(t.pack.ore==2,"Ore carried after filling bag")
	await view(Vector3(165,2,0))
	key(KEY_B)
	key(KEY_7)
	await place(Vector3(179.5,3,-4.5))
	check(not paused,"Port output selector")
	t.choose(dock,&"ore")
	await place(store.position+Vector3.UP)
	check(dock.outgoing.size()==1,"Port conveyor valid "+hud.build_status.text)
	var belt = dock.outgoing[0]
	key(KEY_ESCAPE)
	var drive = site(K.POLE,166,6)
	var source = site(K.STATION,159,7)
	grid.spools+=1
	grid.wire(drive,source)
	complete(belt)
	for i in 10:
		belt._physics_process(0.1)
	check(belt.slots.size()==3 and dock.available(&"ore")==15,"Three cargo slots")
	var demo=current_scene.get_node("Demolition")
	demo.ask_upgrade(belt)
	demo.accept()
	complete(belt)
	check(belt.tier==2,"Speed improvement")
	check(saves.restore(saves.snapshot()),"Restore three items")
	dock=t.port()
	store=get_nodes_in_group("buildings")[1]
	belt=dock.outgoing[0]
	check(belt.slots.size()==3 and dock.available(&"ore")==15,"Three reserved after reload")
	t.fleet=[1,1,1]
	check(t.add_route(0,dock,store,&"ore"),"Truck created")
	t.drive(t.routes[0],0.2)
	check(t.routes[0].load==6,"Truck capacity")
	var before=t.routes[0].points
	var obstacle = Factory.new()
	builder.add_child(obstacle)
	obstacle.setup(K.POLE)
	obstacle.position=Vector3(165,2,0)
	obstacle.paid=Factory.CATALOG[K.POLE].cost.duplicate()
	obstacle.finish()
	builder.built.emit()
	await frames()
	check(t.routes[0].points!=before,"Replan around obstacle")
	obstacle.free()
	await frames()
	check(t.routes[0].points==before,"Replan after removal")
	t.explore()
	t.explore()
	t.close()
	check(t.islands.size()==2,"Two islands")
	t.player.position = t.harbor.HOME
	t.travel_to(1)
	check(not t.ferry and t.player.position==t.harbor.HOME,"Walk to pier first")
	t.player.position = t.land.QUAYS[0]+Vector3(0,0,6)
	t.travel_to(1)
	check(is_instance_valid(t.ferry) and t.land.region(t.player.position)==0,"Ferry departs continuously")
	for i in 550:
		if not t.ferry:
			break
		t.advance_ferry(0.1)
	check(not t.ferry and t.land.region(t.player.position)==1,"Ferry arrival")
	await view(Vector3(289,2,-84),75)
	var iron = await put(K.PORT,t.land.QUAYS[1])
	complete(iron)
	await view(Vector3(290,2,-84),66)
	key(KEY_B)
	builder.select(K.COPPER_MINE)
	builder.preview.position=Vector3(298,2,-84)
	check(builder.validate_site()!="","Reject copper on iron")
	builder.preview.position=Vector3(286,2,-80)
	check(builder.validate_site()!="","Reject bare land")
	key(KEY_ESCAPE)
	var mine = await put(K.MINE,Vector3(298,2,-84))
	complete(mine)
	var station = await put(K.STATION,Vector3(290,2,-84))
	complete(station)
	var pole = await put(K.POLE,Vector3(294,2,-78))
	complete(pole)
	grid.wire(mine,pole)
	grid.wire(station,pole)
	mine.processor.tick(3,mine.powered)
	check(mine.processor.stock.ore>0,"Remote production")
	hud.toast.hide()
	await photo("iron-town")
	await view(t.land.QUAYS[2])
	var copper = await put(K.PORT,t.land.QUAYS[2])
	complete(copper)
	iron.processor.stock.ore=17
	t.launch(1,2,&"ore")
	var ship=t.routes.back()
	t.drive(ship,1)
	check(ship.load==12,"Real port stock")
	check(saves.save_game() and saves.load_game(),"Fleet and cargo restore")
	ship=t.routes.back()
	check(ship.load==12 and t.pack.gear==5 and t.home_rank==2,"Persistent logistics")
	t.drive(ship,40)
	check(t.port(2).processor.stock.ore==12 and t.port(1).processor.stock.ore==5,"Port to port")
	check(get_nodes_in_group("belts")[0].tier==2,"Belt upgrade restored")
	hud.hints.hide()
	await view(Vector3(271,2,0),368)
	await photo("archipelago")
	var legacy = saves.snapshot()
	legacy.erase("learned")
	legacy.transport = {"fleet":[0,0,0],"order":{},"islands":0,"routes":[]}
	legacy.buildings = [legacy.buildings[0]]
	legacy.buildings[0].pose.origin = Vector3(54,1.8,0)
	legacy.cables=[]
	legacy.belts=[]
	legacy.remaining=[]
	check(saves.restore(legacy) and t.port().position==t.anchor,"Legacy dock relocation")
	check(get_nodes_in_group("buildings")[0].type_id==K.STORE,"Inland buffer retained")
	print("Archipelago failures: ",failures)
	quit(failures)
