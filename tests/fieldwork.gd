extends "res://tests/stage5.gd"

var p
var t

func interact():
	Input.action_press("interact")
	await frames()
	Input.action_release("interact")


func approach(x,z):
	p.position=Vector3(x,2.1,z)
	await frames()


func run():
	await scene_changed
	builder=current_scene.get_node("Construction")
	saves=current_scene.get_node("SaveGame")
	saves.path="res://build/test_field.mws"
	p=current_scene.get_node("Player")
	t=current_scene.get_node("Transport")
	t.harbor.intro(27)
	var inv=builder.inventory
	await approach(173,10.4)
	await interact()
	check(not paused and t.by_home(),"E at home")
	t.take_tools()
	t.close()
	check(p.tools and t.carry_limit()==15,"Free toolkit")
	for x in [169,165,161]:
		await approach(x,14)
		check(p.target and p.target.kind==&"fiber","Find tall grass")
		await interact()
		for i in 52: await physics_frame
	check(inv.counts.fiber==15,"Gather fiber")
	var tree: Node3D
	for d in get_nodes_in_group("deposits"):
		if d.kind==&"wood" and d.position.x>160 and d.position.z>0 and d.position.z<12:
			tree=d
			break
	await approach(tree.position.x-1,tree.position.z)
	await interact()
	check(p.get_node("Mechanic").axe.visible,"Axe animation")
	for i in 100: await physics_frame
	check(inv.counts.wood>=2,"Wood")
	await approach(173,10.4)
	await interact()
	await photo("workbench")
	t.sew()
	check(not paused and t.sewing>0 and inv.counts.fiber==0,"Craft started")
	if not t.sewing:
		quit(1)
		return
	check(saves.save_game() and saves.load_game(),"Resume crafting")
	for i in 610: await physics_frame
	check(t.sack and not t.backpack and t.carry_limit()==30,"Sack")
	t.inv.add(&"fiber",15)
	t.inv.add(&"wood",2)
	t.sew()
	for i in 610: await physics_frame
	check(t.backpack and t.carry_limit()==45 and p.get_node("Mechanic").backpack.visible,"Backpack")
	t.unload()
	t.close()
	await approach(148,-7)
	await interact()
	check(p.working and p.get_node("Mechanic").pick.visible,"Pick animation")
	await photo("mining")
	for i in 245: await physics_frame
	check(t.pack.get(&"ore")==2,"Iron")
	await approach(148,9)
	await interact()
	for i in 245: await physics_frame
	check(t.pack.get(&"copper_ore")==2 and t.burden()==24,"Copper")
	check(saves.save_game() and saves.load_game() and t.backpack and p.tools and t.burden()==24,"Reload")
	await approach(173,10.4)
	t.unload()
	check(t.burden()==0 and t.chest.get(&"ore")==2,"Unload")
	t.withdraw(&"ore")
	check(t.burden()==6,"Withdraw")
	t.close()
	var store = Factory.new()
	builder.add_child(store)
	store.setup(K.STORE)
	store.position=Vector3(140,2,6)
	store.finish()
	builder.begin_work(store,false)
	await approach(140,9)
	var before = store.work.left
	Input.action_press("interact")
	for i in 30: await physics_frame
	Input.action_release("interact")
	check(before-store.work.left>0.9 and p.get_node("Mechanic").hammer.visible,"Help construction")
	await approach(148,-7)
	t.pack.clear()
	p.tools=false
	await interact()
	for i in 245: await physics_frame
	check(t.pack.get(&"ore")==1,"Bare hands")
	t.pack.ore=floori(t.carry_limit()/t.weight(&"ore"))
	p.tools=true
	check(p.yield_count()==0,"No room")
	t.pack.clear()
	await interact()
	Input.action_press("move_forward")
	await frames()
	Input.action_release("move_forward")
	check(not p.working and t.pack.is_empty(),"Cancel on movement")
	var mine = Factory.new()
	builder.add_child(mine)
	mine.position=Vector3(148,2,-8)
	mine.setup(K.MINE)
	mine.finish()
	await approach(148,-5.3)
	check(p.target==null,"Occupied vein cannot be mined by hand")
	mine.free()
	await frames()
	check(p.target and p.target.kind==&"ore","Reopen vein after removal")
	await approach(167,5)
	var resource=p.target
	var key=resource.kind
	var initial=resource.amount
	p.tools=false
	await interact()
	for i in 102: await physics_frame
	check(resource.amount==initial-1,"Partial hand harvest")
	check(saves.save_game() and saves.load_game(),"Save partial deposit")
	check(p.target and p.target.amount==initial-1 and inv.carried.get(key)==1,"Restore partial deposit and load")
	print("Fieldwork failures: ",failures)
	quit(failures)

