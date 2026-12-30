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
	pivot.arm.rotation_degrees.x = -65
	pivot.distance = 31
	camera.position.z = 31
	inv.add(&"wood",40)
	inv.add(&"stone",40)
	var mine := await build(K.MINE,-6.6,6)
	var furnace := await build(K.SMELTER,6.6,6)
	var station := await build(K.STATION,0,6)
	station.set_tier(2)
	fixture_pole_tier = 2
	await build(K.POLE,0,10)
	key(KEY_B)
	key(KEY_7)
	await place(mine.position+Vector3.UP)
	await place(furnace.position+Vector3.UP)
	check(builder.linking and get_nodes_in_group("belts").is_empty(), "Obstacle blocks straight route")
	key(KEY_ESCAPE)
	var before = inv.counts.duplicate()
	var cost = {&"credits":6,&"roller":3,&"strip":2,&"fasteners":2}
	var corner := await build(K.CORNER,0,14)
	await link(mine,corner)
	await link(corner,furnace)
	check(cost.keys().all(func(k): return inv.counts[k]==before[k]-cost[k]), "Two belts and one corner paid")
	check(grid.pulses.paths.size() == 3, "Active branches")
	var saved := {}
	for i in 1170:
		await physics_frame
		var first := get_first_node_in_group("belts")
		if saved.is_empty() and first.travel > first.length_m:
			saved = saves.snapshot()
	check(furnace.processor.stock.ingot > 0, "Routed iron")
	await photo("corner")
	grid.switch_station(station)
	check(grid.pulses.paths.is_empty(), "No dead pulses")
	check(not saved.is_empty() and saves.restore(saved), "Corner in transit restored")
	await frames()
	var turns := get_nodes_in_group("buildings")
	var dialog := current_scene.get_node("Demolition")
	dialog.ask(turns.back())
	dialog.accept()
	await frames()
	check(get_nodes_in_group("belts").is_empty() and cost.keys().all(func(k): return inv.counts[k]==before[k]-cost[k]*0.5), "Turn and two belts refunded")
	print("Corner failures: ", failures)
	quit(1 if failures else 0)
