extends Node

# The inventory counts include both the home box and the player's hands.
enum Step { CHEST, GATHER, UNLOAD, BENCH, SEWING, DONE }
var unpacked := false
var host
var popup: AcceptDialog
var task := Label.new()
var overlay := Control.new()
var focus_button: Button
var pulse := 0.0
var refresh := 0.0
var fiber: Node3D
var tree: Node3D
var trade_lesson = preload("res://game/ui/trade_lesson.gd").new()
var power_lesson = preload("res://game/ui/power_lesson.gd").new()
var complete := false
var muted := false
var destination: Node3D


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
		"muted":muted,"walk":host.player.movement_lesson.remaining.duplicate()}


func valid(data):
	if not data is Dictionary:
		return false
	for key in ["sold","smelted","complete","muted"]:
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
	muted = data.get("muted",false)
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
	if not active() and not complete and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F2:
		muted = not muted
		if muted:
			host.hud.notify_player("[F2]  Показать подсказки")
		refresh = 0
		get_viewport().set_input_as_handled()
		return
	if not active() or host.shade.visible or host.get_node("../SaveGame").confirmation.visible:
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


func highlight(button: Button):
	focus_button = button
	pulse = 0


func home_page():
	match step():
		Step.CHEST:
			highlight(host.button("Заброшенный сундук",host.take_tools))
		Step.GATHER:
			host.note("Соберите 15 волокон и 2 дерева. Подойдите к ресурсу и нажмите E.")
			if host.burden()>0:
				highlight(host.button("Разгрузить всё",host.unload))
		Step.UNLOAD:
			highlight(host.button("Разгрузить всё",host.unload))
		Step.BENCH:
			var bench = host.button("Верстак",host.craft_menu)
			host.MenuArt.attach(bench,&"bench",34)
			highlight(bench)
		Step.SEWING:
			host.craft_menu()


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
	var blocked = landing() or host.hud.stock_panel.visible or host.hud.menu.visible or host.guide.visible or host.dialog.shade.visible or host.get_node("../SaveGame").confirmation.visible or (is_instance_valid(popup) and popup.visible)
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
			var hint = trade_lesson.hint(host)
			destination = trade_lesson.target
			if hint.is_empty():
				hint = power_lesson.hint(host)
				destination = power_lesson.target
			complete = hint.is_empty()
			if complete and not muted:
				host.hud.notify_player("Бур добыл руду! Обучение завершено.")
			task.text = hint+"\n[F2]  Скрыть подсказки"
		task.visible = not blocked and not complete and not muted
	overlay.visible = not blocked and (active() or task.visible)
	if overlay.visible:
		task.size.y = task.get_combined_minimum_size().y
		overlay.queue_redraw()


func arrow(start:Vector2, direction:Vector2, length:float):
	var tip = start+direction*length
	var normal = direction.orthogonal()
	for edge in [true,false]:
		var color = Color("75360d") if edge else Color("ffbc27")
		var point = tip+direction*(3 if edge else 0)
		var base = tip-direction*16
		var extent = normal*(13 if edge else 9)
		overlay.draw_line(start,base+direction*2,color,10 if edge else 6,true)
		overlay.draw_colored_polygon([point,base+extent,base-extent],color)


func draw_help():
	if landing():
		return
	var wave := sin(pulse*4.0)
	if host.shade.visible:
		if active() and is_instance_valid(focus_button) and focus_button.is_visible_in_tree() and not focus_button.is_queued_for_deletion():
			var rect := focus_button.get_global_rect()
			if rect.size.x<10:
				return
			overlay.draw_rect(rect.grow(2),Color(0.06,0.46,0.29,0.76+wave*0.21),false,3,true)
			var right = focus_button.has_meta("right_arrow")
			var dir = Vector2.LEFT if right else Vector2.RIGHT
			arrow(rect.get_center()-dir*(rect.size.x/2+57+wave*4),dir,44)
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
			draw_direction(start,cam.unproject_position(destination.global_position+Vector3.UP)-start,wave)
		return
	if step()==Step.CHEST and not host.player.movement_lesson.done():
		return
	if step()==Step.GATHER and not must_unload():
		var directions: Array[Vector2] = []
		for node in [fiber,tree]:
			if is_instance_valid(node) and not node.is_queued_for_deletion():
				var diff := cam.unproject_position(node.global_position+Vector3.UP)-start
				if diff.length()>=42:
					directions.append(diff)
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
		draw_direction(start,cam.unproject_position(host.harbor.HOME+Vector3.UP)-start,wave)


func draw_direction(start:Vector2,diff:Vector2,wave:float):
	if diff.length()<42:
		return
	var dir := diff.normalized()
	arrow(start+dir*(15+wave*3),dir,clampf(diff.length()-32,24,90))
