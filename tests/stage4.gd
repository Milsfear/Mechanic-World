extends "res://tests/stage2.gd"

const Processor = preload("res://game/production/processor.gd")
const SITES := [Vector3(-5.5,2,5), Vector3(0,2,6), Vector3(6,2,6), Vector3(6.6,2,12),
	Vector3(-6.6,2,12), Vector3(0,2,16), Vector3(0,2,11)]
const KEYS := [KEY_2,KEY_3,KEY_6,KEY_4,KEY_1,KEY_1,KEY_5]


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
	camera = root.get_camera_3d()
	var inventory := current_scene.get_node("Player/Inventory")
	var grid := current_scene.get_node("Grid")
	var dialog := current_scene.get_node("Demolition")
	var pivot := current_scene.get_node("Player/Pivot")
	pivot.top_level = true
	pivot.position = Vector3(0,3,10)
	pivot.rotation.y = 0
	pivot.arm.rotation_degrees.x = -65
	pivot.distance = 38
	camera.position.z = 38
	inventory.counts.credits = 182
	for i in KEYS.size():
		key(KEY_B)
		key(KEYS[i])
		await place(SITES[i])
		if builder.preview:
			push_error("Placement %d failed" % i)
			quit(1)
			return
	var sites := get_nodes_in_group("buildings")
	sites[6].set_tier(3)
	grid.spools = 5
	for i in [0,1,2,4,5]:
		grid.wire(sites[i],sites[6])
	check(grid.supply == 200 and grid.load_kw == 130, "Full production power")
	check(sites[0].processor.seconds == 2, "Iron bonus")
	for i in 3:
		key(KEY_B)
		key(KEY_7)
		await place(SITES[i]+Vector3.UP)
		if i == 0:
			await place(SITES[2]+Vector3.UP)
			check(get_nodes_in_group("belts").is_empty(), "Reject ore to press")
			if "--photos" in OS.get_cmdline_user_args():
				root.warp_mouse(camera.unproject_position(SITES[1]+Vector3.UP))
			await photo("line-menu")
		await place(SITES[i+1]+Vector3.UP)
		if get_nodes_in_group("belts").size() != i+1:
			push_error("Belt %d failed" % i)
			quit(1)
			return
	check(inventory.counts.credits==0 and inventory.counts.roller==97 and inventory.counts.strip==97, "Paid all costs")
	var mine = sites[0].processor
	var furnace = sites[1].processor
	var press = sites[2].processor
	var store = sites[3].processor
	var belts := get_nodes_in_group("belts")
	var moving := false
	for i in 1080:
		await physics_frame
		if belts[0].cargo.visible:
			moving = true
	check(moving and store.stock.gear > 0, "Ore to gears through moving belts")
	check(mine.stock.ore + furnace.stock.ore + 2*(furnace.stock.ingot + press.stock.ingot + press.stock.gear + store.stock.gear) == 9, "Conservation")
	if "--photos" in OS.get_cmdline_user_args():
		root.warp_mouse(camera.unproject_position(SITES[3]+Vector3.UP))
	await photo("production")
	grid.switch_station(sites[4])
	grid.switch_station(sites[5])
	var elapsed: float = mine.elapsed
	await frames()
	check(mine.elapsed == elapsed and not press.running, "Stopped with no power")
	grid.switch_station(sites[4])
	grid.switch_station(sites[5])
	await frames()
	check(mine.running, "Resumed")
	var full := Processor.new(&"ore",2,&"ingot",4)
	full.stock.ore = 2
	full.stock.ingot = 8
	full.tick(4,true)
	check(not full.running and full.stock.ore == 2, "Full output blocks recipe")
	store.stock.gear = 100
	press.stock.gear = 1
	await frames()
	check(press.stock.gear == 1 and not store.room(&"gear"), "Warehouse full")
	if "--photos" in OS.get_cmdline_user_args():
		root.warp_mouse(camera.unproject_position(SITES[1]+Vector3.UP))
		await frames()
		var delete := InputEventKey.new()
		delete.pressed = true
		delete.keycode = KEY_DELETE
		root.push_input(delete,true)
	else:
		dialog.ask(sites[1])
	await photo("demolish")
	check(dialog.pending.size() == 3 and dialog.refund.credits==17 and dialog.refund.roller==1 and dialog.refund.lining==0.5, "Attached belts included")
	dialog.cancel.pressed.emit()
	check(get_nodes_in_group("belts").size() == 3, "Cancel protects belts")
	dialog.ask(sites[1])
	dialog.confirm.pressed.emit()
	await frames()
	check(get_nodes_in_group("belts").size() == 1 and grid.load_kw == 71, "Cleanup")
	check(inventory.counts.credits==17 and inventory.counts.roller==98 and inventory.counts.lining==99.5, "Combined refund")
	dialog.ask(belts[2])
	dialog.accept()
	await frames()
	check(get_nodes_in_group("belts").is_empty() and inventory.counts.credits==18 and inventory.counts.strip==98.5, "Belt refund")
	dialog.ask(sites[6])
	dialog.accept()
	await frames()
	check(grid.load_kw == 0 and grid.links.is_empty(), "Pole removal")
	print("Stage 4 failures: ", failures)
	quit(1 if failures else 0)
