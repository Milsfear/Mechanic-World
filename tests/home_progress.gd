extends "res://tests/logistics.gd"


func deposit(index):
	for node in get_nodes_in_group("deposits"):
		if node.get_meta("index")==index and not node.is_queued_for_deletion():
			return node
	return null


func run():
	await scene_changed
	builder = current_scene.get_node("Construction")
	saves = current_scene.get_node("SaveGame")
	saves.path = "res://build/test_home_progress.mws"
	var t = current_scene.get_node("Transport")
	t.harbor.intro(27)
	t.player.position = t.harbor.HOME
	var p = t.player
	var land = current_scene.get_node("Island")
	await frames()
	t.craft_menu()
	check(not t.column.get_children().any(func(row): return row is Button and row.text.contains("Топор")),"No tools until chest")
	t.take_tools()
	t.craft_menu()
	check(p.tools and t.kit.owned,"Chest kit")
	var wood = deposit(land.home_tree_start)
	var rock = deposit(1)
	check(wood.kind==&"wood" and rock.kind==&"stone","Correct types")
	check(is_equal_approx(p.work_duration(wood,false),1.6),"Base speed")
	t.forge.improve_tool("axe",1)
	check(p.tool_levels.axe==1,"No free upgrade")
	t.inv.add(&"wood",12)
	t.inv.add(&"stone",6)
	t.inv.add(&"fiber",6)
	t.chest[&"ingot"] = 5
	t.craft_menu()
	await photo("workbench_tools")
	t.kit.cart.position = p.position+Vector3(1,0,0)
	t.kit.cart.show()
	t.craft_menu()
	t.scroll.set_deferred("scroll_vertical",500)
	await photo("cart_materials")
	var upgrade = t.column.get_children().filter(func(row): return row is Button and row.text.contains("Улучшить тачку"))
	check(upgrade.size()==1 and upgrade[0].text.contains("×8") and upgrade[0].text.contains("×4") and upgrade[0].text.contains("×2"),"Combined cart cost")
	t.kit.cart.hide()
	t.forge.improve_tool("axe",1)
	t.forge.improve_tool("axe",1)
	check(p.tool_levels.axe==2 and t.inv.counts.stone==4,"No stale double payment")
	check(is_equal_approx(p.work_duration(wood,false),1.2) and is_equal_approx(p.work_duration(rock,false),1.6),"Independent axe")
	t.forge.improve_tool("pick",1)
	t.forge.improve_tool("pick",2)
	t.forge.improve_tool("axe",2)
	check(p.tool_levels.pick==2 and is_equal_approx(p.work_duration(rock,false),1.2),"Steel tools")
	check(is_equal_approx(p.work_duration(wood,true),0.45),"Powered tools")
	t.inv.add(&"credits",20)
	t.energy.start(0,0)
	t.energy.tick(20)
	check(is_equal_approx(t.energy.remaining,140),"Boost at house")
	t.close()
	p.position = Vector3.ZERO
	t.energy.tick(20)
	check(is_equal_approx(t.energy.remaining,120),"No remote bonus")
	p.position = t.harbor.HOME
	t.energy.tick(60)
	check(t.energy.active==-1,"Finish at home")
	var id = land.home_tree_start
	wood.deplete()
	rock.deplete()
	check(land.regrowth.get(id)==180 and not land.regrowth.has(1),"Only trees regenerate")
	await physics_frame
	land._physics_process(65)
	check(not deposit(id) and not deposit(1),"No instant respawn")
	var old_world = saves.snapshot()
	old_world.regrowth[1] = 90.0
	check(saves.restore(old_world) and not land.regrowth.has(1),"Ignore obsolete rock cooldown")
	check(saves.save_game() and saves.load_game(),"Save regrowth")
	check(land.regrowth.has(id) and absf(land.regrowth[id]-115)<1.1 and p.tool_levels=={"axe":2,"pick":2},"Keep timers and tools")
	var pos = land.placements[id].at
	var blocker = site(K.STORE,pos.x,pos.z)
	await frames()
	land._physics_process(116)
	check(not deposit(id) and not deposit(1),"Workshop blocks tree and stone stays depleted")
	blocker.free()
	await frames()
	t.dirty = false
	land._physics_process(1.1)
	check(is_instance_valid(deposit(id)) and deposit(id).amount==5,"Tree returns when unblocked")
	check(t.dirty,"Regrowth invalidates roads")
	var snapshot = saves.snapshot()
	var broken = snapshot.duplicate(true)
	broken.player = Vector3(30,3,20)
	for field in ["facing","pitch","distance","free","view"]:
		broken[field] = "bad"
		check(not saves.restore(broken) and saves.snapshot()==snapshot,"Reject invalid "+field)
		broken[field] = snapshot[field]
	for bad_value in [NAN,INF,-INF]:
		broken.facing = bad_value
		check(not saves.restore(broken) and saves.snapshot()==snapshot,"Reject nonfinite rotation")
	broken.facing = "bad"
	var file = FileAccess.open(saves.path+".invalid",FileAccess.WRITE)
	var bytes = var_to_bytes(broken)
	file.store_32(saves.MAGIC)
	file.store_32(hash(bytes))
	file.store_buffer(bytes)
	file.close()
	check(not saves.load_game(saves.path+".invalid") and saves.snapshot()==snapshot,"Reject malformed file with valid checksum")
	DirAccess.remove_absolute(saves.path+".invalid")
	t.energy.ranks[0] = 3
	builder.select(K.SOLAR)
	check(builder.preview!=null,"Solar preview")
	t.energy.ranks[0] = 0
	var locked = saves.snapshot()
	builder.commit()
	check(saves.snapshot()==locked and builder.preview!=null,"Locked preview cannot charge or build")
	check(saves.restore(snapshot) and not builder.preview and not builder.linking,"Load cancels placement")
	t.energy.ranks[2] = 4
	builder.select(K.BELT)
	check(builder.linking and saves.restore(snapshot) and not builder.linking and not builder.belt,"Load clears belt tool")
	var bad = snapshot.duplicate(true)
	bad.transport.tool_levels.axe = 4
	check(not saves.restore(bad),"Invalid tool rank")
	bad = snapshot.duplicate(true)
	bad.regrowth[land.fiber_start] = 45.0
	check(not saves.restore(bad),"No fiber respawn")
	for part in t.inv.COMPONENTS:
		if part==&"robot":
			snapshot.inventory.erase(part)

	snapshot.transport.erase("tool_levels")
	snapshot.erase("regrowth")
	check(saves.restore(snapshot) and p.tool_levels=={"axe":1,"pick":1},"Legacy defaults")
	print("Home progress failures: ",failures)
	quit(failures)
