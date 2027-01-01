extends SceneTree

var failures := 0
var builder: Node
var camera: Camera3D


# Earlier fixtures start at the central workshop and expedite only construction.
func central_fixture():
	var transport = current_scene.get_node("Transport")
	transport.harbor.intro(27)
	transport.sack = true
	transport.inv.add(&"credits",10000)
	for key in transport.inv.COMPONENTS:
		transport.inv.add(key,100)
	transport.energy.hydro = true
	transport.energy.level = 4
	transport.energy.industry = 3
	transport.energy.ranks = [6,3,5]
	current_scene.get_node("Player").position = Vector3(0,2.1,0)


func finish_jobs():
	for site in get_nodes_in_group("buildings")+get_nodes_in_group("belts"):
		if site.work:
			for job in site.get_children():
				if job.has_method("update_job") and not job.is_queued_for_deletion():
					job.update_job(20.0)


func _initialize() -> void:
	change_scene_to_file("res://game/main/main.tscn")
	run()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func frames() -> void:
	for i in 4:
		await physics_frame


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	builder._unhandled_input(event)


func place(point: Vector3) -> void:
	var placed_before = get_nodes_in_group("buildings").size()+get_nodes_in_group("belts").size()
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = camera.unproject_position(point)
	builder._unhandled_input(event)
	await frames()
	if cancel_after_placement and placed_before<get_nodes_in_group("buildings").size()+get_nodes_in_group("belts").size():
		key(KEY_ESCAPE)
	if expedite:
		finish_jobs()


var cancel_after_placement := true


var expedite := true


func run() -> void:
	await scene_changed
	central_fixture()
	await frames()
	builder = current_scene.get_node("Construction")
	camera = root.get_camera_3d()
	var inventory := current_scene.get_node("Player/Inventory")
	var pivot := current_scene.get_node("Player/Pivot")
	pivot.top_level = true
	pivot.position = Vector3(0,3,7)
	pivot.rotation.y = 0
	var sites := [Vector3(-6,2,5), Vector3(6,2,5), Vector3(-5,2,12), Vector3(5,2,12)]
	key(KEY_B)
	check(builder.hud.menu.visible, "Menu")
	inventory.counts.credits = 0
	key(KEY_4)
	await place(sites[0])
	check(get_nodes_in_group("buildings").is_empty(), "Insufficient resources")
	inventory.add(&"credits",110)
	await place(Vector3(0,2,0))
	await place(Vector3(-1.9,2,-1.7))
	await place(Vector3(220,0,220))
	builder.preview.position = Vector3(0,0,-183)
	check(builder.validate_site() == "Слишком близко к воде", "Beach rejected")
	builder.preview.position = Vector3(0,2,-171)
	check(builder.validate_site() == "Слишком крутой склон", "Slope rejected")
	check(inventory.counts.credits == 110 and inventory.counts.mount==100, "Blocked sites are free")
	key(KEY_ESCAPE)
	check(builder.preview == null and not builder.hud.menu.visible, "Cancel")
	for i in 4:
		key(KEY_B)
		key(KEY_1 + i)
		if i == 1:
			key(KEY_R)
			await place(sites[0])
			check(get_nodes_in_group("buildings").size() == 1, "Overlap blocked")
		await place(sites[i])
		check(get_nodes_in_group("buildings").size() == i+1, "Build %d" % i)
		if builder.preview != null:
			print(builder.validate_site())
			break
	check(inventory.counts.credits==0 and inventory.counts.mount==96, "Exact cost")
	var placed := get_nodes_in_group("buildings")
	if placed.size() == 4:
		check(absf(placed[1].rotation.y) > 1.5, "Rotation kept")
		check(placed[3].position.distance_to(sites[3]) < 0.1, "Site kept")
		var player := current_scene.get_node("Player")
		player.position = Vector3(5,2.1,16)
		Input.action_press("move_forward")
		for i in 45:
			await physics_frame
		Input.action_release("move_forward")
		check(player.position.z > 14 and player.position.z < 15, "Warehouse blocks player")
	print("Stage 2 failures: ", failures)
	quit(1 if failures else 0)
