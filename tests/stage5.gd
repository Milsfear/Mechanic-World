extends "res://tests/stage2.gd"

const Factory = preload("res://game/building/factory.gd")
const K = Factory.Kind
var saves: Node
var fixture_pole_tier := 1


func photo(label: String) -> void:
	if "--photos" in OS.get_cmdline_user_args():
		await frames()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/" + label + ".png")


func build(kind: int, x: float, z: float) -> Factory:
	key(KEY_B)
	builder.hud.menu.cards[kind].pressed.emit()
	builder.hud.menu.build.pressed.emit()
	await place(Vector3(x,2,z))
	if builder.preview != null:
		push_error("Cannot build %d at %f,%f   %s" % [kind,x,z,builder.hud.toast.text])
		quit(1)
		return null
	if kind==K.POLE:
		get_nodes_in_group("buildings").back().set_tier(fixture_pole_tier)
	# Reconstruct the original fixture's connections as with a legacy save.
	current_scene.get_node("Grid").restore_cables({},get_nodes_in_group("buildings"))
	return get_nodes_in_group("buildings").back()


func link(a: Factory,b: Factory) -> void:
	key(KEY_B)
	key(KEY_7)
	await place(a.position + Vector3.UP)
	await place(b.position + Vector3.UP)
	check(not builder.linking, "Connected " + a.title)
	if builder.linking:
		quit(1)


func wait_level(goal: int) -> void:
	for i in 900:
		if builder.level==goal:
			var t = current_scene.get_node("Transport")
			t.energy.start(2,goal+4)
			t.energy.tick(180)
			t.close()
			check(builder.learned==goal,"Paid research")
			return
		await physics_frame
	push_error("Unlock failed %d" % goal)
	quit(1)


func run() -> void:
	await scene_changed
	central_fixture()
	await frames()
	builder = current_scene.get_node("Construction")
	camera = root.get_camera_3d()
	saves = current_scene.get_node("SaveGame")
	saves.path = OS.get_temp_dir().path_join("test_stage5_%d.mws" % Time.get_ticks_usec())
	var player := current_scene.get_node("Player")
	var inventory := player.get_node("Inventory")
	var grid := current_scene.get_node("Grid")
	var pivot := player.get_node("Pivot")
	pivot.top_level = true
	pivot.position = Vector3(0,3,10)
	pivot.rotation.y = 0
	pivot.arm.rotation_degrees.x = -65
	pivot.distance = 38
	camera.position.z = 38
	inventory.add(&"wood",60.5)
	inventory.add(&"stone",60)
	key(KEY_B)
	builder.select(K.WINDER)
	check(builder.preview == null and builder.hud.menu.locked(K.DEPOT), "Progress lock")
	await photo("copper-menu")
	key(KEY_ESCAPE)
	var mine := await build(K.COPPER_MINE,6.6,12)
	var furnace := await build(K.COPPER_FURNACE,0,12)
	var station := await build(K.STATION,0,16.5)
	var second := await build(K.STATION,-6.6,17)
	fixture_pole_tier = 3
	await build(K.POLE,-1,9)
	await build(K.POLE,-4,20.5)
	check(mine.processor.seconds == 2, "Copper vein")
	await link(mine,furnace)
	await wait_level(1)
	var draw := await build(K.DRAWBENCH,-6.6,12)
	await link(furnace,draw)
	await wait_level(2)
	var winder := await build(K.WINDER,-5.5,5)
	await link(draw,winder)
	await wait_level(3)
	var depot := await build(K.DEPOT,2,5)
	await link(winder,depot)
	var silo := await build(K.SILO,6.6,17)
	check(depot.processor.capacity == 400 and silo.processor.capacity == 200, "Warehouse sizes")
	check(silo.processor.accepts(&"copper_ore") and not silo.processor.accepts(&"wire"), "Ore only")
	check(grid.load_kw == 164, "Network rebuilt")
	for i in 300:
		await physics_frame
		if depot.processor.stock.coil > 0:
			break
	check(depot.processor.stock.coil > 0, "Coil delivered")
	if "--photos" in OS.get_cmdline_user_args():
		root.warp_mouse(camera.unproject_position(depot.position+Vector3.UP))
	await photo("copper")
	player.target.harvest(inventory)
	await frames()
	var remaining := get_nodes_in_group("deposits").size()
	station.rotate_y(PI/2)
	player.position = Vector3(1,2,0)
	var first := get_first_node_in_group("belts")
	for i in 210:
		await physics_frame
		if first.travel > 0.1:
			break
	check(first.travel > 0, "In-flight item")
	grid.switch_station(second)
	var frozen = first.travel
	await frames()
	check(not first.powered and frozen==first.travel,"Stopped conveyor retains cargo")
	var snapshot: Dictionary = saves.snapshot()
	if not saves.save_game():
		push_error("Cannot write temporary test slot")
		quit(1)
		return
	saves.ask_load()
	current_scene.get_node('Transport').column.get_child(1).pressed.emit()
	await photo("load-island")
	check(not paused and saves.confirmation.visible, "Confirm load")
	saves.confirmation.hide()
	saves.confirmation.canceled.emit()
	check(not paused, "Cancel load")
	builder.level = 0
	inventory.add(&"wood",20)
	player.position = Vector3(0,2,2)
	pivot.rotation.y = 1.0
	current_scene.get_node("Demolition").ask(furnace)
	current_scene.get_node("Demolition").accept()
	saves.ask_load()
	current_scene.get_node('Transport').column.get_child(1).pressed.emit()
	saves.confirmation.hide()
	saves.confirmation.confirmed.emit()
	check(not paused, "Load")
	var after: Dictionary = saves.snapshot()
	for field in snapshot:
		check(snapshot[field] == after[field], "Restored " + field)
	check(get_nodes_in_group("deposits").size() == remaining, "Harvest persisted")
	check(grid.supply == 100 and grid.stopped == 6, "Station state")
	check(not builder.hud.menu.locked(K.DEPOT), "Unlock restored")
	check(get_first_node_in_group("belts").cargo.visible, "Cargo restored")
	await frames()
	for i in 6:
		check(saves.save_game(), "Repeated backup")
	check(not saves.read_slot(saves.path+".4").is_empty(),"Fifth slot")
	var previous: Dictionary = saves.read_slot(saves.path+".bak")
	var broken := FileAccess.open(saves.path,FileAccess.WRITE)
	broken.store_string("incomplete")
	broken.close()
	check(saves.load_game() and saves.snapshot() == previous, "Backup recovery")
	var invalid: Dictionary = saves.snapshot()
	invalid.belts[0].to = 900
	check(not saves.restore(invalid) and saves.snapshot() == previous, "Reject broken links without replacing session")
	for suffix in ["",".bak",".2",".3",".4"]:
		DirAccess.remove_absolute(saves.path + suffix)
	check(not saves.load_game() and saves.snapshot() == previous, "Missing file preserves game")
	print("Stage 5 failures: ", failures)
	quit(1 if failures else 0)
