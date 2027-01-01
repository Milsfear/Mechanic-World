extends "res://tests/fieldwork.gd"


func press_key(code: Key):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	root.push_input(event)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event)


func run():
	await scene_changed
	builder = current_scene.get_node("Construction")
	saves = current_scene.get_node("SaveGame")
	saves.path = "res://build/test_kit.mws"
	p = current_scene.get_node("Player")
	t = current_scene.get_node("Transport")
	t.harbor.intro(27)
	var kit = t.kit
	var inv = t.inv
	await approach(t.harbor.HOME.x,10.4)
	kit.take()
	t.sack = true
	check(kit.owned and kit.valid({}) and inv.gathered.wood==0,"Free starter kit")
	inv.collect(&"wood",15)
	inv.collect(&"stone",9)
	inv.collect(&"fiber",10)
	check(kit.owned,"Keep starter tools")
	inv.collect(&"stone",1)
	t.unload()
	kit.craft()
	check(kit.making>0 and inv.counts.wood==3 and inv.counts.fiber==5,"Craft cost")
	check(saves.save_game() and saves.load_game(),"Resume cart build")
	kit.take()
	check(kit.owned,"Spent resources count")
	await photo("kit_bench")
	t.close()
	check(kit.making>19 and not kit.cart.visible,"Craft timer restored")
	kit.making = 0.1
	for i in 10: await physics_frame
	p.position = t.harbor.HOME+Vector3(0,0.12,2.38)
	await frames()
	kit.handle(KEY_Q)
	check(kit.near_cart() and kit.pushing,"Cart at home")
	Input.action_press("move_back")
	for i in 15: await physics_frame
	Input.action_release("move_back")
	check(kit.pushing and absf(kit.wheel.rotation.x)>0.1,"Push cart")
	check(kit.clear_spot(kit.cart.position,0.7),"Cart outside home")
	check(not t.hud.prompt.visible,"No conflicting actions")
	await photo("kit_cart")
	kit.handle(KEY_Q)
	await frames()
	check(not kit.pushing,"Park")
	await approach(148,-7)
	kit.cart.position = Vector3(150,2,-7)
	kit.pushing = false
	press_key(KEY_Z)
	check(not kit.has_node("Dynamo") and kit.installed()==null,"No generator on Z")
	var machine = Factory.new()
	builder.add_child(machine)
	machine.setup(K.DYNAMO)
	machine.position = Vector3(143,2,-7)
	machine.paid = Factory.CATALOG[K.DYNAMO].cost.duplicate()
	machine.finish()
	machine.burn = 10.0
	check(kit.installed()==machine and kit.powered(p.target),"Construction generator")
	Input.action_press("interact")
	await frames()
	check(p.get_node("Mechanic").breaker.visible,"Electric breaker")
	await photo("kit_mine")
	for i in 125:
		machine.burn = 10.0
		await physics_frame
	Input.action_release("interact")
	check(kit.cargo.get(&"ore")==5 and kit.mass()==30 and t.burden()==0,"Direct cart harvest")
	check(saves.save_game() and saves.load_game() and kit.mass()==30 and kit.installed()!=null,"Reload equipment")
	var invalid = kit.snapshot()
	invalid.cargo.ore = 21
	check(not kit.valid(invalid),"Reject overweight")
	p.tool_levels.pick=2
	await approach(148,9)
	check(p.tools and not kit.powered(p.target) and p.yield_count()==2,"Pickaxe outside range")
	await approach(148,-7)
	kit.installed().burn = 0.2
	await interact()
	for i in 65: await physics_frame
	check(not p.working and kit.mass()==30,"Power expiry")
	kit.handle(KEY_Z)
	check(not kit.has_node("Dynamo") and kit.installed()!=null,"Z cannot remove station")
	var store = Factory.new()
	builder.add_child(store)
	store.setup(K.STORE)
	store.position = Vector3(144,2,-7)
	store.finish()
	t.manual()
	kit.move_item(&"ore",false,store)
	check(store.available(&"ore")==5 and kit.mass()==0,"Unload to warehouse")
	store.processor.stock.ore = 25
	kit.move_item(&"ore",true,store)
	check(kit.mass()==120 and store.available(&"ore")==5,"Load to limit")
	kit.move_item(&"ore",false,null)
	check(t.burden()==30 and kit.mass()==90,"Respect personal limit")
	t.close()
	await approach(t.harbor.HOME.x,10.4)
	kit.cart.position = p.position
	t.unload()
	check(t.chest.get(&"ore")==20 and kit.mass()==0,"Unload all")
	t.close()
	await approach(157,5)
	kit.cart.position = p.position+Vector3.RIGHT*2
	kit.handle(KEY_Z)
	kit.installed().position = p.position+Vector3.RIGHT*5
	kit.installed().burn = 10.0
	var wood = inv.counts.wood
	await interact()
	check(p.get_node("Mechanic").saw.visible,"Electric saw")
	for i in 40: await physics_frame
	check(kit.cargo.get(&"wood",0)>0 and inv.counts.wood==wood,"Cart separate from building stock")
	kit.move_item(&"wood",false,null)
	check(inv.counts.wood>wood and inv.gathered.wood==15+int(inv.counts.wood-wood)+kit.cargo.wood,"No double counting")
	t.close()
	kit.restore({})
	check(not kit.owned and not kit.cart.visible and not kit.has_node("Dynamo") and kit.mass()==0,"Reset on legacy load")
	print("Field kit failures: ",failures)
	quit(failures)
