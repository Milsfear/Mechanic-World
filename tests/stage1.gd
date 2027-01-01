extends SceneTree

var failures := 0


func _initialize() -> void:
	change_scene_to_file("res://game/main/main.tscn")
	run()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func run() -> void:
	await scene_changed
	current_scene.get_node("Transport").harbor.intro(27)
	current_scene.get_node("Transport").sack=true
	current_scene.get_node("Player").tools=true
	current_scene.get_node("Player").position=Vector3(0,2.1,0)
	await frames(30)
	var player := current_scene.get_node("Player")
	var hud := current_scene.get_node("HUD")
	var inventory := player.get_node("Inventory")
	check(player.is_on_floor() and absf(player.position.y-2) < 0.05, "Spawn height")
	check(player.target != null and hud.prompt.visible, "Initial target")
	var pivot := player.get_node("Pivot")
	var arm := pivot.get_node("Arm")
	var camera := arm.get_node("Camera")
	var yaw: float = pivot.rotation.y
	check(arm.rotation_degrees.x < -45 and camera.position.z >= 25, "Elevated start")
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(100,50)
	pivot._input(motion)
	check(pivot.rotation.y == yaw, "Free cursor")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.position = root.get_mouse_position()
	right.pressed = true
	pivot._unhandled_input(right)
	pivot._input(motion)
	check(pivot.rotation.y < yaw - 0.4 and arm.rotation_degrees.x < -60, "Mouse orbit")
	motion.relative.y = 5000
	pivot._input(motion)
	check(is_equal_approx(arm.rotation_degrees.x, -89), "Top down limit")
	motion.relative.y = -5000
	pivot._input(motion)
	check(is_equal_approx(arm.rotation_degrees.x, -35), "Low angle limit")
	right.pressed = false
	pivot._input(right)
	check(not pivot.rotating and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Release cursor")
	var middle := InputEventMouseButton.new()
	middle.button_index = MOUSE_BUTTON_MIDDLE
	middle.pressed = true
	pivot._unhandled_input(middle)
	motion.relative = Vector2(180, 90)
	pivot._input(motion)
	middle.pressed = false
	pivot._input(middle)
	var detached: Vector3 = pivot.global_position
	check(pivot.top_level and detached.distance_to(player.position) > 3, "Pan away")
	player.position.x += 3
	await frames(2)
	check(pivot.global_position.is_equal_approx(detached), "Camera independent of player")
	var space := InputEventKey.new()
	space.pressed = true
	space.keycode = KEY_SPACE
	pivot._unhandled_input(space)
	player.position.x = 0
	check(not pivot.top_level and pivot.position.is_equal_approx(Vector3.UP * 0.95), "Space follows again")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	for i in 30:
		pivot._unhandled_input(wheel)
	await frames(20)
	check(pivot.distance == 13 and camera.position.z < 16, "Zoom in")
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	for i in 30:
		pivot._unhandled_input(wheel)
	await frames(20)
	check(pivot.distance == 490 and camera.position.z > 240, "Zoom out")
	check(hud.locator.visible, "Distant player marker")
	pivot.distance = 30
	pivot.rotation_degrees.y = -132
	await frames(3)
	check(player.target.obscured, "See through foreground tree")
	pivot.rotation_degrees.y = 21
	await frames(3)
	check(not player.target.obscured, "Restore tree opacity")
	player.get_node("Pivot").rotation.y = 0
	Input.action_press("move_forward")
	Input.action_press("move_left")
	await frames(36)
	Input.action_release("move_forward")
	Input.action_release("move_left")
	check(player.position.distance_to(player.target.position) > 0.65 and player.position.length() < 3.1, "Trunk collision")
	player.position = Vector3(0,2.1,0)
	await frames(15)
	Input.action_press("interact")
	await frames(102)
	Input.action_release("interact")
	check(inventory.counts.wood == 3 and inventory.counts.stone == 0, "One tree per press")
	hud.stock_button.pressed.emit()
	await frames(2)
	check(hud.stock_panel.visible and hud.stock_values.get(&"wood", 0) == 3, "Wood HUD")
	hud.stock_button.pressed.emit()
	Input.action_press("move_right")
	await frames(24)
	Input.action_release("move_right")
	check(player.position.x > 1.7 and player.target != null, "Approach stone")
	Input.action_press("interact")
	await frames(102)
	Input.action_release("interact")
	hud.stock_button.pressed.emit()
	await frames(2)
	check(inventory.counts.stone == 2 and hud.stock_values.get(&"stone", 0) == 2, "Stone pickup")
	hud.stock_button.pressed.emit()
	check(not hud.prompt.visible, "Prompt out of range")
	Input.action_press("interact")
	await frames(102)
	Input.action_release("interact")
	check(inventory.counts.wood == 3 and inventory.counts.stone == 2, "No remote pickup")
	player.get_node("Pivot").rotation.y = PI/2
	Input.action_press("move_forward")
	await frames(20)
	Input.action_release("move_forward")
	check(player.position.x < 0.7, "Movement relative to camera")
	player.get_node("Pivot").rotation.y = 0
	player.position = Vector3(0,3,-171)
	await frames(45)
	Input.action_press("move_forward")
	await frames(180)
	Input.action_release("move_forward")
	check(player.position.z < -175 and player.position.y >= -0.18, "Shore boundary")
	var shore_z: float = player.position.z
	Input.action_press("move_back")
	await frames(40)
	Input.action_release("move_back")
	check(player.position.z > shore_z+2, "Return from shore")
	print("Stage 1 failures: ", failures)
	quit(1 if failures else 0)
