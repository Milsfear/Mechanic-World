extends Node

# The inventory counts include both the home box and the player's hands.
enum Step { CHEST, GATHER, UNLOAD, BENCH, SEWING, DONE }
var unpacked := false
var host
var popup: AcceptDialog
var task := Label.new()
var overlay := Control.new()
var action := ""
var focus_button: Button
var pulse := 0.0
var refresh := 0.0
var fiber: Node3D
var tree: Node3D
var trade_lesson = preload("res://game/ui/trade_lesson.gd").new()
var power_lesson = preload("res://game/ui/power_lesson.gd").new()
var complete := false
var destination: Node3D
const HOME_DOOR := Vector3(1.48,0,2.38)


func setup(manager):
	host = manager
	overlay.add_child(task)
	task.position = Vector2(18,78)
	task.custom_minimum_size = Vector2(280,86)
	task.mouse_filter = Control.MOUSE_FILTER_IGNORE
	task.add_theme_font_size_override("font_size",15)
	task.add_theme_color_override("font_color",Color("fff1c8"))
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("102b35ef")
	panel.border_color = Color("eda836")
	panel.border_width_left = 4
	panel.set_corner_radius_all(10)
	panel.content_margin_left = 15
	panel.content_margin_top = 9
	panel.content_margin_bottom = 9
	panel.content_margin_right = 14
	task.add_theme_stylebox_override("normal",panel)
	task.hide()
	host.shade.get_parent().add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(draw_help)
	task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	task.size.x = 280


func snapshot():
	return {"sold":trade_lesson.sold,"smelted":trade_lesson.smelted,"complete":complete,
		"walk":host.player.movement_lesson.remaining.duplicate()}


func valid(data):
	if not data is Dictionary:
		return false
	for key in ["sold","smelted","complete"]:
		if not data.get(key,false) is bool:
			return false
	var walk = data.get("walk",[])
	if not walk is Array or walk.size()>4:
		return false
	for direction in walk:
		if not direction is Vector2 or direction not in host.player.movement_lesson.STEPS:
			return false
	return true


func restore(data):
	trade_lesson.sold = data.get("sold",false)
	trade_lesson.smelted = data.get("smelted",false)
	complete = data.get("complete",false)
	var movement = host.player.movement_lesson
	movement.remaining.assign(data.get("walk",movement.STEPS.keys()))
	destination = null
	refresh = 0


func landing():
	return host.harbor.opening < host.harbor.EXIT_END


func active():
	return not host.sack


func step():
	if host.sack:
		return Step.DONE
	if not host.player.tools or not host.kit.owned:
		return Step.CHEST
	if host.sewing>0:
		return Step.SEWING
	if not host.inv.can_pay(host.BAG_COST):
		return Step.GATHER
	if not unpacked or host.burden()>0:
		return Step.UNLOAD
	return Step.BENCH


func _input(event):
	if not host:
		return
	if landing():
		if event is InputEventMouse or event is InputEventKey or event is InputEventScreenTouch:
			get_viewport().set_input_as_handled()
		return
	if not active() or host.shade.visible or blocked_by_popup():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		# Keep the resource list and settings clickable without selecting buildings.
		var hud = host.hud
		if not hud.stock_panel.visible and not hud.stock_button.get_global_rect().has_point(event.position) and not hud.get_node("SettingsButton").get_global_rect().has_point(event.position):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed:
		if event.keycode in [KEY_ESCAPE,KEY_F6,KEY_F9] or event.physical_keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_E,KEY_SPACE]:
			return
		get_viewport().set_input_as_handled()


func refresh_action():
	if active() or complete:
		return
	var hint = trade_lesson.hint(host)
	action = trade_lesson.action
	destination = trade_lesson.target
	if hint.is_empty():
		hint = power_lesson.hint(host)
		action = power_lesson.action
		destination = power_lesson.target
	if action=="sell" and not host.trade.selling.is_empty():
		action = "confirm"
	task.text = hint


func guide(id:String, button:Button):
	if not active() and not complete and not button.disabled and action==id and not is_instance_valid(focus_button):
		highlight(button)


func highlight(button: Button):
	focus_button = button
	pulse = 0
	reveal_target.call_deferred(button)


func reveal_target(button:Button):
	if is_instance_valid(button) and host.scroll.is_ancestor_of(button) and button==focus_button:
		await get_tree().process_frame
		if is_instance_valid(button) and button==focus_button and host.scroll.is_ancestor_of(button):
			host.scroll.ensure_control_visible(button)


func desired_action() -> String:
	if active():
		return ""
	return trade_lesson.next_recipe(host)


func guide_recipe(id,button:Button):
	if id==desired_action() and not button.disabled:
		button.set_meta("right_arrow",true)
		highlight(button)


func reveal(button:Button):
	button.modulate.a = 0.0
	var tween = button.create_tween()
	tween.tween_property(button,"modulate:a",1.0,0.35)
	tween.parallel().tween_property(button,"self_modulate",Color("b1ffd2"),0.18)
	tween.tween_property(button,"self_modulate",Color.WHITE,0.25)


func nearest(kind):
	var best = null
	var distance := INF
	for site in get_tree().get_nodes_in_group("veins" if kind==&"ore" else "deposits"):
		if site.kind!=kind or site.is_queued_for_deletion():
			continue
		var d = host.player.global_position.distance_squared_to(site.global_position)
		if d<distance:
			distance = d
			best = site
	return best


func must_unload():
	var needed := 0.1 if host.inv.counts.fiber<15 else 2.0
	return host.burden()+needed>host.carry_limit()+0.001


func hint_text():
	var wood := mini(2,int(host.inv.counts.wood))
	var fiber := mini(15,int(host.inv.counts.fiber))
	match step():
		Step.CHEST:
			return host.player.movement_lesson.hint(host.by_home())
		Step.GATHER:
			if must_unload():
				return "Руки заняты   •   Дом [E]\nРазгрузите всё и продолжите сбор"
			return "Подойдите к траве или дереву\nНажмите E для сбора\nВолокна   %d/15     Дерево   %d/2" % [fiber,wood]
		Step.UNLOAD:
			return "Вернитесь домой   [E]\nРазгрузите все вещи"
		Step.BENCH:
			return "Создайте мешок\nДом [E]  →  Верстак  →  Мешок"
		Step.SEWING:
			return "Мешок на верстаке\nДо готовности   %d с" % ceili(host.sewing)
	return ""


func _process(delta):
	if not host:
		return
	pulse += delta
	refresh -= delta
	var blocked = landing() or host.hud.stock_panel.visible or host.guide.visible or host.dialog.shade.visible or blocked_by_popup()
	if active():
		task.visible = not blocked and not host.shade.visible
		if task.visible:
			task.text = hint_text()
		if task.visible and step()==Step.GATHER and refresh<=0:
			refresh = 0.25
			fiber = nearest(&"fiber") if host.inv.counts.fiber<15 else null
			tree = nearest(&"wood") if host.inv.counts.wood<2 else null
	else:
		if not complete and refresh<=0:
			refresh = 0.25
			refresh_action()
			complete = task.text.is_empty()
			if complete:
				host.hud.notify_player("Бур добыл руду! Обучение завершено.")
		task.visible = not blocked and not complete and not host.hud.menu.visible
	overlay.visible = not blocked and (active() or not complete)
	if overlay.visible:
		task.size.y = task.get_combined_minimum_size().y
		overlay.queue_redraw()


func arrow(start:Vector2, direction:Vector2, length:float):
	var tip = start+direction*length
	var normal = direction.orthogonal()
	var base = tip-direction*17
	for layer in [12,7,3,0]:
		var color = Color(1.0,0.7,0.01,0.09) if layer>3 else (Color("834300") if layer else Color("fff033"))
		var point = tip+direction*layer
		var extent = normal*(12+layer)
		overlay.draw_line(start,base+direction*2,color,10+layer*2,true)
		overlay.draw_colored_polygon([point,base+extent,base-extent],color)


func blocked_by_popup():
	return host.get_node("../SaveGame").confirmation.visible or (is_instance_valid(popup) and popup.visible)


func draw_focus(button:Button,wave:float,scrolled:bool):
	if not is_instance_valid(button) or not button.is_visible_in_tree() or button.disabled or button.is_queued_for_deletion():
		return
	var rect := button.get_global_rect()
	if scrolled:
		var window:Rect2 = host.scroll.get_global_rect()
		if not window.encloses(rect.grow(-1)):
			var down = rect.end.y>window.end.y
			var edge = Vector2(window.get_center().x,window.end.y if down else window.position.y)
			var vertical = Vector2.DOWN if down else Vector2.UP
			arrow(edge-vertical*(58+wave*4),vertical,44)
			return
	if rect.size.x<10:
		return
	overlay.draw_rect(rect.grow(2),Color(1.0,0.86,0.12,0.65+wave*0.32),false,3,true)
	var dir = Vector2.LEFT if button.has_meta("right_arrow") or rect.position.x<80 else Vector2.RIGHT
	arrow(rect.get_center()-dir*(rect.size.x/2+57+wave*4),dir,44)


func trail(cam:Camera3D,goal:Vector3):
	var feet:Vector3 = host.player.global_position
	goal.y = feet.y
	var distance := feet.distance_to(goal)
	var direction := feet.direction_to(goal)
	var offset := fmod(pulse*1.3,0.9)
	for i in 80:
		var d := 0.35+offset+i*0.9
		if d>=distance-0.45 or d>cam.far:
			break
		var point := feet+direction*d
		if not cam.is_position_in_frustum(point):
			continue
		var center := cam.unproject_position(point)
		var radius := clampf(65.0/-cam.to_local(point).z,2.0,5.0)
		var fade := minf(1.0,(d-0.35)/0.6)*minf(1.0,distance-d-0.45)
		overlay.draw_circle(center,radius+1.3,Color(0.42,0.23,0.01,fade),true,-1,true)
		overlay.draw_circle(center,radius,Color(1,0.91,0.08,fade),true,-1,true)


func draw_help():
	if landing():
		return
	var wave := sin(pulse*4.0)
	if host.shade.visible:
		draw_focus(focus_button,wave,true)
		return
	if action in ["drill","dynamo"] and not active() and not complete:
		var menu = host.hud.menu
		var kind = power_lesson.K.DRILL if action=="drill" else power_lesson.K.DYNAMO
		var category = 2 if action=="drill" else 1
		if menu.visible:
			var button = menu.tabs[category]
			if menu.filter_index==category:
				button = menu.build if menu.selected==kind else menu.cards[kind]
			draw_focus(button,wave,false)
			return
		if host.mode=="":
			draw_focus(host.hud.toggle,wave,false)
	if host.hud.menu.visible:
		return
	if not task.visible or step()==Step.SEWING:
		return
	var cam := get_viewport().get_camera_3d()
	var pos:Vector3 = host.player.global_position+Vector3.UP
	var start := cam.unproject_position(pos)
	if not cam.is_position_in_frustum(pos):
		return
	if not active():
		if is_instance_valid(destination):
			var goal = destination.global_position+HOME_DOOR if destination==host.harbor.home else destination.global_position
			trail(cam,goal)
			draw_direction(start,ground_direction(cam,pos,goal),wave)
		return
	if step()==Step.CHEST and not host.player.movement_lesson.done():
		return
	if step()==Step.GATHER and not must_unload():
		var directions: Array[Vector2] = []
		for node in [fiber,tree]:
			if is_instance_valid(node) and not node.is_queued_for_deletion():
				var diff := ground_direction(cam,pos,node.global_position)
				if diff.length()>=42:
					directions.append(diff)
					trail(cam,node.global_position)
		if directions.size()==2 and absf(directions[0].angle_to(directions[1]))<0.7:
			# Keep the tips pointing at the resources and separate the shafts near the player.
			var side := directions[0].orthogonal().normalized()*16
			if side.dot(directions[1])>0:
				side = -side
			for i in 2:
				var offset := side if i==0 else -side
				draw_direction(start+offset,directions[i]-offset,wave)
		else:
			for diff in directions:
				draw_direction(start,diff,wave)
	else:
		trail(cam,host.harbor.HOME+HOME_DOOR)
		draw_direction(start,ground_direction(cam,pos,host.harbor.HOME+HOME_DOOR),wave)


# Project a short segment at the player's height. A far target can be behind
# the camera, where perspective projection reverses the direction.
func ground_direction(cam:Camera3D,origin:Vector3,goal:Vector3) -> Vector2:
	var delta := goal-origin
	delta.y = 0
	if delta.length_squared()<0.01:
		return Vector2.ZERO
	var depth := -cam.to_local(origin).z
	if depth<=0:
		return Vector2.ZERO
	# Both endpoints stay in front even when the real goal is behind the camera.
	var sample := origin+delta.normalized()*minf(1.0,depth*0.5)
	var screen := cam.unproject_position(sample)-cam.unproject_position(origin)
	return screen.normalized()*delta.length()*16.0


func draw_direction(start:Vector2,diff:Vector2,wave:float):
	if diff.length()<42:
		return
	var dir := diff.normalized()
	arrow(start+dir*(15+wave*3),dir,clampf(diff.length()-32,24,90))
