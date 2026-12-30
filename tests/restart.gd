extends "res://tests/stage2.gd"

# Run twice with -- --write and -- --read, using only the ignored build directory.
func run() -> void:
	await scene_changed
	central_fixture()
	await frames()
	builder = current_scene.get_node("Construction")
	camera = root.get_camera_3d()
	var saves := current_scene.get_node("SaveGame")
	var inventory := current_scene.get_node("Player/Inventory")
	saves.path = "res://build/test_restart.mws"
	if "--write" in OS.get_cmdline_user_args():
		inventory.add(&"wood",10.5)
		inventory.add(&"stone",6)
		key(KEY_B)
		builder.select(preload("res://game/building/factory.gd").Kind.COPPER_MINE)
		key(KEY_R)
		await place(Vector3(6.6,2,12))
		check(get_nodes_in_group("buildings").size() == 1, "Built mine")
		check(saves.save_game(), "Write restart fixture")
	elif "--read" in OS.get_cmdline_user_args():
		check(get_nodes_in_group("buildings").is_empty(), "Fresh process")
		check(saves.load_game(), "Read after restart")
		await frames()
		var mine := get_first_node_in_group("buildings")
		check(mine != null and mine.processor.output == &"copper_ore" and absf(mine.rotation.y) > 1.5, "Copper mine restored")
		check(inventory.counts.wood == 10.5 and inventory.counts.credits==9970, "Half units across processes")
	else:
		push_error("Pass -- --write or -- --read")
		quit(1)
		return
	print("Restart failures: ", failures)
	quit(1 if failures else 0)
