extends "res://tests/stage5.gd"


func site(id,x,z):
	var node := Factory.new()
	builder.add_child(node)
	node.setup(id)
	node.position = Vector3(x,2,z)
	node.paid = Factory.CATALOG[id].cost.duplicate()
	node.finish()
	return node


func run():
	await scene_changed
	central_fixture()
	await frames()
	builder = current_scene.get_node("Construction")
	camera = root.get_camera_3d()
	saves = current_scene.get_node("SaveGame")
	var t = current_scene.get_node("Transport")
	var grid = current_scene.get_node("Grid")
	var hud = builder.hud
	var inv = builder.inventory
	var pivot = builder.pivot
	var event := InputEventKey.new()
	event.keycode = KEY_SPACE
	event.pressed = true
	pivot.rotation.y = 2
	pivot.arm.rotation.x = -1.3
	pivot.top_level = true
	pivot._unhandled_input(event)
	check(not pivot.top_level and is_equal_approx(pivot.rotation.y,deg_to_rad(21)) and pivot.distance==45.0,"Home view")
	event.physical_keycode = KEY_I
	hud._unhandled_input(event)
	check(not hud.hints.visible,"Hide keys")
	hud._unhandled_input(event)
	inv.add(&"wood",5)
	await photo("pickup")
	inv.add(&"wood",95)
	inv.add(&"stone",100)
	await photo("island-new")
	t.settings()
	check(not paused,"Settings pause")
	await photo("settings")
	t.close()
	t.jump(t.anchor+Vector3(4,1,0))
	pivot.camera.position.z = 43
	await frames()
	await photo("pier")
	key(KEY_B)
	builder.select(K.PORT)
	await place(t.anchor)
	var dock = t.port()
	if not dock:
		push_error(hud.build_status.text)
		quit(1)
		return
	t.shop()
	await photo("trade")
	t.buy(&"gear")
	check(dock.processor.total()==0,"No instant goods")
	t.jump(Vector3(188,1,0))
	pivot.rotation.y = 0
	pivot.distance = 49
	camera.position.z = 49
	t.deliver(15.6)
	await photo("arrival")
	t.deliver(7)
	t.deliver(15)
	check(dock.processor.stock.gear==5,"Unloaded")
	var gen = site(K.STATION,0,5)
	var pole = site(K.POLE,0,8)
	var furnace = site(K.SMELTER,0,12)
	var silo = site(K.SILO,-7,12)
	var store = site(K.STORE,7,12)
	grid.rebuild()
	check(not gen.powered and not furnace.powered,"No auto-connect")
	grid.spools = 2
	t.close()
	t.jump(Vector3(0,3,9))
	pivot.rotation.y=0
	await frames()
	t.start("wire")
	var escape := InputEventKey.new()
	escape.pressed = true
	escape.keycode = KEY_ESCAPE
	t._input(escape)
	check(t.mode=="" and not hud.build_status.visible,"Escape cable mode")
	t.start("wire")
	for target in [gen,pole,pole,furnace]:
		t.click=camera.unproject_position(target.position+Vector3.UP*3.7)
		t.pick()
	t.stop_mode()
	check(furnace.powered and grid.spools==0,"Manual circuit")
	grid.wire(gen,pole)
	check(not furnace.powered and grid.spools==1,"Detach")
	grid.wire(pole,gen)
	silo.processor.stock.ore=8
	key(KEY_B)
	key(KEY_7)
	await place(silo.position+Vector3.UP)
	check(not paused and t.shade.visible,"Choose ore in silo")
	t.column.get_child(1).pressed.emit()
	await place(furnace.position+Vector3.UP)
	check(not builder.linking and silo.outgoing.size()==1,"Silo output")
	var belt = silo.outgoing[0]
	belt._physics_process(3)
	check(furnace.processor.stock.ore==1,"Ore delivered")
	store.processor.stock.car=1
	store.processor.stock.motor=1
	store.processor.stock.coil=1
	t.make(0)
	t.make(1)
	t.make(2)
	t.explore()
	t.explore()
	t.close()
	check(t.fleet==[1,1,1] and t.islands.size()==2,"Fleet")
	check(t.add_route(0,dock,store,&"gear"),"Truck")
	var grids = {}
	var outward = t.roads.road(dock,store,grids)
	var inward = t.roads.road(store,dock,grids)
	check(grids.size()==1 and outward.size()>1 and inward.size()>1 and outward==t.roads.road(dock,store,grids),"Shared road grid restores endpoints")
	var export_dock = site(K.PORT,268,-84)
	export_dock.processor.stock.ore=12
	export_dock.processor.stock.copper_ore=4
	t.launch(1,0,&"ore")
	t.add_route(2,export_dock,silo,&"copper_ore")
	t.buy(&"wire")
	for r in t.routes:
		t.drive(r,1)
	var snapshot = saves.snapshot()
	var bad = snapshot.duplicate(true)
	bad.transport.routes[0].distance = NAN
	check(not saves.restore(bad) and saves.snapshot()==snapshot,"Reject invalid route before replacing trucks")
	saves.path="res://build/test_logistics.mws"
	check(saves.save_game() and saves.load_game(),"Reload")
	check(grid.links.size()==2 and t.routes.size()==3 and not t.order.is_empty(),"Logistics restored")
	for r in t.routes:
		t.drive(r,80)
	check(t.port().processor.stock.ore==12,"Ship")
	check(t.routes[0].b.processor.stock.gear==4,"Truck unloaded")
	check(t.routes[2].b.processor.stock.copper_ore==4,"Air")
	t.garage()
	await photo("garage")
	t.close()
	hud.hints.hide()
	t.jump(Vector3(80,2,0))
	pivot.distance=212
	camera.position.z=212
	await photo("islands")
	for record in snapshot.buildings:
		if record.kind in [K.POLE,K.STATION]:
			record.erase("stock")
	snapshot.erase("cables")
	snapshot.erase("transport")
	check(saves.restore(snapshot) and grid.cables.size()==2,"Legacy network")
	var center = site(K.STORE,0,-12)
	var outputs = []
	for n in 4:
		var producer = site(K.MINE,-9,-18+n*4)
		var receiver = site(K.SMELTER,9,-18+n*4)
		for pair in [[producer,center],[center,receiver]]:
			var line = preload("res://game/production/belt.gd").new()
			builder.add_child(line)
			var result = line.route(pair[0],pair[1],true,&"ore")
			check(result.is_empty()==(n<3),"Port limit 3 in / 3 out")
			if result.is_empty():
				line.finish()
				if pair[0]==center:
					outputs.append(line)
			else:
				line.free()
	grid.spools += 1
	grid.wire(site(K.STATION,7,-17),site(K.POLE,0,-14))
	center.processor.stock.ore=1
	for line in outputs:
		line._physics_process(0.1)
	check(center.available(&"ore")==0,"Shared stock reservation")
	for line in outputs:
		line._physics_process(10)
	check(center.processor.total()==0 and outputs[0].destination.processor.stock.ore==1,"Single transfer")
	print("Logistics failures: ",failures)
	quit(failures)
