extends "res://tests/stage7.gd"


func run():
	await scene_changed
	central_fixture()
	cancel_after_placement=false
	await frames()
	builder=current_scene.get_node("Construction")
	saves=current_scene.get_node("SaveGame")
	dialog=current_scene.get_node("Demolition")
	camera=root.get_camera_3d()
	var grid=current_scene.get_node("Grid")
	var inv=builder.inventory
	var pivot=builder.pivot
	pivot.top_level=true
	pivot.position=Vector3(0,3,9)
	pivot.rotation.y=0
	pivot.arm.rotation_degrees.x=-56
	pivot.distance=36
	camera.position.z=36
	inv.counts.credits=8
	inv.counts.fasteners=4
	key(KEY_B)
	key(KEY_5)
	key(KEY_R)
	await place(Vector3(0,2,10))
	await place(Vector3(7,2,9))
	await place(Vector3(-7,2,9))
	var sites=get_nodes_in_group("buildings")
	check(sites.size()==2 and inv.counts.credits==0 and inv.counts.fasteners==0,"Repeat within budget")
	check(builder.preview and builder.preview.type_id==K.POLE and absf(sites[1].rotation.y)>1.5,"Repeat rotated pole")
	key(KEY_ESCAPE)
	check(not builder.hud.menu.visible and not builder.preview,"Esc clears tool")
	inv.add(&"credits",500)
	inv.add(&"fasteners",50)
	key(KEY_B)
	key(KEY_2)
	await place(Vector3(-6.6,2,6))
	check(builder.preview.type_id==K.MINE,"Repeat mine")
	builder.select(K.CORNER)
	await place(Vector3(-6.6,2,11))
	await place(Vector3(0,2,14))
	check(builder.preview.type_id==K.CORNER,"Repeat turn")
	key(KEY_B)
	key(KEY_7)
	for p in [Vector3(-6.6,3,6),Vector3(-6.6,2.5,11),Vector3(-6.6,2.5,11),Vector3(0,2.5,14)]:
		await place(p)
	check(get_nodes_in_group("belts").size()==2 and builder.linking and not builder.source and builder.selected_item.is_empty(),"Repeat belt")
	key(KEY_ESCAPE)
	key(KEY_B)
	key(KEY_1)
	await place(Vector3(7,2,4))
	key(KEY_ESCAPE)
	sites=get_nodes_in_group("buildings")
	var tower=sites[0]
	grid.spools=12
	check(sites.size()==6,"All sites placed")
	if sites.size()!=6:
		quit(1)
		return
	grid.wire(sites[5],tower)
	grid.wire(sites[2],tower)
	check(tower.through_kw==42,"Initial power")
	for i in 3:
		upgrade(tower)
	check(tower.tier==4 and tower.kw_limit()==500 and tower.wire_limit()==6,"Level IV")
	dialog.ask_upgrade(tower)
	dialog.accept()
	check(saves.restore(saves.snapshot()),"Mid upgrade load")
	tower=get_nodes_in_group("buildings")[0]
	finish_jobs()
	check(tower.tier==5 and tower.kw_limit()==750 and tower.wire_limit()==7,"Level V")
	check(tower.through_kw==42 and tower.wire_count==2 and tower.terminal.position.y>9,"Connections retained")
	dialog.ask_upgrade(tower)
	check(not paused,"No sixth tier")
	check(saves.restore(saves.snapshot()),"Restore tower")
	sites=get_nodes_in_group("buildings")
	tower=sites[0]
	check(tower.paid.credits==44 and tower.paid.fasteners==22 and tower.paid.winding==11 and tower.tier==5,"Cumulative cost")
	check(sites[2].max_tier()==3,"Other tiers unchanged")
	for site in sites:
		if site.indicator:
			check(site.indicator.position==site.terminal.position and absf(site.indicator.offset.y)>60,"Caption clearance")
	pivot.rotation_degrees.y=20
	pivot.arm.rotation_degrees.x=-36
	pivot.position=Vector3(0,5,9)
	pivot.distance=29
	camera.position.z=29
	builder.hud.toast.hide()
	builder.hud.hints.hide()
	await photo("tower")
	pivot.arm.rotation_degrees.x=-89
	await photo("lamp-overhead")
	grid.switch_station(sites[5])
	await photo("lamp-off")
	print("Pole and placement failures: ",failures)
	quit(1 if failures else 0)
