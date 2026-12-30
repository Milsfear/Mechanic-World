extends "res://tests/stage5.gd"

var dialog: Node


func upgrade(site: Node) -> void:
	var old: int = site.tier
	dialog.ask_upgrade(site)
	dialog.accept()
	finish_jobs()
	check(site.tier == old+1, "Upgrade " + site.title)


func run() -> void:
	await scene_changed
	central_fixture()
	await frames()
	builder = current_scene.get_node("Construction")
	camera = root.get_camera_3d()
	saves = current_scene.get_node("SaveGame")
	dialog = current_scene.get_node("Demolition")
	var inv := current_scene.get_node("Player/Inventory")
	var grid := current_scene.get_node("Grid")
	var pivot := current_scene.get_node("Player/Pivot")
	pivot.top_level = true
	pivot.position = Vector3(0,3,9)
	pivot.rotation.y = 0
	pivot.arm.rotation_degrees.x = -59
	pivot.distance = 35
	camera.position.z = 35
	inv.add(&"wood",3)
	inv.add(&"stone",4)
	inv.counts.turbine = 1
	var station := await build(K.STATION,0,5)
	dialog.ask_upgrade(station)
	check(dialog.confirm.disabled, "No funds")
	dialog.accept()
	dialog.close()
	check(station.tier == 1, "Cannot spend missing materials")
	inv.add(&"turbine",100)
	inv.add(&"wood",80)
	inv.add(&"stone",80)
	var pole := await build(K.POLE,0,8.5)
	var furnace := await build(K.SMELTER,0,12)
	var left := await build(K.STORE,-6.6,12)
	var right := await build(K.STORE,6.6,12)
	var mine := await build(K.MINE,-6,5)
	var wood: float = inv.counts.wood
	var stone: float = inv.counts.stone
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = camera.unproject_position(station.position+Vector3.UP)
	dialog._unhandled_input(click)
	await frames()
	check(not paused and dialog.upgrade_target == station, "Select by mouse")
	await photo("upgrade")
	dialog.cancel.pressed.emit()
	check(station.tier == 1 and inv.counts.wood == wood, "Cancel")
	upgrade(station)
	check(grid.supply == 175, "Level II supply")
	upgrade(station)
	check(grid.supply == 275 and station.paid.mount == 4 and station.paid.turbine == 4, "Level III supply and cost")
	check(inv.counts.wood == wood and inv.counts.stone == stone and inv.counts.turbine==97, "Increasing prices")
	dialog.ask_upgrade(station)
	check(not paused and dialog.shade.visible and dialog.confirm.disabled, "Max level")
	dialog.close()
	upgrade(pole)
	upgrade(left)
	upgrade(left)
	check(left.processor.capacity == 400, "Capacity")
	mine.processor.elapsed = mine.processor.seconds*0.5
	upgrade(mine)
	check(is_equal_approx(mine.processor.elapsed/mine.processor.seconds,0.5), "Keep cycle progress")
	upgrade(furnace)
	upgrade(furnace)
	furnace.processor.stock.ore = 2
	furnace.processor.stock.ingot = 7
	furnace.processor.tick(4,true)
	check(furnace.processor.stock.ore == 2, "No partial batch")
	furnace.processor.stock.ingot = 0
	furnace.processor.tick(4,true)
	check(furnace.processor.stock.ingot == 3 and furnace.processor.stock.ore == 0, "Triple output")
	await link(furnace,left)
	await link(furnace,right)
	for i in 200:
		await physics_frame
	check(left.processor.stock.ingot+right.processor.stock.ingot == 3, "No duplicates")
	check(left.processor.stock.ingot > 0 and right.processor.stock.ingot > 0, "Round robin")
	furnace.processor.stock.ingot = 1
	await frames()
	var snap: Dictionary = saves.snapshot()
	check(saves.restore(snap), "Reload")
	check(saves.snapshot() == snap, "Save levels, costs, branches")
	await frames()
	var sites := get_nodes_in_group("buildings")
	check(sites[2].outgoing.size() == 2 and grid.supply == 275, "Restored branches")
	await photo("upgraded")
	dialog.ask(sites[0])
	check(dialog.refund.mount == 2 and dialog.refund.turbine == 2, "Refund includes upgrades")
	dialog.accept()
	check(grid.supply == 0, "Blackout after removal")
	print("Stage 7 failures: ", failures)
	quit(1 if failures else 0)
