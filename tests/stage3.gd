extends "res://tests/stage2.gd"

const Factory = preload("res://game/building/factory.gd")
var grid: Node


func fixture(kind: int, x: float, z: float) -> Factory:
	var site := Factory.new()
	site.setup(kind)
	site.position = Vector3(x,2,z)
	builder.add_child(site)
	site.finish()
	return site


func photo(label: String) -> void:
	if "--photos" in OS.get_cmdline_user_args():
		await frames()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/" + label + ".png")


func run() -> void:
	await scene_changed
	central_fixture()
	await frames()
	builder = current_scene.get_node("Construction")
	grid = current_scene.get_node("Grid")
	camera = root.get_camera_3d()
	var inventory := current_scene.get_node("Player/Inventory")
	var pivot := current_scene.get_node("Player/Pivot")
	pivot.top_level = true
	pivot.position = Vector3(0,3,8)
	pivot.rotation_degrees.y = 14
	pivot.arm.rotation_degrees.x = -42
	pivot.distance = 35
	camera.position.z = 35
	inventory.counts.credits = 102
	var sites := [Vector3(-6,2,5),Vector3(6,2,5),Vector3(-5,2,12),Vector3(0,2,8)]
	for i in 4:
		key(KEY_B)
		key(KEY_5 if i == 3 else KEY_1 + i)
		if i == 3:
			if "--photos" in OS.get_cmdline_user_args():
				root.warp_mouse(camera.unproject_position(sites[i]))
			await frames()
			check(grid.reach.visible == builder.preview.visible, "Range display")
			await photo("power-menu")
		await place(sites[i])
		check(get_nodes_in_group("buildings").size() == i+1, "Placement %d" % i)
		if i == 2:
			check(grid.supply == 0 and grid.load_kw == 0 and grid.stopped == 2, "No direct service")
	var built := get_nodes_in_group("buildings")
	if built.size() != 4:
		quit(1)
		return
	var station: Factory = built[0]
	var mine: Factory = built[1]
	var furnace: Factory = built[2]
	var pole: Factory = built[3]
	check(inventory.counts.credits==0 and inventory.counts.fasteners==98 and inventory.counts.winding==99, "Pole price")
	check(grid.supply == 0 and grid.links.is_empty(), "Manual wiring required")
	grid.spools = 12
	for site in [station,mine,furnace]:
		grid.wire(site,pole)
	check(grid.supply == 100 and grid.load_kw == 100 and grid.links.size() == 3, "Full load")
	check(mine.powered and furnace.powered and mine.is_processing(), "Machines running")
	check(furnace.furnace.mesh.material.emission_enabled, "Furnace lit")
	await photo("power-on")
	var screen := camera.unproject_position(station.global_position + Vector3.UP * 2)
	if "--photos" in OS.get_cmdline_user_args():
		root.warp_mouse(screen)
		await frames()
		var toggle := InputEventKey.new()
		toggle.pressed = true
		toggle.physical_keycode = KEY_F
		grid._unhandled_input(toggle)
	else:
		grid.switch_request = screen
	await frames()
	check(grid.load_kw == 0 and grid.stopped == 2 and not pole.powered, "Blackout")
	check(not mine.is_processing() and not furnace.furnace.mesh.material.emission_enabled, "Machines stopped")
	await photo("power-off")
	grid.switch_station(station)
	check(mine.powered and furnace.powered, "Restart")
	var extra := fixture(Factory.Kind.MINE, 5, 12)
	grid.wire(extra,pole)
	check(not grid.connected(extra,pole),"Fourth wire refused")
	pole.set_tier(3)
	grid.wire(extra,pole)
	grid.rebuild()
	check(grid.stopped == 1 and not extra.powered and mine.powered and furnace.powered, "Overload priority")
	await photo("power-shortage")
	var far_pole := fixture(Factory.Kind.POLE, 20, 8)
	var far_station := fixture(Factory.Kind.STATION, 27, 8)
	grid.wire(far_station,far_pole)
	grid.rebuild()
	check(far_pole.powered and grid.supply == 200 and not extra.powered, "Isolated grids")
	var bridge := fixture(Factory.Kind.POLE, 13, 8)
	grid.wire(bridge,pole)
	grid.wire(bridge,far_pole)
	grid.rebuild()
	check(grid.load_kw == 140 and extra.powered and grid.stopped == 0, "Multi-hop power")
	check(grid.circuits[pole] == grid.circuits[far_pole], "Merged networks")
	grid.switch_station(far_station)
	check(not extra.powered and grid.load_kw == 100, "Load shedding")
	grid.switch_station(far_station)
	grid.wire(bridge,pole)
	grid.wire(extra,pole)
	bridge.position.x = 14.1
	grid.wire(bridge,pole)
	grid.wire(bridge,extra)
	grid.rebuild()
	check(grid.circuits[pole] != grid.circuits[far_pole], "Span limit")
	check(extra.powered and grid.circuits[extra] == grid.circuits[far_pole], "Alternative line")
	var remote := fixture(Factory.Kind.MINE, 30.1, 8)
	grid.wire(remote,far_pole)
	grid.rebuild()
	check(not remote.powered and not grid.circuits.has(remote), "Service limit")
	remote.position.x = 30
	grid.wire(remote,far_pole)
	grid.rebuild()
	check(remote.powered, "Service inclusive at 10 m")
	print("Stage 3 failures: ", failures)
	quit(1 if failures else 0)
