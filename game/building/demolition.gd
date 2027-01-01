extends CanvasLayer

@onready var hud := $"../HUD"
@onready var inventory := $"../Player/Inventory"
var shade := ColorRect.new()
var message := RichTextLabel.new()
var cancel := Button.new()
var confirm := Button.new()
var pending: Array[Node] = []
var refund := {}
var request: Variant = null
var upgrading := false
var mouse_selection := false
var upgrade_target: Node
var details: Label
var marked: Node
var shine := StandardMaterial3D.new()


func highlight(site):
	if is_instance_valid(marked):
		if site == marked:
			return
		for part in marked.find_children("*","MeshInstance3D",true,false):
			part.material_overlay = null
	marked = site
	if site:
		for part in site.find_children("*","MeshInstance3D",true,false):
			part.material_overlay = shine


func _ready() -> void:
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.albedo_color = Color("ffe25565")
	details = hud.badge(Vector2.ZERO,Vector2(1,46),17,Control.PRESET_CENTER_BOTTOM)
	details.modulate = hud.prompt.modulate
	details.hide()
	shade.process_mode = Node.PROCESS_MODE_ALWAYS
	shade.color = Color("061422aa")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	shade.add_child(panel)
	var style = preload("res://game/ui/workshop_art.gd").window(28)
	panel.add_theme_stylebox_override("panel",style)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -258
	panel.offset_right = 258
	panel.offset_top = -166
	panel.offset_bottom = 166
	var column := VBoxContainer.new()
	panel.add_child(column)
	column.add_theme_constant_override("separation",18)
	message.bbcode_enabled = true
	message.scroll_active = false
	message.fit_content = true
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_color_override("default_color",Color("eff8fa"))
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.size_flags_vertical = Control.SIZE_EXPAND_FILL
	message.add_theme_font_size_override("normal_font_size",18)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size.x = 456
	column.add_child(message)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	column.add_child(row)
	for button in [cancel,confirm]:
		row.add_child(button)
		hud.style_button(button)
		button.custom_minimum_size.y = 48
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.text = "Отмена   [Esc]"
	cancel.shortcut = Shortcut.new()
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	cancel.shortcut.events = [escape]
	cancel.pressed.connect(close)
	confirm.text = "Снести"
	confirm.modulate = Color("ffac8c")
	confirm.pressed.connect(accept)
	shade.hide()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_DELETE or event.physical_keycode == KEY_U):
		if not hud.menu.visible and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			mouse_selection = false
			upgrading = event.physical_keycode == KEY_U
			request = get_viewport().get_mouse_position()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not hud.menu.visible and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		upgrading = true
		mouse_selection = true
		request = event.position


func nearby_site():
	var origin = $"../Player".global_position
	var best = null
	var distance := 1.8
	for group in ["buildings","belts"]:
		for object in get_tree().get_nodes_in_group(group):
			if object.is_queued_for_deletion():
				continue
			var half: Vector3 = (object.footprint.size if group=="buildings" else object.shape.size)*0.5
			var local: Vector3 = object.to_local(origin).abs()-half
			var gap = Vector2(maxf(0,local.x),maxf(0,local.z)).length()
			if local.y<2 and gap<distance:
				best = object
				distance = gap
	return best


func _physics_process(_delta: float) -> void:
	details.visible = false
	if $"../Transport".mode != "":
		request = null
		return
	if hud.build_status.visible or shade.visible or $"../Transport".shade.visible or $"../SaveGame".confirmation.visible or hud.menu.visible or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		request = null
		if not $"../Construction".linking:
			highlight(null)
		return
	var screen: Vector2 = request if request != null else get_viewport().get_mouse_position()
	var deleting := request != null
	request = null
	var camera := get_viewport().get_camera_3d()
	var origin := camera.project_ray_origin(screen)
	var ray := PhysicsRayQueryParameters3D.create(origin, origin+camera.project_ray_normal(screen)*600,7)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(ray)
	var hovered = hit.get("collider")
	var site = hovered if hovered and (hovered.is_in_group("buildings") or hovered.is_in_group("belts")) else null
	if not site and not mouse_selection:
		site = nearby_site()
	mouse_selection = false
	highlight(site if site else (hovered if hovered and hovered.is_in_group("deposits") else null))
	if not site:
		return
	if not site.work.is_empty():
		show_actions("Стройка   •   %.1f с" % site.work.left)
		return
	var actions := PackedStringArray()
	var building = site.is_in_group("buildings")
	if building and site.type_id==site.Kind.DYNAMO:
		actions.append("[ E ]  Крутить")
	if building and site.terminal:
		actions.append("[ G ]  Подключить")
	if building and site.processor and not site.processor.relay:
		actions.append("[ H ]  Груз")
	actions.append("[ U ]  Улучшить")
	actions.append("[ Delete ]  Снести")
	show_actions("     ·     ".join(actions))
	if deleting:
		if not upgrading:
			ask(site)
		else:
			ask_upgrade(site)
		upgrading = false


func show_actions(value: String):
	details.text = value
	var width = ceilf(details.get_minimum_size().x)+44
	details.offset_left = -width/2
	details.offset_right = width/2
	var viewport_size := get_viewport().get_visible_rect().size
	var bottom := -12.0
	var left_panel: Control = hud.cart_info if hud.cart_info.visible else hud.load_info
	if details.offset_left + viewport_size.x / 2 < left_panel.get_rect().end.x + 8 or hud.reminder.visible:
		bottom = -62.0
	if get_viewport().get_mouse_position().y >= viewport_size.y + bottom - 54:
		bottom = 124.0 - viewport_size.y
	details.offset_top = bottom - 46
	details.offset_bottom = bottom
	details.show()


func ask_upgrade(site: Node) -> void:
	if not site.work.is_empty():
		return
	if site.tier>=site.max_tier():
		upgrade_target = null
		message.text = "%s\nУровень %d\n%s\n\nМаксимальный уровень" % [site.title,site.tier,site.effect(site.tier)]
		confirm.text = "Максимальный уровень"
		confirm.disabled = true
		details.hide()
		shade.show()
		return
	upgrade_target = site
	var cost: Dictionary = site.upgrade_cost()
	message.text = "%s\nУровень %d   •   %s\n↓\nУлучшить до уровня %d   •   %s" % [
		site.title,site.tier,site.effect(site.tier),site.tier+1,site.effect(site.tier+1)]
	message.text += "\n\nСтоимость / в наличии"
	for key in cost:
		if key == &"credits":
			message.text += preload("res://game/ui/workshop_art.gd").format_money("\n%d $   /   %s $" % [cost[key],hud.number(inventory.counts[key])])
			continue
		message.text += "\n%s   %d / %s" % [inventory.title(key),cost[key],hud.number(inventory.counts[key])]
	hud.toast.hide()
	confirm.disabled = not inventory.can_pay(cost)
	confirm.text = "Не хватает ресурсов" if confirm.disabled else "Улучшить"
	confirm.modulate = Color("98ffbf")
	details.hide()
	shade.show()


func ask(site: Node) -> void:
	if $"../Transport".busy(site):
		hud.notify_player("Завершите доставку или снимите маршрут")
		return
	confirm.text = "Снести"
	confirm.modulate = Color("ffac8c")
	confirm.disabled = false
	if not pending.is_empty():
		return
	for belt in get_tree().get_nodes_in_group("belts"):
		if belt.source == site or belt.destination == site:
			pending.append(belt)
	pending.append(site)
	refund = {&"wood":0.0, &"stone":0.0, &"credits":0.0}
	for object in pending:
		for kind in object.paid:
			refund[kind] = refund.get(kind,0.0)+object.paid[kind]*0.5
	message.text = "Снести объект «%s»?" % site.title
	if pending.size() > 1:
		message.text += "\nТакже будут сняты конвейеры (%d)." % (pending.size()-1)
	if site.is_in_group("buildings") and site.processor and site.processor.total() > 0:
		message.text += "\nБудут потеряны запасы (%d ед.)." % site.processor.total()
	message.text += "\n\nВозврат 50%"
	for key in refund:
		if refund[key]>0:
			if key==&"credits":
				message.text += preload("res://game/ui/workshop_art.gd").format_money("\n%s $" % hud.number(refund[key]))
			else:
				message.text += "\n%s   %s" % [inventory.title(key),hud.number(refund[key])]
	details.hide()
	shade.show()


func close() -> void:
	upgrade_target = null
	confirm.disabled = false
	pending.clear()
	shade.hide()


func accept() -> void:
	if upgrade_target:
		var site := upgrade_target
		var cost: Dictionary = site.upgrade_cost()
		if site.work.is_empty() and site.tier < site.max_tier() and inventory.pay(cost):
			for key in cost:
				site.paid[key] = site.paid.get(key,0)+cost[key]
			$"../Construction".begin_work(site,true)
			hud.sound.cue(&"upgrade")
			$"../Grid".rebuild()
			hud.notify_player("Начато улучшение   •   "+site.title)
		close()
		return
	if pending.is_empty():
		return
	for object in pending:
		object.get_parent().remove_child(object)
		object.queue_free()
	for kind in refund:
		inventory.add(kind,refund[kind])
	for site in get_tree().get_nodes_in_group("buildings"):
		if site.processor and site.processor.relay and site.processor.total() == 0:
			var attached := false
			for belt in get_tree().get_nodes_in_group("belts"):
				if belt.source == site or belt.destination == site:
					attached = true
					break
			if not attached:
				site.processor.output = &""
	hud.toast.text = "Возвращено 50%"
	hud.sound.cue(&"remove")
	$"../Grid".rebuild()
	close()

