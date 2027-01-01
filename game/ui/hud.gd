extends CanvasLayer

const WorkshopStyle = preload("res://game/ui/workshop_art.gd")

const NAMES := {&"credits":"$", &"wood": "Дерево", &"stone": "Камень", &"fiber":"Волокна", &"ore":"Железная руда", &"copper_ore":"Медная руда"}
const GOLD := Color("ffce66")
const Icon = preload("res://game/ui/icons.gd")
var show_hints := true
var reminder: Label
var hints := preload("res://game/ui/hints.gd").new()
var counters := {}
var floats := []


func clear_background(control):
	for state in ["normal","hover","pressed","focus"]:
		control.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	control.add_theme_constant_override("outline_size",6)
	control.add_theme_color_override("font_outline_color",Color("102538"))
	control.add_theme_color_override("font_hover_color",GOLD)


func add_art(parent,key):
	var icon := TextureRect.new()
	icon.texture = Art.art(key)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size = Vector2(36,36)
	icon.position = Vector2(-40,(parent.size.y-36)/2)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)


func refresh_stock():
	var host = $"../Transport"
	var totals = {}
	for stock in [host.inv.counts,host.chest,host.pack,host.kit.cargo]:
		for key in stock:
			if key!=&"credits" and stock[key]>0:
				totals[key] = totals.get(key,0)+stock[key]
	if host.grid.spools>0:
		totals[&"spool"] = host.grid.spools
	if totals==stock_values and stock_rows.get_child_count()>0:
		return
	stock_values = totals
	for child in stock_rows.get_children():
		stock_rows.remove_child(child)
		child.queue_free()
	var keys = totals.keys()
	keys.sort_custom(func(a,b): return stock_title(a)<stock_title(b))
	for key in keys:
		var row := HBoxContainer.new()
		stock_rows.add_child(row)
		row.add_child(host.resource_icon(key))
		var title := Label.new()
		title.text = stock_title(key)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title)
		var count := Label.new()
		count.text = number(totals[key])
		count.modulate = GOLD
		row.add_child(count)
	if keys.is_empty():
		var empty := Label.new()
		empty.text = "Пока нет ресурсов"
		stock_rows.add_child(empty)
	stock_scroll.custom_minimum_size = Vector2(350,mini(390,maxi(46,keys.size()*44)))
	stock_panel.reset_size()


func stock_title(key):
	if key==&"spool":
		return "Провод"
	return NAMES.get(key,Products.ITEMS.get(key,$"../Transport".inv.LABELS.get(key,String(key))))


func _input(event):
	if not stock_panel.visible:
		return
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		stock_panel.hide()
		get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		if not stock_panel.get_global_rect().has_point(event.position) and not stock_button.get_global_rect().has_point(event.position):
			stock_panel.hide()


func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_I:
		show_hints = not show_hints
		hints.visible = show_hints and not build_status.visible and not $"../Demolition".details.visible
const Art = preload("res://game/ui/menu_art.gd")
const Products = preload("res://game/production/processor.gd")
var stock_button: Button
var stock_panel := PanelContainer.new()
var stock_scroll := ScrollContainer.new()
var stock_rows := VBoxContainer.new()
var stock_values := {}
var cart_info: Label
var load_info: Label
var prompt: Label
var toast: Label
var fade: Tween
var menu := preload("res://game/ui/build_catalog.gd").new()
var toggle := Button.new()
var build_status: Label
var grid_status: Label
var locator := Control.new()
var sound := preload("res://game/ui/sound.gd").new()


func _ready() -> void:
	add_child(sound)
	add_child(hints)
	reminder = badge(Vector2(-270,-38),Vector2(255,24),13,Control.PRESET_BOTTOM_RIGHT)
	clear_background(reminder)
	reminder.text = "Нажмите I для панели управления"
	reminder.hide()
	
	var gear := Button.new()
	add_child(gear)
	gear.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gear.position = Vector2(get_viewport().get_visible_rect().size.x-71,18)
	gear.size = Vector2(48,48)
	gear.focus_mode = Control.FOCUS_NONE
	gear.tooltip_text = "Настройки"
	gear.add_child(Icon.new("settings",Vector2(24,24)))
	clear_background(gear)
	gear.pressed.connect(func(): $"../Transport".settings())
	gear.name = "SettingsButton"
	locator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(locator)
	locator.draw.connect(draw_locator)
	stock_button = Button.new()
	add_child(stock_button)
	stock_button.position = Vector2(16,18)
	stock_button.size = Vector2(204,48)
	stock_button.text = "Все ресурсы ▾"
	stock_button.add_theme_font_size_override("font_size",18)
	stock_button.add_theme_constant_override("icon_max_width",36)
	stock_button.icon = Art.art(&"all_stock")
	stock_button.focus_mode = Control.FOCUS_NONE
	clear_background(stock_button)
	stock_button.pressed.connect(func():
		stock_panel.visible = not stock_panel.visible
		if stock_panel.visible:
			refresh_stock()
			stock_scroll.scroll_vertical = 0)
	add_child(stock_panel)
	stock_panel.position = Vector2(16,72)
	stock_panel.add_theme_stylebox_override("panel",WorkshopStyle.window(14))
	stock_panel.add_child(stock_scroll)
	stock_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stock_scroll.add_child(stock_rows)
	stock_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stock_panel.hide()
	counters[&"credits"] = badge(Vector2(268,22),Vector2(142,44),20)
	clear_background(counters.credits)
	counters.credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	counters.credits.modulate = WorkshopStyle.MONEY
	counters.credits.text = "0 $"
	add_art(counters.credits,&"moneybag")
	grid_status = badge(Vector2(468,22),Vector2(340,44),17)
	grid_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	clear_background(grid_status)
	add_art(grid_status,&"bolt_ring")
	load_info = badge(Vector2(58,-51),Vector2(240,34),16,Control.PRESET_BOTTOM_LEFT)
	load_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	clear_background(load_info)
	add_art(load_info,&"bag")
	cart_info = badge(Vector2(342,-51),Vector2(260,34),16,Control.PRESET_BOTTOM_LEFT)
	cart_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	clear_background(cart_info)
	add_art(cart_info,&"cart")
	cart_info.hide()
	prompt = badge(Vector2(-186,-118),Vector2(372,46),18,Control.PRESET_CENTER_BOTTOM)
	prompt.modulate = GOLD
	prompt.hide()
	toast = badge(Vector2(-230,-170),Vector2(460,40),17,Control.PRESET_CENTER_BOTTOM)
	toast.hide()


func badge(at: Vector2, dimensions: Vector2, font_size: int, anchor := Control.PRESET_TOP_LEFT) -> Label:
	var label := Label.new()
	add_child(label)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_preset(anchor)
	label.offset_left = at.x
	label.offset_top = at.y
	label.offset_right = at.x + dimensions.x
	label.offset_bottom = at.y + dimensions.y
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",font_size)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("102538e8")
	panel.shadow_color = Color("07172644")
	panel.shadow_size = 3
	panel.set_corner_radius_all(10)
	label.add_theme_stylebox_override("normal",panel)
	return label


func focus(kind: StringName, amount: int) -> void:
	prompt.visible = amount > 0 and not build_status.visible
	if amount > 0:
		prompt.text = "[ E ]    Собрать   ·   %s  +%d" % [NAMES[kind],amount]


func number(value: float) -> String:
	return str(value).trim_suffix(".0").replace(".", ",")


func pickup(kind: StringName, total: float, delta: float) -> void:
	if counters.has(kind):
		counters[kind].text = number(total)+" $" if kind==&"credits" else "%s    %s" % [NAMES[kind],number(total)]
	if delta == 0 or not NAMES.has(kind):
		return
	if delta > 0 and not get_tree().paused:
		var label := badge(Vector2.ZERO,Vector2(240,42),23)
		clear_background(label)
		label.text = "+%s  %s" % [number(delta),"$" if kind==&"credits" else NAMES[kind]]
		label.modulate = Color("78ed85") if kind==&"credits" else (GOLD if kind==&"wood" else Color("c2eaff"))
		floats.append([label,0.0,28*floats.size()])


func production_float(site,item,amount):
	var label := badge(Vector2.ZERO,Vector2(240,42),18)
	clear_background(label)
	label.text = "+%d %s" % [amount,NAMES.get(item,preload("res://game/production/processor.gd").ITEMS.get(item,item))]
	label.modulate = Color("bdedff")
	floats.append([label,0.0,0,site.global_position+Vector3.UP*4])


func notify_player(message: String) -> void:
	toast.text = message
	if fade:
		fade.kill()
	toast.show()
	toast.modulate.a = 1
	fade = create_tween()
	fade.tween_interval(1)
	fade.tween_property(toast,"modulate:a",0.0,0.5)


func _process(_delta: float) -> void:
	var free = not ($"../Demolition".details.visible or build_status.visible or menu.visible or $"../Transport".shade.visible or $"../Demolition".shade.visible)
	var lessons = $"../Transport".tutorial
	toggle.visible = not lessons.active()
	stock_button.visible = not lessons.landing()
	$SettingsButton.visible = not lessons.landing()
	var allow_stock = free and not lessons.landing()
	free = free and not prompt.visible
	hints.visible = free and show_hints and not lessons.active()
	reminder.visible = free and not show_hints and not lessons.active()
	var camera := get_viewport().get_camera_3d()
	var focus: Vector3 = $"../Player".global_position + Vector3.UP
	var logistics = $"../Transport"
	load_info.text = "Рюкзак   %s / %d кг" % [number(logistics.burden()),logistics.carry_limit()]
	cart_info.visible = logistics.kit.pushing
	if cart_info.visible:
		cart_info.text = "%s   %s / %d кг" % ["Тележка" if logistics.kit.metal else "Тачка",number(logistics.kit.mass()),logistics.kit.capacity()]
	if stock_panel.visible:
		if allow_stock:
			refresh_stock()
		else:
			stock_panel.hide()
	prompt.visible = not $"../Demolition".details.visible and not $"../Demolition".shade.visible and not menu.visible and not build_status.visible and not logistics.kit.pushing and ($"../Player".at_shop or $"../Player".at_home or $"../Player".assisting or is_instance_valid($"../Player".target)) and camera.is_position_in_frustum(focus)
	for entry in floats.duplicate():
		entry[1] += _delta
		var t: float = entry[1]
		entry[0].visible = camera.is_position_in_frustum(focus)
		entry[0].position = camera.unproject_position(entry[3] if entry.size()>3 else focus) - Vector2(120,72+54*t+entry[2])
		entry[0].modulate.a = clampf((1.5-t)*2,0,1)
		if t >= 1.5:
			entry[0].queue_free()
			floats.erase(entry)
	locator.visible = camera != null and camera.position.z > 65 and camera.is_position_in_frustum(focus)
	if locator.visible:
		locator.position = camera.unproject_position(focus)


func draw_locator() -> void:
	locator.draw_arc(Vector2.ZERO, 14, 0, TAU, 48, Color("102538"), 5, true)
	locator.draw_arc(Vector2.ZERO, 14, 0, TAU, 48, GOLD, 3, true)


func style_button(button: Button) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 17)
	WorkshopStyle.decorate(button,false)


func create_menu(on_select: Callable, on_close: Callable) -> void:
	add_child(toggle)
	toggle.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	toggle.offset_left = -244
	toggle.offset_right = -74
	toggle.offset_top = 22
	toggle.offset_bottom = 66
	toggle.text = "Строить   [B]"
	style_button(toggle)
	clear_background(toggle)
	toggle.add_child(Icon.new("tools",Vector2(-11,21)))
	toggle.pressed.connect(sound.cue.bind(&"click"))
	toggle.add_theme_color_override("font_color",GOLD)
	add_child(menu)
	menu.setup(self,$"../Player/Inventory",$"../Grid")
	menu.place.connect(on_select)
	menu.dismissed.connect(on_close)
	build_status = badge(Vector2(-625,-64), Vector2(822,46), 15, Control.PRESET_CENTER_BOTTOM)
	build_status.add_theme_stylebox_override("normal",preload("res://game/ui/workshop_art.gd").surface(Color("10262ef2"),Color("42717b"),20))
	build_status.hide()


func update_unlocks(_catalog: Array, level: int) -> void:
	menu.unlocked = level
	menu.page.queue_redraw()


func show_grid(used: int, capacity: int, stopped: int) -> void:
	grid_status.show()
	grid_status.text = "↑ %d кВт   ·   ↓ %d кВт   ·   Простой %d" % [capacity,used,stopped]
	grid_status.modulate = GOLD if stopped else Color("98ffbf")
	grid_status.mouse_filter = Control.MOUSE_FILTER_STOP
	grid_status.tooltip_text = "Выработка %d кВт, потребление %d кВт. Без питания %d потребителей.\nНагрузка сети указана на опорах. F переключает станцию." % [capacity,used,stopped]
