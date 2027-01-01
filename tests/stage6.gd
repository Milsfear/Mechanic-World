extends "res://tests/stage5.gd"


func run() -> void:
	await scene_changed
	central_fixture()
	await frames()
	builder = current_scene.get_node("Construction")
	camera = root.get_camera_3d()
	saves = current_scene.get_node("SaveGame")
	var grid := current_scene.get_node("Grid")
	var inv := current_scene.get_node("Player/Inventory")
	var pivot := current_scene.get_node("Player/Pivot")
	pivot.top_level = true
	pivot.position = Vector3(0,3,9)
	pivot.rotation.y = 0
	pivot.arm.rotation_degrees.x = -61
	pivot.distance = 47
	camera.position.z = 47
	var available := {&"wood":0,&"stone":0}
	for deposit in get_nodes_in_group("deposits"):
		if available.has(deposit.kind):
			available[deposit.kind] += deposit.amount
		if absf(deposit.position.x)<16 and deposit.position.z > -5 and deposit.position.z < 24:
			deposit.harvest(inv)
	print("Island resources ",available)
	await frames()
	inv.add(&"wood",100)
	inv.add(&"stone",100)
	builder.select(K.AUTO)
	check(builder.preview == null, "Automotive locked")
	for item in builder.MILESTONES:
		builder.record_product(item)
		var tech = current_scene.get_node("Transport").energy
		tech.start(2,tech.ranks[2])
		tech.tick(180)
		current_scene.get_node("Transport").close()
	key(KEY_B)
	await photo("auto-menu")
	key(KEY_ESCAPE)
	var motor := await build(K.MOTOR,-6,6)
	var frame := await build(K.FRAME,6,6)
	var plant := await build(K.AUTO,0,13)
	var store := await build(K.STORE,0,20)
	var gears := await build(K.PRESS,-12,6)
	var coils := await build(K.WINDER,-6,0)
	var iron := await build(K.SMELTER,12,6)
	await build(K.STATION,-7.5,14)
	await build(K.STATION,7.5,14)
	await build(K.STATION,0,5)
	await build(K.STATION,0,-3)
	fixture_pole_tier=3
	await build(K.POLE,0,1.6)
	await build(K.POLE,-9,10)
	await build(K.POLE,0,9)
	await build(K.POLE,9,10)
	check(grid.load_kw == 325 and grid.supply == 400, "Power for assembly")
	await link(gears,motor)
	await link(coils,motor)
	await link(iron,frame)
	await link(frame,plant)
	await link(motor,plant)
	await link(plant,store)
	# Isolate the last production steps. Stages 4 and 5 test upstream extraction.
	plant.processor.stock.wheel = 8
	plant.processor.stock.glass = 2
	iron.processor.stock.ore = 8
	gears.processor.stock.ingot = 4
	for i in 550:
		await physics_frame
	check(motor.processor.stock.gear == 2 and motor.processor.stock.motor == 0, "Wait for coils without consuming gears")
	coils.processor.stock.wire = 4
	for i in 1400:
		await physics_frame
		if plant.processor.elapsed > plant.processor.seconds*0.8:
			break
	check(plant.processor.running and plant.shell.visible, "Car assembled on moving platform")
	if "--photos" in OS.get_cmdline_user_args():
		root.warp_mouse(camera.unproject_position(plant.position+Vector3.UP))
	await photo("assembly")
	var saved: Dictionary = saves.snapshot()
	check(saves.restore(saved), "Restore during assembly")
	await frames()
	var sites := get_nodes_in_group("buildings")
	plant = sites[2]
	store = sites[3]
	print("Assembly ", plant.title, " ",plant.processor.elapsed," ",plant.shell.visible, " power ", plant.powered, " saved ",saved.buildings[2].elapsed)
	check(plant.shell.visible and plant.processor.elapsed >= saved.buildings[2].elapsed and plant.processor.elapsed < saved.buildings[2].elapsed + 0.1, "Resume workpiece")
	var carried := false
	for i in 1600:
		await physics_frame
		if get_nodes_in_group("belts").back().cargo.visible:
			carried = true
		if store.processor.stock.car == 2:
			break
	check(carried and store.processor.stock.car == 2, "Two cars delivered")
	check(sites[0].processor.total() == 0 and sites[1].processor.total() == 0 and plant.processor.total() == 0, "No duplicate components")
	print("Stage 6 failures: ", failures)
	quit(1 if failures else 0)
