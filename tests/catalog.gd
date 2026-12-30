extends "res://tests/stage5.gd"


func press(code):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	root.push_input(event)


func click_button(button):
	for down in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = down
		mouse.position = button.get_global_rect().get_center()
		root.push_input(mouse,true)


func run():
	await scene_changed
	central_fixture()
	await frames()
	builder = current_scene.get_node("Construction")
	var ui = builder.hud.menu
	var inv = current_scene.get_node("Transport").inv
	inv.pay({&"credits":inv.counts.credits})
	check(ui.cards.has(K.ORE_KILN) and ui.cards.has(K.CU_ORE_KILN),"Starter furnace cards")
	press(KEY_B)
	await frames()
	check(not paused and ui.page.is_visible_in_tree(),"Open catalogue")
	ui.build.pressed.emit()
	check(not builder.preview and not paused,"No funds")
	builder.inventory.add(&"wood",24)
	builder.inventory.add(&"stone",18)
	inv.add(&"credits",100)
	await photo("catalog")
	click_button(ui.tabs[4])
	click_button(ui.cards[K.MOTOR])
	check(ui.selected==K.MOTOR and not ui.cards[K.STATION].visible,"Category and inspection")
	ui.build.pressed.emit()
	check(not builder.preview and not paused,"Locked")
	await photo("catalog-motor")
	ui.tabs[0].pressed.emit()
	ui.cards[K.MINE].pressed.emit()
	check(builder.preview==null and ui.selected==K.MINE,"Inspection only")
	await photo("catalog-mine")
	press(KEY_ENTER)
	await frames()
	check(not paused and builder.preview and builder.preview.type_id==K.MINE,"Confirm")
	press(KEY_ESCAPE)
	await frames()
	check(not ui.visible and not builder.preview,"Esc clears tool")
	press(KEY_B)
	await frames()
	press(KEY_ESCAPE)
	check(not paused and not ui.visible,"Esc closes catalogue")
	press(KEY_B)
	await frames()
	press(KEY_7)
	check(builder.linking and not paused,"B then 7")
	press(KEY_ESCAPE)
	press(KEY_B)
	await frames()
	click_button(ui.cards[K.STATION])
	click_button(ui.build)
	await frames()
	check(builder.preview and builder.preview.type_id==K.STATION and get_nodes_in_group("buildings").is_empty(),"Build click only enters placement")
	press(KEY_ESCAPE)
	press(KEY_B)
	await frames()
	click_button(ui.close_button)
	check(not paused and not ui.visible,"Close button")
	print("Catalogue failures: ",failures)
	quit(failures)
