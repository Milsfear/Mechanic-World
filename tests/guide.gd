extends "res://tests/stage5.gd"


func press_key(code):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	root.push_input(event)


func run():
	await scene_changed
	central_fixture()
	await frames()
	builder = current_scene.get_node("Construction")
	var t = current_scene.get_node("Transport")
	var g = t.guide
	press_key(KEY_F1)
	await frames()
	check(not paused and g.is_visible_in_tree(),"F1 opens guide")
	for i in 4:
		g.tabs[i].pressed.emit()
		await frames()
		check(g.target==i,"Switch target")
		if i<3:
			check(g.counts[K.MINE]==[16,18,4][i] and g.counts[K.COPPER_MINE]==[4,4,8][i],"Raw materials")
			check(g.arrows.size()==[16,16,7][i],"Conveyors")
			for k in g.counts:
				g.cards[k].pressed.emit()
				check(g.details.text.contains(Factory.CATALOG[k].title),"Inspect recipe")
			g.select(i)
		else:
			check(g.arrows.is_empty(),"Ship requires no belt")
		await photo("guide"+str(i))
	t.garage()
	check(t.panel.visible and not g.visible,"Garage")
	t.handbook()
	press_key(KEY_ESCAPE)
	await frames()
	check(not paused and not t.shade.visible,"Resume")
	print("Guide failures: ",failures)
	quit(failures)
