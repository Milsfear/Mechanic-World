extends "res://tests/fieldwork.gd"

var forge


func cycle(id):
	forge.start(id)
	check(forge.jobs.has(forge.RECIPES[id].slot),"Start "+id)
	forge.tick(forge.RECIPES[id].time)


func run():
	await scene_changed
	builder = current_scene.get_node("Construction")
	saves = current_scene.get_node("SaveGame")
	saves.path = "res://build/test_metal.mws"
	p = current_scene.get_node("Player")
	t = current_scene.get_node("Transport")
	t.harbor.intro(27)
	t.sack = true
	forge = t.forge
	var kit = t.kit
	var inv = t.inv
	await approach(173,10.4)
	await interact()
	forge.menu()
	check(not paused and forge.blocked("kiln")!="" and forge.blocked("ingot")!="","Empty inventory")
	inv.add(&"wood",60)
	inv.add(&"stone",14)
	forge.start("kiln")
	forge.start("furnace")
	check(forge.jobs.size()==2 and inv.counts.stone==0 and inv.counts.wood==56,"Parallel construction")
	forge.tick(10)
	check(forge.built.kiln and not forge.built.furnace,"Independent clocks")
	t.workbench()
	check(t.column.get_children().any(func(row): return row is Button and row.text=="Углежог"),"First station on home page")
	t.craft_menu()
	check(not t.column.get_children().any(func(row): return row is Button and row.text.contains("Углежог")),"Finished kiln removed from bench")
	forge.menu()
	forge.start("coal")
	forge.start("coal")
	forge.tick(14)
	check(inv.counts.wood==53 and not t.chest.has(&"coal"),"Single payment")
	check(saves.save_game() and saves.load_game(),"Resume burn")
	forge.tick(1.1)
	check(t.chest.get(&"coal")==2 and forge.built.furnace,"Charcoal")
	t.workbench()
	check(t.column.get_children().any(func(row): return row is Button and row.text=="Углежог и печь"),"Both stations at home")
	forge.menu()
	t.pack[&"ore"] = 2
	forge.start("ingot")
	check(t.chest.coal==2 and t.pack.ore==2,"No partial payment")
	t.chest[&"ore"] = 31
	t.chest[&"copper_ore"] = 3
	forge.start("ingot")
	forge.start("coal")
	check(t.pack.ore==0 and t.chest.ore==30 and t.chest.coal==0,"Split payment")
	check(t.shade.visible,"Stay in furnace")
	forge.tick(8)
	var countdowns = []
	for row in t.column.get_children():
		if row.has_meta("forge_slot"):
			countdowns.append(row.text)
	check(countdowns.size()==2 and " ".join(countdowns).contains("12 с") and " ".join(countdowns).contains("7 с"),"Live job labels")
	await photo("metal_yard")
	forge.tick(12)
	check(t.chest.get(&"ingot")==1 and t.chest.coal==2,"Smelt iron")
	cycle("copper")
	for id in ["part","gear","wire","coil"]:
		forge.start(id)
		check(not forge.jobs.has("bench"),"No home crafting "+id)
	check(t.chest.copper==1,"Copper kept")
	var legacy_job = forge.snapshot()
	legacy_job.jobs["bench"] = {"id":"wire","left":1.0}
	check(forge.valid(legacy_job,kit.snapshot()),"Previously paid order")
	forge.restore(legacy_job)
	forge.tick(2)
	forge.tick(2)
	check(t.chest.wire==2 and forge.blocked("wire")!="","Finish only once")
	for i in 7:
		cycle("coal")
		cycle("ingot")
	t.player.position = Vector3(179,2,-4)
	inv.add(&"credits",60)
	t.trade.change(&"gear",2,false)
	t.trade.checkout()
	t.deliver(21)
	for i in 2:
		t.trade.pickup(&"gear",false)
	t.close()
	await approach(173,10.4)
	t.unload()
	check(t.chest.ingot==8 and t.chest.get(&"gear")==2 and inv.counts.credits==0,"Imported cart gears")
	inv.add(&"fiber",5)
	kit.craft()
	kit.tick(20)
	kit.collect(&"ore",5)
	forge.menu()
	await photo("metal_menu")
	forge.start("cart")
	check(forge.cart_pending() and t.chest.ingot==0 and t.chest.gear==0 and inv.counts.wood==13,"Upgrade cost")
	forge.tick(12)
	check(saves.save_game() and saves.load_game(),"Save assembly")
	forge.tick(18)
	check(kit.metal and kit.capacity()==300 and kit.mass()==30 and kit.steel_frame.visible,"Preserve cargo")
	kit.collect(&"ore",45)
	check(kit.mass()==300 and not kit.can_load(&"coal"),"300 kg limit")
	check(saves.save_game() and saves.load_game() and kit.mass()==300 and kit.metal,"Restore full cart")
	kit.pushing = true
	Input.action_press("move_back")
	for i in 18: await physics_frame
	Input.action_release("move_back")
	await photo("metal_cart")
	var invalid = kit.snapshot()
	invalid.metal = false
	check(not kit.valid(invalid),"Wooden cart still limited")
	var bad = forge.snapshot()
	bad.jobs["kiln"] = {"id":"ingot","left":9.0}
	check(not forge.valid(bad,kit.snapshot()),"Reject incompatible job")
	var store = Factory.new()
	builder.add_child(store)
	store.setup(K.STORE)
	store.position = Vector3(140,2,6)
	store.finish()
	store.processor.stock.ore = 7
	var old = saves.snapshot()
	for record in old.buildings:
		if record.has("stock"):
			record.stock.erase(&"coal")
			record.stock.erase(&"part")
	old.transport.erase("forge")
	old.transport.erase("kit")
	check(saves.restore(old) and not kit.metal and not forge.built.kiln,"Legacy defaults")
	var stock = t.sites().filter(func(site): return site.type_id==K.STORE)[0].processor.stock
	check(stock.ore==7 and stock.get(&"coal")==0 and stock.get(&"part")==0,"Upgrade old warehouse")
	await approach(173,10.4)
	t.chest = {&"wire":1,&"gear":2,&"ingot":8}
	var wires = t.grid.spools
	t.harbor.intro(27)
	t.player.position = t.anchor+Vector3(5.5,1,-4.5)
	t.inv.add(&"credits",15)
	t.deliver(15)
	t.trade.buy(&"spool",true)
	t.deliver(21)
	t.trade.pickup(&"spool",false)
	check(t.grid.spools==wires+1 and t.chest.wire==1,"Delivered cable")
	await approach(173,10.4)
	t.close()
	cycle("cart")
	check(kit.near_cart() and kit.metal and kit.capacity()==300,"Build without wooden cart")
	print("First metal failures: ",failures)
	quit(failures)
