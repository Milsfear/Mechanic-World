extends "res://tests/stage2.gd"


func run() -> void:
	await scene_changed
	central_fixture()
	await frames()
	builder = current_scene.get_node("Construction")
	camera = root.get_camera_3d()
	var inventory := current_scene.get_node("Player/Inventory")
	var dialog := current_scene.get_node("Demolition")
	inventory.counts.mount = 1
	inventory.counts.fasteners = 2
	inventory.add(&"stone",2)
	key(KEY_B)
	key(KEY_4)
	await place(Vector3(5,2,5))
	var site: Node = get_first_node_in_group("buildings")
	var point := camera.unproject_position(site.global_position + Vector3.UP)
	dialog.request = point
	await frames()
	check(not paused and dialog.shade.visible and dialog.refund.mount == 0.5, "Confirm exact amount")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape,true)
	escape.pressed = false
	root.push_input(escape,true)
	await frames()
	check(not paused and site.is_inside_tree() and inventory.counts.mount == 0, "Cancel")
	dialog.request = point
	await frames()
	var mouse := InputEventMouseButton.new()
	mouse.position = dialog.confirm.get_global_rect().get_center()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	root.push_input(mouse,true)
	mouse.pressed = false
	root.push_input(mouse,true)
	await frames()
	check(not paused, "Mouse confirms")
	dialog.accept()
	await frames()
	check(not paused and get_nodes_in_group("buildings").is_empty(), "Removed")
	check(inventory.counts.mount == 0.5 and inventory.counts.fasteners == 1, "Half once")
	check(not inventory.can_pay({&"mount":1}), "No rounding up")
	print("Demolition failures: ", failures)
	quit(1 if failures else 0)
