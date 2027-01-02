extends "res://tests/fieldwork.gd"


func run():
	await scene_changed
	builder = current_scene.get_node("Construction")
	saves = current_scene.get_node("SaveGame")
	saves.path = "res://build/test_lesson.mws"
	p = current_scene.get_node("Player")
	t = current_scene.get_node("Transport")
	var q = t.tutorial
	var pivot = p.get_node("Pivot")
	var wheel = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	var distance = pivot.distance
	pivot._unhandled_input(wheel)
	check(distance==pivot.distance and t.harbor.shot,"Protect intro")
	for key in [KEY_B,KEY_E,KEY_SPACE,KEY_F1]:
		var event := InputEventKey.new()
		event.keycode=key
		event.physical_keycode=key
		event.pressed=true
		root.push_input(event,true)
		event=event.duplicate()
		event.pressed=false
		root.push_input(event,true)
	check(not t.shade.visible and t.harbor.shot and not t.hud.menu.visible,"No early menus or camera reset")
	t.harbor.intro(27)
	await frames()
	check(q.task.visible and not t.hud.toggle.visible,"First task on shore")
	t.hud.stock_button.pressed.emit()
	await frames()
	check(not q.task.visible,"Inventory covers tutorial")
	t.hud.stock_button.pressed.emit()
	await frames()
	check(q.task.visible,"Hint returns")
	for action in ["move_forward","move_left","move_back","move_right"]:
		check(not p.movement_lesson.done(),"Next walking direction")
		Input.action_press(action)
		await physics_frame
		await physics_frame
		Input.action_release(action)
	check(p.movement_lesson.done() and q.hint_text().contains("E"),"Walk and interact")
	var cam = root.get_camera_3d()
	var old_basis = cam.global_basis
	var origin = cam.global_position - old_basis.z*8
	for pitch in [-35,-52,-89]:
		for yaw in [0,45,95,170,235,310]:
			cam.global_basis=Basis(Vector3.UP,deg_to_rad(yaw))*Basis(Vector3.RIGHT,deg_to_rad(pitch))
			origin=cam.global_position-cam.global_basis.z*8+cam.global_basis.x*1.1
			var at=origin+Vector3(125,0,-66)
			var screen=cam.unproject_position(q.trail_point(origin,at,1.0))-cam.unproject_position(origin)
			var sample=cam.unproject_position(origin+origin.direction_to(at))-cam.unproject_position(origin)
			check(screen.normalized().dot(sample.normalized())>0.999,"Heading under camera rotation")
	cam.global_basis=old_basis
	builder.toggle_menu()
	check(not t.hud.menu.visible,"No early construction")
	await approach(157,4)
	await interact()
	check(not p.working and p.yield_count()==0,"No tools")
	await approach(t.harbor.HOME.x,10.4)
	await interact()
	await frames()
	check(t.column.get_child_count()==3 and q.focus_button.text=="Заброшенный сундук","Home header and chest")
	await photo("lesson_chest")
	q.focus_button.pressed.emit()
	await frames()
	check(p.tools and t.kit.owned,"Starter tools")
	q.popup.hide()
	q.popup.queue_free()
	await frames()
	await photo("lesson_start")
	await approach(155,9)
	await frames()
	await photo("lesson_forest")
	for point in [Vector2(149,13),Vector2(155,9),Vector2(145,4),Vector2(157,4)]:
		await approach(point.x,point.y)
		await interact()
		for i in 102:
			await physics_frame
	check(t.inv.can_pay(t.BAG_COST),"Tutorial resources within reach")
	await approach(t.harbor.HOME.x,10.4)
	await interact()
	await frames()
	check(q.focus_button.text=="Разгрузить всё","Unload first")
	await photo("lesson_return")
	q.focus_button.pressed.emit()
	await frames()
	check(q.focus_button.text=="Верстак" and t.burden()==0,"Unlock bench")
	check(saves.save_game() and saves.load_game(),"Resume after unloading")
	t.workbench()
	await frames()
	q.focus_button.pressed.emit()
	await frames()
	check(q.focus_button.text.contains("Создать мешок"),"Only bag")
	await photo("lesson_bag")
	q.focus_button.pressed.emit()
	t._physics_process(10.2)
	await frames()
	q._process(0.3)
	check(t.sack and q.task.visible and t.hud.toggle.visible,"World unlocked with optional lessons")
	t.close()
	await approach(148,9)
	await interact()
	check(not p.working,"Copper blocked")
	await approach(148,-7)
	await interact()
	check(p.working!=null,"Iron available")
	print("Tutorial failures: ", failures)
	quit(failures)
