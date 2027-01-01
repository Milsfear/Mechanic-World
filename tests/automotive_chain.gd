extends "res://tests/stage5.gd"

# Complete line with real costs, recipes and unlocks. Only harvesting is expedited.
func run() -> void:
	await scene_changed
	central_fixture()
	await frames()
	builder = current_scene.get_node("Construction")
	camera = root.get_camera_3d()
	var grid := current_scene.get_node("Grid")
	var inv := current_scene.get_node("Player/Inventory")
	var pivot := current_scene.get_node("Player/Pivot")
	pivot.top_level = true
	pivot.position = Vector3(0,3,3)
	pivot.rotation.y = 0
	pivot.arm.rotation_degrees.x = -78
	pivot.distance = 76
	camera.position.z = 76
	for deposit in get_nodes_in_group("deposits"):
		deposit.harvest(inv)
	await frames()
	var credits: float = inv.counts.credits
	for at in [Vector2(-7.5,14), Vector2(7.5,14), Vector2(0,5), Vector2(0,-3), Vector2(7,-6), Vector2(7,-12)]:
		var station = await build(K.STATION,at.x,at.y)
		if at==Vector2(0,5):
			station.set_tier(3)
	fixture_pole_tier=3
	for at in [Vector2(-9,10),Vector2(0,9),Vector2(9,10),Vector2(0,1.6),Vector2(-9,-3),Vector2(-1,-7),Vector2(9,-3),Vector2(10,-9)]:
		await build(K.POLE,at.x,at.y)
	var copper := await build(K.COPPER_MINE,0,-12)
	var oven := await build(K.COPPER_FURNACE,-6,-12)
	await link(copper,oven)
	var first := await build(K.MINE,-12,-6)
	var smelter := await build(K.SMELTER,-12,0)
	var press := await build(K.PRESS,-12,6)
	await link(first,smelter)
	await link(smelter,press)
	var second := await build(K.MINE,12,0)
	var iron := await build(K.SMELTER,12,6)
	await link(second,iron)
	await wait_level(1)
	var draw := await build(K.DRAWBENCH,-6,-6)
	await link(oven,draw)
	await wait_level(2)
	var winder := await build(K.WINDER,-6,0)
	await link(draw,winder)
	await wait_level(3)
	var motor := await build(K.MOTOR,-6,6)
	var frame := await build(K.FRAME,6,6)
	var plant := await build(K.AUTO,0,13)
	var store := await build(K.STORE,0,20)
	await link(press,motor)
	await link(winder,motor)
	await link(iron,frame)
	await link(frame,plant)
	await link(motor,plant)
	await link(plant,store)
	check(not plant.processor.ready_to_make(),"Unfinished car")
	await build(K.POLE,-13,16)
	await build(K.POLE,13,16)
	var wheels := await build(K.WHEEL,-11,22)
	var glass := await build(K.GLASS,11,22)
	await link(wheels,plant)
	await link(glass,plant)
	check(plant.incoming.size()==4,"Four independent assembly inputs")
	wheels.processor.stock.rubber = 8
	wheels.processor.stock.ingot = 8
	glass.processor.stock.sand = 6
	await frames()
	check(grid.load_kw == 684 and grid.stopped == 0, "Full factory powered")
	print("Line cost ",credits-inv.counts.credits," $")
	for i in 5200:
		await physics_frame
		if store.processor.stock.car >= 2:
			break
	check(store.processor.stock.car >= 2, "Two cars with delivered wheels and glass")
	var save_game=current_scene.get_node("SaveGame")
	check(save_game.restore(save_game.snapshot()),"Restore four assembly conveyors")
	await frames()
	for site in get_nodes_in_group("buildings"):
		if site.type_id==K.AUTO:
			check(site.incoming.size()==4 and site.processor.recipe.size()==4,"Four saved inputs")
	print("Automotive chain failures: ", failures)
	quit(1 if failures else 0)
