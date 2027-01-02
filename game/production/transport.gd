extends Node3D

const PartIcons = preload("res://game/ui/component_icons.gd")

const Factory = preload("res://game/building/factory.gd")
const P = preload("res://game/production/processor.gd")
const Fleet = preload("res://game/production/fleet.gd")
const ASSEMBLY = [[&"car",&"gear"],[],[&"motor",&"coil"]]
const SHIP_COST = {&"wood":6,&"stone":4}
const TYPES = ["Грузовик","Корабль","Вертолёт"]
const Trade = preload("res://game/production/trade.gd")
var trade = Trade.new()
const REMOTE = [&"ore",&"copper_ore"]
const TITLES = ["Железный остров","Медный остров"]
const anchor = Vector3(174,2,0)
var previous := Button.new()
var go_back := Callable()
var home_rank := 1
var harbor = preload("res://game/production/harbor.gd").new()
var pack := {}
var chest := {}
var sack := false
var backpack := false
var sewing := 0.0
const BAG_COST = {&"wood":2,&"fiber":15}
@onready var player = $"../Player"
var supplies := {}
var dirty := true
@onready var land = $"../Island"
var islands := []
@onready var roads = preload("res://game/production/roads.gd").new(self)
var order := {}
var merchant: Node3D
var timer: Label
var routes := []
var fleet := [0,0,0]
var mode := ""
var first
var vehicle := 0
var cargo: StringName
var click = null
var shade := ColorRect.new()
var panel := PanelContainer.new()
var guide := preload("res://game/ui/production_guide.gd").new()
var column := VBoxContainer.new()
var scroll := ScrollContainer.new()
@onready var hud = $"../HUD"
@onready var builder = $"../Construction"
@onready var inv = $"../Player/Inventory"
@onready var grid = $"../Grid"
@onready var dialog = $"../Demolition"


var energy = preload("res://game/electricity/research.gd").new()
var forge = preload("res://game/production/forge.gd").new()
var kit = preload("res://game/player/field_kit.gd").new()

var tutorial = preload("res://game/ui/tutorial.gd").new()


func _ready():
	energy.t = self
	trade.t = self
	add_child(kit)
	kit.setup(self)
	Fleet.harbor(self,anchor)
	merchant = Fleet.model(1)
	for child in merchant.get_children():
		if child.position.x==1:
			child.hide()
	add_child(merchant)
	merchant.hide()
	add_child(harbor)
	harbor.setup(self)
	add_child(forge)
	forge.setup(self)
	builder.built.connect(mark_dirty)
	get_tree().node_removed.connect(obstacle_removed)
	timer = hud.badge(Vector2(24,321),Vector2(350,36),15)
	timer.hide()
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	shade.process_mode = PROCESS_MODE_ALWAYS
	layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("06142294")
	shade.add_child(panel)
	shade.add_child(guide)
	guide.setup(self)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -325
	panel.offset_right = 325
	panel.offset_top = -294
	panel.offset_bottom = 294
	panel.add_theme_stylebox_override("panel",WorkshopArt.window())
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	stack.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",8)
	scroll.add_child(column)
	var back := Button.new()
	var footer := HBoxContainer.new()
	stack.add_child(footer)
	for action in [previous,back]:
		footer.add_child(action)
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.text = "Закрыть   [Esc]"
	hud.style_button(back)
	back.custom_minimum_size.y = 42
	back.shortcut = Shortcut.new()
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	back.shortcut.events = [escape]
	back.pressed.connect(cancel)
	previous.text = "Назад   [Backspace]"
	hud.style_button(previous)
	previous.custom_minimum_size.y = 42
	previous.pressed.connect(func():
		if go_back.is_valid():
			confirm_order_exit(go_back))
	previous.hide()
	shade.hide()
	add_child(tutorial)
	tutorial.setup(self)


func confirm_order_exit(destination: Callable):
	if not column.get_child_count() or not column.get_child(0).has_meta("cart_title") or trade.basket.is_empty():
		destination.call()
		return
	var prompt := ConfirmationDialog.new()
	prompt.title = "Оформить заказ?"
	prompt.dialog_text = "Заказать выбранные товары перед выходом?\n"+trade.summary(trade.basket)
	prompt.ok_button_text = "Заказать"
	prompt.cancel_button_text = "Остаться"
	prompt.add_button("Выйти без заказа",true,"discard")
	prompt.custom_action.connect(func(_id):
		trade.basket.clear()
		prompt.queue_free()
		destination.call())
	prompt.confirmed.connect(func():
		prompt.queue_free()
		trade.checkout()
		if not trade.basket.is_empty():
			hud.notify_player("Проверьте баланс и место доставки"))
	prompt.canceled.connect(prompt.queue_free)
	add_child(prompt)
	prompt.popup_centered(Vector2i(500,200))


func cancel():
	confirm_order_exit(close)
	if builder.linking and builder.source and builder.selected_item.is_empty():
		builder.source = null


func close():
	shade.hide()


var saved_status: Rect2


func stop_mode():
	if mode!="":
		hud.build_status.autowrap_mode = TextServer.AUTOWRAP_OFF
		hud.build_status.position = saved_status.position
		hud.build_status.size = saved_status.size
	mode = ""
	first = null
	click = null
	hud.build_status.visible = builder.linking or builder.preview!=null
	dialog.highlight(null)


func handbook():
	if tutorial.active():
		return
	if hud.menu.visible:
		builder.toggle_menu()
	page("Справочник")
	panel.hide()
	guide.show()
	guide.select(guide.target)


const MenuArt = preload("res://game/ui/menu_art.gd")
const WorkshopArt = preload("res://game/ui/workshop_art.gd")


func header_card(shop_view):
	var card = WorkshopArt.new()
	card.stall = shop_view
	card.caption = "Торговая лавка" if shop_view else "Дом механика"
	card.sub = "Приморский рынок" if shop_view else "Уровень %d" % home_rank
	card.balance = "%d $" % inv.counts.credits if shop_view else ""
	column.add_child(card)
	column.move_child(card,0)
	column.get_child(1).hide()


func return_button(action: Callable):
	go_back = action
	previous.show()


func page(title):
	tutorial.focus_button = null
	tutorial.refresh_action()
	previous.hide()
	go_back = Callable()
	guide.hide()
	panel.show()
	stop_mode()
	$"../Player/Pivot".release_cursor()
	dialog.request = null
	dialog.details.hide()
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0
	shade.show()
	note(title,23)


func money_text(control,value,size_px,is_button=false):
	var caption := RichTextLabel.new()
	caption.bbcode_enabled = true
	caption.scroll_active = false
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_font_size_override("normal_font_size",size_px)
	caption.add_theme_color_override("default_color",WorkshopArt.TEXT if is_button else (WorkshopArt.HEADING if size_px>16 else WorkshopArt.BODY))
	caption.text = "[center]"+WorkshopArt.format_money(value)+"[/center]"
	control.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if control is Label:
		control.self_modulate = Color.TRANSPARENT
		control.modulate = Color.WHITE
	else:
		for state in ["font_color","font_hover_color","font_pressed_color","font_disabled_color","font_focus_color","font_hover_pressed_color"]:
			control.add_theme_color_override(state,Color.TRANSPARENT)


func note(value,size_px=16):
	var label := Label.new()
	label.text = value
	if value.begins_with("Корзина"):
		label.set_meta("cart_title",true)
	if value.begins_with("В корзине"):
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 530
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",size_px)
	label.modulate = WorkshopArt.HEADING if size_px>16 else WorkshopArt.BODY
	if value.contains(" $"):
		money_text(label,value,size_px)
	column.add_child(label)


func button(title,action,locked=false):
	var b := Button.new()
	b.clip_text = true
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(b)
	hud.style_button(b)
	b.custom_minimum_size.y = 40
	if title.to_lower().contains("заброшенный сундук"):
		WorkshopArt.decorate(b,true)
	b.text = title
	if title.contains(" $"):
		money_text(b,title,b.get_theme_font_size("font_size"),true)
	b.disabled = locked
	b.pressed.connect(hud.sound.cue.bind(&"click"))
	b.pressed.connect(action)
	return b


func settings():
	if tutorial.landing():
		return
	page("Настройки")
	for pair in [["Звук","sounds","effects"],["Музыка","music","music_gain"]]:
		var check := CheckBox.new()
		check.text = pair[0]
		check.button_pressed = hud.sound.setting(pair[1])
		check.toggled.connect(hud.sound.change.bind(pair[1]))
		column.add_child(check)
		var slider := HSlider.new()
		slider.max_value = 1
		slider.step = 0.01
		slider.value = hud.sound.setting(pair[2])
		slider.custom_minimum_size.y = 32
		slider.value_changed.connect(hud.sound.change.bind(pair[2]))
		column.add_child(slider)
	button("Сохранить игру   [F6]",func(): close(); $"../SaveGame".ask_save())
	button("Загрузить игру   [F9]",func(): close(); $"../SaveGame".ask_load())
	if not tutorial.active():
		button("Тест   •   +100 ресурсов и 1000 $",bonus)
	button("Выход",quit_page)


func quit_page():
	page("Выйти из игры?")
	note("Несохранённые изменения будут потеряны.")
	button("Сохранить и выйти",save_exit)
	button("Выйти без сохранения",get_tree().quit)
	return_button(settings)


func save_exit():
	close()
	if $"../SaveGame".save_game():
		get_tree().quit()


func sites():
	return get_tree().get_nodes_in_group("buildings")


func port(id:=0,include_work:=false):
	for site in sites():
		if site.type_id == Factory.Kind.PORT and land.region(site.position)==id and (include_work or site.work.is_empty()):
			return site
	return null


func busy(site):
	if site == port(0,true) and not order.is_empty() and not order.get("small",false):
		return true
	for r in routes:
		if r.a == site or r.b == site:
			return true
	return false


func focus_quay():
	var id = land.region($"../Player/Pivot".global_position)
	if id>islands.size():
		id = 0
	jump(land.QUAYS[id])


func jump(p):
	harbor.shot = false
	close()
	var pivot = $"../Player/Pivot"
	pivot.top_level = true
	pivot.position = p
	pivot.distance = 43


func amount(key,consume=false,main_only=true):
	var total := int(supplies.get(key,0))
	if consume and total>0:
		supplies[key] -= 1
		return 1
	for site in sites():
		if (not main_only or land.region(site.position)==0) and site.work.is_empty() and site.processor and not site.processor.relay and (site.processor.output.is_empty() or site.processor.output==key):
			if site.available(key)>0 and consume:
				site.processor.stock[key] -= 1
				return 1
			total += site.available(key)
	return total


func order_status():
	if order.get("sale",false):
		if harbor.opening<26:
			return "Ожидание причала"
		if order.has("depart"):
			return "Продано   •   Корабль отплывает"
		return "Погрузка   •   %d с" % ceili(4-order.get("lift",0.0)) if order.left<=0 else "До погрузки   •   %d с" % ceili(order.left)
	if order.is_empty() and not trade.pier.is_empty():
		return "Товар в лавке"
	if order.is_empty():
		return "Купить и продать"
	if harbor.opening<26:
		return "Пирс занят   •   %d с" % ceili(26-harbor.opening)
	if order.has("depart"):
		return "В лавке" if order.get("small",false) else "В порту   •   Забрать [H]"
	if order.has("lift"):
		return "Разгрузка   •   %d с" % ceili(4-order.lift) if order.lift<4 else "Освободите место в порту"
	return "%s ×%d   •   %s" % ["Корзина" if order.has("goods") else trade.title(order.item),order.count,("%d с" % ceili(order.left+4)) if order.left>0 else "Нет места"]


func shop():
	if tutorial.active():
		return
	if trade.near() and harbor.opening>=10:
		trade.menu()


func buy(key):
	trade.buy(key,not port())


func discover(i,spawn:=true):
	if i != islands.size():
		return
	var root = land.open_island(i+1,spawn)
	islands.append(root)
	Fleet.harbor(root,land.QUAYS[i+1]-root.position,true)
	Fleet.signpost(root,TITLES[i],Vector3(-43,6,6))


func explore():
	if energy.industry>=3 and port() and islands.size()<2 and inv.pay({&"wood":5,&"stone":3}):
		discover(islands.size())
		expeditions()


func production_overview():
	page("Цеха и снабжение островов")
	if energy.industry<3:
		button("Изучите «Шахты и экспедиции»",energy.branch.bind(2))
	note("1   •   Руда и комплектующие",19)
	note("Железо → плавильня → цех шасси или станок\nМедная руда → медная печь → волочильный стан → намотчик")
	var steps = ["Волочение","Обмотка","Машиностроение"]
	if builder.learned<3:
		var step = builder.learned
		button("Производство   •   "+steps[step],energy.branch.bind(2))
	note("2   •   Сборка на главном острове",19)
	note("Колёса %d/4   •   Лобовое стекло %d/1" % [amount(&"wheel"),amount(&"glass")])
	note("Шасси %d   •   Моторы %d   •   Автомобили %d" % [amount(&"chassis"),amount(&"motor"),amount(&"car")])
	button("Открыть схемы сборки   [F1]",handbook)
	note("3   •   Порты и рейсы",19)
	for id in islands.size()+1:
		var dock = port(id)
		var status = "Нет порта"
		if dock:
			status = "Груз %d/%d" % [dock.processor.total(),dock.processor.capacity]
		button(island_name(id)+"   •   "+status,jump.bind(land.QUAYS[id]))
	button("Экспедиции и морские рейсы",expeditions)
	button("Транспорт и маршруты   •   %d в работе" % routes.size(),garage)


func expeditions():
	page("Острова")
	button("Главный остров   •   Осмотреть",jump.bind(land.QUAYS[0]))
	if islands.size()<2:
		if energy.industry<3:
			button("Изучите «Шахты и экспедиции»",energy.industry_menu)
		button("Открыть %s   •   5 дерева и 3 камня" % TITLES[islands.size()],explore,energy.industry<3 or not port() or not inv.can_pay({&"wood":5,&"stone":3}))
		if not port():
			note("Для экспедиции нужен порт")
	for i in islands.size():
		button(TITLES[i]+"   •   Добыча шахт ×2   •   Осмотреть",jump.bind(islands[i].position))
	var origin = land.region(player.position)
	if not islands.is_empty():
		note("Посадка у причала",16)
		for id in islands.size()+1:
			if id!=origin:
				button("Паром   →   "+island_name(id),travel_to.bind(id),not at_quay(origin) or kit.pushing)
	button("Рейсы между портами",sea_routes)
	button("Транспорт и маршруты",garage)


func garage():
	page("Транспорт и маршруты")
	for r in routes:
		var goods = P.ITEMS[r.item]
		if r.back!=&"":
			goods += " ⇄ "+P.ITEMS[r.back]
		button("%s   •   %s\n%s" % [TYPES[r.kind],goods,route_status(r)],route_info.bind(r))
	button("Справочник производства   [F1]",handbook)
	note("Детали берутся с заводов, складов и порта главного острова.")
	button("Собрать грузовик   •   автомобиль + шестерня",make.bind(0),not amount(&"car") or not amount(&"gear"))
	button("Построить корабль   •   6 дерева + 4 камня",make.bind(1),not port() or not inv.can_pay(SHIP_COST))
	button("Собрать вертолёт   •   мотор + катушка",make.bind(2),not amount(&"motor") or not amount(&"coil"))
	note("Свободно   •   Грузовики %d    Корабли %d    Вертолёты %d" % fleet)
	for k in [0,2]:
		button(TYPES[k]+"   •   Выбрать отправителя и получателя",local_route.bind(k),fleet[k]==0)
	button("Корабль   •   Маршрут между портами",sea_routes)
	button("Острова",expeditions)

func route_status(r):
	if r.blocked:
		return "Нет пути"
	if r.a.work or r.b.work:
		return "Ожидание окончания стройки"
	var destination = r.a if r.returning else r.b
	var key = r.back if r.returning else r.item
	if r.load>0 and r.distance==(0.0 if r.returning else r.curve.get_baked_length()):
		return "Выгрузка" if destination.processor.room(key) else "Получатель заполнен"
	if not r.returning and r.distance==0 and r.load==0:
		return "Ожидание отправки"
	var leg = "Обратно" if r.returning else "Туда"
	return leg+"   •   "+("%s ×%d" % [P.ITEMS[key],r.load] if r.load else "Без груза")


func route_info(r):
	page(TYPES[r.kind]+"   •   "+route_status(r))
	note(place_name(r.a)+"   →   "+place_name(r.b))
	note("Туда   •   %s   •   Свободно %d" % [P.ITEMS[r.item],r.a.available(r.item)])
	if r.back!=&"":
		note("Обратно   •   %s   •   Свободно %d" % [P.ITEMS[r.back],r.b.available(r.back)])
	button("Показать на карте",jump.bind(r.body.position))
	button("К списку маршрутов",garage)
	note("При снятии маршрута груз остаётся у отправителя.",15)
	button("Снять маршрут",remove_route.bind(r))


func place_name(site):
	if site.type_id==Factory.Kind.PORT:
		return "Порт • "+island_name(land.region(site.position))
	return "%s #%d" % [site.title,sites().find(site)+1]


func make(k):
	if k==1:
		if not port() or not inv.pay(SHIP_COST):
			return
	else:
		var recipe = ASSEMBLY[k]
		for key in recipe:
			if not amount(key):
				return
		for key in recipe:
			amount(key,true)
	fleet[k] += 1
	garage()


func local_route(k):
	start("route")
	vehicle = k


func start(action):
	if hud.menu.visible:
		builder.toggle_menu()
	close()
	stop_mode()
	saved_status = hud.build_status.get_rect()
	mode = action
	hud.build_status.show()
	hud.build_status.modulate = Color.WHITE
	hud.build_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.build_status.add_theme_color_override("font_color",Color("ffda84"))


func choose_item(site):
	page("Какой груз отправлять?")
	for key in P.ITEMS:
		if site.processor.accepts(key):
			button("%s    •    В наличии %d" % [P.ITEMS[key],site.available(key)],choose.bind(site,key))


func choose(site,key):
	if builder.linking:
		builder.selected_item = key
		close()
	else:
		start("route")
		first = site
		cargo = key


func _input(event):
	if mode!="" and event is InputEventKey and event.pressed and (event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE):
		stop_mode()
		get_viewport().set_input_as_handled()


func _unhandled_input(event):
	if dialog.shade.visible or $"../SaveGame".confirmation.visible:
		return
	if shade.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_BACKSPACE and previous.visible and not get_viewport().gui_get_focus_owner() is LineEdit:
			previous.pressed.emit()
			get_viewport().set_input_as_handled()
		elif event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			cancel()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and (hud.menu.visible or hud.build_status.visible):
			return
		if tutorial.active() and event.keycode!=KEY_ESCAPE:
			return
		if kit.handle(event.physical_keycode):
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_F1:
			handbook()
		elif event.physical_keycode == KEY_H:
			manual()
		elif event.physical_keycode == KEY_G:
			start("wire")
		elif event.keycode == KEY_ESCAPE and not hud.menu.visible and mode=="":
			settings()
		elif event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_B:
			stop_mode()
		else:
			return
		if event.physical_keycode != KEY_B:
			get_viewport().set_input_as_handled()
	if mode!="" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		click = event.position
		get_viewport().set_input_as_handled()


func _physics_process(delta):
	energy.tick(delta)
	if ferry:
		advance_ferry(delta)
	kit.tick(delta)
	forge.tick(delta)
	trade.tick(delta)
	if sewing>0:
		sewing = maxf(0,sewing-delta)
		if sewing==0:
			var first_bag = not sack
			backpack = sack
			sack = true
			if first_bag and shade.visible and column.get_child_count() and column.get_child(0).has_meta("workbench_view"):
				workbench()
			player.get_node("Mechanic").backpack.show()
			var ready_text = "Рюкзак готов" if backpack else "Мешок готов"
			hud.notify_player("%s   •   Теперь можно нести %d кг" % [ready_text,carry_limit()])
			hud.sound.cue(&"upgrade")
	if shade.visible and column.get_child_count()>0 and column.get_child(0).has_meta("workbench_view"):
		for row in column.get_children():
			if row.has_meta("craft_timer"):
				var cart_job = row.get_meta("craft_timer")=="cart"
				var left = kit.making if cart_job else sewing
				if left<=0:
					craft_menu()
					break
				row.text = "%s   •   %d с" % ["Тачка" if cart_job else "Пошив",ceili(left)]
	if mode!="" and (hud.menu.visible or shade.visible):
		stop_mode()
	if mode!="":
		pick()
	if not order.is_empty():
		deliver(delta)
	if shade.visible and column.get_child_count()>0 and column.get_child(0).has_meta("cargo_view"):
		var dock = nearby_port()
		if cargo_state(dock)!=last_cargo:
			var offset = scroll.scroll_vertical
			manual()
			scroll.set_deferred("scroll_vertical",offset)
	if shade.visible and column.get_child_count()>0:
		for child in column.get_children():
			if child.has_meta("shop_order"):
				var caption = trade.order_caption()
				if child.text!=caption:
					child.text = caption
			elif child.has_meta("shop_pickup"):
				child.visible = not trade.pier.is_empty()
				if child.visible:
					child.text = trade.pickup_caption()
			elif child.has_meta("delivery_progress") and not order.is_empty():
				child.text = order_status()
	timer.visible = not order.is_empty() and not hud.menu.visible
	if timer.visible:
		timer.text = ("Продажа   •   " if order.get("sale",false) else "Доставка   •   ") + order_status()
	if dirty:
		reroute()
	for r in routes:
		drive(r,delta)


func pick():
	var cam = get_viewport().get_camera_3d()
	var pos = click if click!=null else get_viewport().get_mouse_position()
	var origin = cam.project_ray_origin(pos)
	var ray = PhysicsRayQueryParameters3D.create(origin,origin+cam.project_ray_normal(pos)*600,3)
	var site = get_world_3d().direct_space_state.intersect_ray(ray).get("collider") as Factory
	var pressed = click!=null
	click = null
	dialog.highlight(site)
	var hint = "Провода ×%d   •   Выберите первую точку" % grid.spools if mode=="wire" else TYPES[vehicle]+"   •   Выберите источник"
	if first:
		hint = place_name(first)+"   →   "+("Вторая точка" if mode=="wire" else P.ITEMS[cargo]+"   •   Укажите получателя")
	if site:
		hint += "   •   "+place_name(site)
		if mode=="wire" and site.type_id==Factory.Kind.POLE:
			hint += "   %d/%d пров.   %d/%d кВт" % [site.wire_count,site.wire_limit(),site.through_kw,site.kw_limit()]
	if mode=="wire":
		hint = "Электросеть   •   "+hint
	hud.build_status.text = hint+"   •   Esc  Отмена"
	hud.build_status.autowrap_mode = TextServer.AUTOWRAP_OFF
	var width = minf(hud.build_status.get_minimum_size().x+44,get_viewport().get_visible_rect().size.x-32)
	hud.build_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.build_status.offset_top = -18-maxf(46,hud.build_status.get_minimum_size().y+14)
	hud.build_status.offset_left = -width/2
	hud.build_status.offset_right = width/2
	if not pressed or not site:
		return
	if mode=="wire":
		if not first and site.terminal:
			first = site
		elif first:
			hud.notify_player(grid.wire(first,site))
			first = null
		else:
			hud.notify_player("Здесь нет подключения к сети")
		return
	if site.work or not site.processor or site.processor.relay:
		hud.notify_player("Выберите склад или производство")
		return
	if not first:
		if site.processor.output.is_empty():
			choose_item(site)
		else:
			first = site
			cargo = site.processor.output
	elif site!=first and site.processor.accepts(cargo):
		if add_route(vehicle,first,site,cargo):
			stop_mode()
			hud.notify_player("Маршрут запущен")
	else:
		hud.notify_player("Несовместимый получатель")


func deliver(delta):
	if harbor.opening<26:
		return
	if order.has("depart"):
		if order.get("sale",false):
			harbor.crate.visible = order.depart+delta<14
		order.depart += delta
		harbor.sail(order.depart/14.0)
		if order.get("sale",false):
			harbor.crate.position = merchant.position+merchant.basis*Vector3(1,0.65,0)
			harbor.crate.scale = merchant.scale
			harbor.crate.rotation.y = merchant.rotation.y
		if order.depart>=14:
			order.clear()
			harbor.crate.scale = Vector3.ONE
			harbor.crate.rotation.y = 0
			if shade.visible and column.get_child_count()>0 and column.get_child(0).has_meta("sales"):
				trade.sale_menu()
			elif shade.visible and column.get_child_count()>0 and column.get_child(0).has_meta("cart_title"):
				trade.orders()
		return
	var small = order.get("small",false)
	if not small and not port():
		return
	var unload_time = maxf(0,delta-order.left)
	order.left = maxf(0,order.left-delta)
	merchant.show()
	merchant.scale = Vector3.ONE
	merchant.position = harbor.BERTH+Vector3(order.left*6,0,0)
	merchant.rotation.y = PI
	harbor.crate.show()
	harbor.crate.rotation.y = 0
	harbor.crate.scale = Vector3.ONE
	if order.get("sale",false):
		var pier = harbor.loading_point()
		harbor.crate.position = pier
		if order.left<=0:
			order.lift = minf(4.0,order.get("lift",0.0)+unload_time)
			harbor.lift(harbor.crate,pier,merchant.position+Vector3(-1,0.65,0),order.lift/4.0,1.3)
			if order.lift>=4:
				order.depart = 0.0
				var income = trade.total(order.goods,Trade.PRICES)
				inv.add(&"credits",income)
				tutorial.trade_lesson.sold = true
				trade.receipt = "Продано   •   +%d $" % income
				hud.notify_player(trade.receipt)
				if shade.visible and column.get_child_count()>0:
					if column.get_child(0).has_meta("sales"):
						trade.sale_menu()
					elif column.get_child(0).has_meta("cart_title"):
						trade.orders()
		return
	harbor.crate.position = merchant.position+Vector3(-1,0.65,0)
	var target = null if small else port().processor
	var room = small or target.capacity-target.total()>=order.count
	if order.left==0 and (order.has("lift") or room):
		order.lift = minf(4.0,order.get("lift",0.0)+unload_time)
		var drop = harbor.loading_point() if small else port().position+Vector3(0,3.8,0)
		harbor.lift(harbor.crate,harbor.BERTH+Vector3(-1,0.65,0),drop,order.lift/4.0,1.3)
		if order.lift>=4 and room:
			var stock = trade.pier if small else target.stock
			for key in order.get("goods",{order.item:order.count}):
				stock[key] = stock.get(key,0)+order.get("goods",{}).get(key,order.count)
			hud.notify_player("Лавка   •   Заберите заказ [E]" if small else "Порт   •   Заберите груз [H]")
			harbor.crate.hide()
			harbor.update_pallet()
			order.depart = 0.0
			if shade.visible and column.get_child_count()>0 and column.get_child(0).has_meta("cart_title"):
				trade.orders()


func mark_dirty():
	dirty = true


func obstacle_removed(node):
	if (node is Factory and not node.paid.is_empty()) or node.has_meta("index"):
		dirty = true


func route_curve(points):
	var curve := Curve3D.new()
	for p in points:
		curve.add_point(p)
	return curve


func reroute():
	dirty = false
	var grids := {}
	for r in routes:
		if r.kind!=0:
			continue
		var points = roads.road(r.a,r.b,grids)
		r.blocked = points.size()<2
		if r.blocked:
			continue
		var location = r.curve.sample_baked(r.distance)
		r.points = points
		r.curve = route_curve(points)
		r.distance = r.curve.get_closest_offset(location)


func berth(site):
	return site.position+Vector3(22 if land.region(site.position)==0 else -22,-1.8,0)


func sea_path(a,b):
	var start = berth(a)
	var end = berth(b)
	return PackedVector3Array([start,Vector3(224,0.2,start.z),Vector3(224,0.2,end.z),end])


func add_route(k,a,b,key,saved={},back=&""):
	back = saved.get("back",back)
	if back!=&"" and (k!=1 or back==key or not P.ITEMS.has(back)):
		return false
	if not a.processor or not b.processor or not b.processor.accepts(key) or not P.ITEMS.has(key):
		return false
	if k==1 and (a.type_id!=Factory.Kind.PORT or b.type_id!=Factory.Kind.PORT or land.region(a.position)==land.region(b.position)):
		return false
	if saved.is_empty() and (fleet[k]<1 or a==b):
		return false
	var points := PackedVector3Array()
	if k==0:
		points = saved.points if saved.has("points") else roads.road(a,b,{})
		if points.size()<2:
			hud.notify_player("Нет сухопутного пути")
			return false
	elif k==1:
		points = sea_path(a,b)
	else:
		points = PackedVector3Array([a.position+Vector3.UP*7,a.position+Vector3.UP*13,b.position+Vector3.UP*13,b.position+Vector3.UP*7])
	var curve = route_curve(points)
	var model = Fleet.model(k)
	add_child(model)
	model.position = points[0]
	var r = {"kind":k,"a":a,"b":b,"item":key,"body":model,"curve":curve,"points":points,
		"load":saved.get("load",0),"returning":saved.get("returning",false),"distance":saved.get("distance",0.0)}
	r.back = back
	r.blocked = false
	r.offload = saved.get("offload",0.0)
	if k==1:
		r.containers = []
		for part in model.get_children():
			if part.position.x==1:
				part.hide()
				r.containers.append(part)
		r.crate = preload("res://game/world/shapes.gd").box(self,Vector3.ZERO,Vector3(2.4,1.3,1.8),Color("ffb336"))
		r.crate.hide()
	routes.append(r)
	a.freight.append(r)
	if back!=&"":
		b.freight.append(r)
	if saved.is_empty():
		fleet[k] -= 1
	return true


func remove_route(r):
	r.a.freight.erase(r)
	r.b.freight.erase(r)
	if r.kind==1:
		r.crate.queue_free()
	r.body.queue_free()
	fleet[r.kind] += 1
	routes.erase(r)
	garage()


func drive(r,delta):
	if r.blocked or r.a.work or r.b.work:
		return
	var length = r.curve.get_baked_length()
	if r.distance==0 and not r.returning and r.load==0:
		var capacity = [6,12,4][r.kind]
		r.load = mini(capacity,r.a.available(r.item))
	var collect_return = r.back!=&"" and r.b.available(r.back)>0
	if r.load or r.returning or collect_return or r.distance>0:
		r.distance = clampf(r.distance+delta*[5,7,12][r.kind]*(-1 if r.returning else 1),0,length)
	if r.kind==1:
		for box in r.containers:
			box.visible = r.load>0 and r.offload==0
	r.body.position = r.curve.sample_baked(r.distance)
	var dir = r.curve.sample_baked(minf(length,r.distance+0.4))-r.curve.sample_baked(maxf(0,r.distance-0.4))
	if absf(dir.x)+absf(dir.z)>0.001:
		r.body.rotation.y = atan2(-dir.z,dir.x)+(PI if r.returning else 0.0)
	if r.kind==2:
		r.body.get_node("Rotor").rotate_y(delta*25)
	if r.distance!=(0.0 if r.returning else length):
		return
	var sender = r.b if r.returning else r.a
	var receiver = r.a if r.returning else r.b
	var key = r.back if r.returning else r.item
	if r.load>0:
		if not receiver.processor.room(key):
			return
		if r.kind==1:
			r.offload = minf(3.0,r.offload+delta)
			var progress = r.offload/3.0
			r.crate.visible = progress<1
			r.crate.position = (r.body.position+Vector3.UP*1.7).lerp(receiver.position+Vector3.UP*3.8,progress)+Vector3.UP*5*sin(progress*PI)
			if progress<1:
				return
		while r.load>0 and receiver.processor.room(key):
			sender.processor.stock[key] -= 1
			receiver.processor.stock[key] += 1
			r.load -= 1
		if r.load>0:
			return
	r.returning = not r.returning
	r.offload = 0.0
	if r.returning and r.back!=&"":
		r.load = mini(12,r.b.available(r.back))


func snapshot(nodes):
	var lines = []
	for r in routes:
		lines.append({"kind":r.kind,"from":nodes.find(r.a),
			"to":nodes.find(r.b),"item":r.item,"back":r.back,"load":r.load,"offload":r.offload,"returning":r.returning,"distance":r.distance,"points":r.points})
	return {"lessons":tutorial.snapshot(),"tutorial_unpacked":tutorial.unpacked,"research":energy.snapshot(),"industry_v2":true,"industry":energy.industry,"energy":energy.level,"hydro":energy.hydro,"trade":trade.snapshot(),"forge":forge.snapshot(),"kit":kit.snapshot(),"tools":player.tools,"tool_levels":player.tool_levels.duplicate(),"sack":sack,"backpack":backpack,"sewing":sewing,"chest":chest.duplicate(),
		"carried":inv.carried.duplicate(),"gathered":inv.gathered.duplicate(),"shore_home":harbor.HOME==harbor.SHORE_HOME,"opening":harbor.opening,"upgrade":harbor.upgrade,"home":home_rank,"pack":pack.duplicate(),"supplies":supplies.duplicate(),"fleet":fleet.duplicate(),"islands":islands.size(),"order":order.duplicate(true),"routes":lines}


func restore(data,nodes):
	if ferry:
		ferry.queue_free()
		ferry = null
		passage.clear()
	stop_mode()
	for r in routes:
		if r.kind==1:
			r.crate.free()
		r.body.free()
	routes.clear()
	for root in islands:
		root.free()
	islands.clear()
	land.water_material.set_shader_parameter("discovered",0)
	for i in data.get("islands",0):
		discover(i,false)
	fleet = data.get("fleet",[0,0,0]).duplicate()
	var legacy_line = nodes.any(func(n): return n.is_in_group("belts") or (n is Factory and n.type_id in energy.AUTOMATION))
	energy.industry = data.get("industry",2 if legacy_line else 0)
	if not data.has("industry_v2") and (islands.size()>0 or nodes.any(func(n): return n is Factory and n.type_id in energy.HEAVY)):
		energy.industry = 3
	energy.level = data.get("energy",4 if nodes.any(func(n): return n is Factory and n.type_id==Factory.Kind.STATION) else 0)
	energy.hydro = data.get("hydro",false)
	energy.restore(data.get("research",{}))
	quantities.clear()
	trade.restore(data.get("trade",{}))
	order = data.get("order",{}).duplicate(true)
	merchant.hide()
	harbor.crate.hide()
	harbor.HOME = harbor.SHORE_HOME if data.get("shore_home",false) else harbor.OLD_HOME
	harbor.opening = data.get("opening",26.0)
	harbor.shot = false
	harbor.intro(0)
	harbor.update_pallet()
	harbor.upgrade = data.get("upgrade",0.0)
	home_rank = data.get("home",1)
	harbor.detail()
	kit.restore(data.get("kit",{}))
	forge.restore(data.get("forge",{}))
	player.tools = data.get("tools",false)
	player.tool_levels = data.get("tool_levels",{"axe":1,"pick":1}).duplicate()
	backpack = data.get("backpack",false)
	sack = backpack or data.get('sack',false)==true
	sewing = data.get("sewing",0.0)
	tutorial.restore(data.get("lessons",{}))
	tutorial.unpacked = data.get("tutorial_unpacked",false)==true
	player.get_node("Mechanic").backpack.visible = sack
	chest = data.get("chest",{}).duplicate()
	inv.carried = data.get("carried",{}).duplicate()
	inv.gathered = data.get("gathered",{&"wood":0,&"stone":0,&"fiber":0}).duplicate()
	pack = data.get("pack",{}).duplicate()
	supplies = data.get("supplies",{}).duplicate()
	if not supplies.is_empty():
		for key in P.ITEMS:
			if not supplies.has(key):
				supplies[key] = 0
	dirty = true
	for r in data.get("routes",[]):
		if r.from<0:
			fleet[r.kind]+=1
			continue
		add_route(r.kind,nodes[r.from],nodes[r.to],r.item,r)


func valid(data,nodes):
	if not tutorial.valid(data.get("lessons",{})) or not data.get("tutorial_unpacked",false) is bool:
		return false
	if not data.get("industry",0) is int or data.get("industry",0) not in [0,1,2,3]:
		return false
	if not data.get("energy",0) is int or data.get("energy",0) not in [0,1,2,3,4] or not data.get("hydro",false) is bool:
		return false
	if not energy.valid(data.get("research",{})):
		return false
	if not trade.valid(data.get("trade",{})):
		return false
	if not kit.valid(data.get("kit",{})) or not forge.valid(data.get("forge",{}),data.get("kit",{})):
		return false
	if data.is_empty():
		return true
	for timer in ["opening","upgrade"]:
		var seconds = data.get(timer,0.0)
		if not seconds is float or not is_finite(seconds) or seconds<0:
			return false
	if not data.get("supplies",{}) is Dictionary or not data.get("sack",false) is bool:
		return false
	for key in data.get("supplies",{}):
		if not P.ITEMS.has(key) or not data.supplies[key] is int or data.supplies[key]<0:
			return false
	if data.get("home",1) not in [1,2,3] or not data.get("pack",{}) is Dictionary:
		return false
	if not data.get("tools",false) is bool or not data.get("backpack",false) is bool:
		return false
	var time = data.get("sewing",0.0)
	if not time is float or not is_finite(time) or time<0 or time>10:
		return false
	for field in ["carried","gathered","chest"]:
		var values = data.get(field,{})
		if not values is Dictionary:
			return false
		for key in values:
			if not (P.ITEMS if field=="chest" else inv.MASS).has(key):
				return false
			if not (values[key] is int or (field=="carried" and values[key] is float)) or not is_finite(values[key]) or values[key]<0:
				return false
	if data.has("gathered") and not data.gathered.has_all(inv.MASS.keys()):
		return false
	for key in data.get("pack",{}):
		if not P.ITEMS.has(key) or not data.pack[key] is int or data.pack[key]<0:
			return false
	var tools_data = data.get("tool_levels",{"axe":1,"pick":1})
	if not tools_data is Dictionary or tools_data.size()!=2:
		return false
	for key in ["axe","pick"]:
		if not tools_data.get(key) is int or tools_data[key]<1 or tools_data[key]>3:
			return false
	if not data.get("islands") is int:
		return false
	if not data.has_all(["fleet","order","routes"]) or data.islands not in [0,1,2]:
		return false
	if not data.fleet is Array or data.fleet.size()!=3 or not data.routes is Array:
		return false
	for count in data.fleet:
		if not count is int or count<0:
			return false
	if not data.order is Dictionary:
		return false
	if not data.order.is_empty():
		if not data.order.has_all(["item","count","left"]) or not data.order.get("sale",false) is bool:
			return false
		var o = data.order
		if not o.count is int or o.count<1 or not o.get("small",false) is bool:
			return false
		var catalog = Trade.PRICES if o.get("sale",false) else Trade.SHIPMENTS
		if o.item not in catalog or (o.get("sale",false) and (not o.has("goods") or not o.get("small",false))):
			return false
		if o.has("goods"):
			if not o.goods is Dictionary or o.goods.is_empty() or not o.get("small") is bool:
				return false
			var total_count = 0
			for key in o.goods:
				if key not in catalog or not o.goods[key] is int or o.goods[key]<1 or (not o.get("sale",false) and o.goods[key]>100) or (key==&"spool" and not o.small):
					return false
				total_count += o.goods[key]
			if total_count!=o.count or not o.goods.has(o.item):
				return false
		elif o.count!=(1 if o.get("small",false) else Trade.SHIPMENTS[o.item][0]):
			return false
		for field in ["left","lift","depart"]:
			if o.has(field) and (not o[field] is float or not is_finite(o[field]) or o[field]<0):
				return false
		if not o.get("small",false) and not nodes.any(func(n): return n.type_id == Factory.Kind.PORT and land.region(n.position)==0):
			return false
	var reserved := {}
	for r in data.routes:
		if not r is Dictionary or not r.has_all(["kind","from","to","item","load","distance","points","returning"]):
			return false
		if not r.from is int or not r.to is int or not r.kind is int or not r.item is StringName:
			return false
		var offload = r.get("offload",0.0)
		if not offload is float or not is_finite(offload) or offload<0 or offload>3:
			return false
		if not r.distance is float or not is_finite(r.distance) or r.distance<0:
			return false
		if not r.points is PackedVector3Array or r.points.size()<2:
			return false
		for point in r.points:
			if not point.is_finite():
				return false
		if r.kind not in [0,1,2] or r.to<0 or r.to>=nodes.size() or r.from < -data.islands or r.from>=nodes.size() or r.from==r.to:
			return false
		if not nodes[r.to].processor or not nodes[r.to].processor.accepts(r.item):
			return false
		if r.from>=0 and (not nodes[r.from].processor or not P.ITEMS.has(r.item)):
			return false
		if r.kind==1 and r.from>=0 and (nodes[r.from].type_id!=Factory.Kind.PORT or nodes[r.to].type_id!=Factory.Kind.PORT or land.region(nodes[r.from].position)==land.region(nodes[r.to].position)):
			return false
		if r.from<0 and (r.kind==0 or REMOTE[-r.from-1]!=r.item):
			return false
		var back = r.get("back",&"")
		if back!=&"" and (r.kind!=1 or back==r.item or not P.ITEMS.has(back)):
			return false
		if not r.returning is bool or not r.load is int or (r.returning and r.load>0 and back==&""):
			return false
		if r.load<0 or r.load>[6,12,4][r.kind]:
			return false
		if r.load>0 and r.from>=0:
			var sender = nodes[r.to if r.returning else r.from]
			var key = back if r.returning else r.item
			if not reserved.has(sender):
				reserved[sender] = {}
			var used = reserved[sender].get(key,0)+r.load
			if used>sender.available(key):
				return false
			reserved[sender][key] = used
	return true

func bonus():
	inv.add(&"wood",100)
	inv.add(&"stone",100)
	inv.add(&"fiber",100)
	inv.add(&"credits",1000)
	grid.spools += 100
	for key in inv.COMPONENTS:
		inv.add(key,100)
	for key in P.ITEMS:
		supplies[key] = supplies.get(key,0)+100
	close()
	hud.notify_player("Тест   •   +100 ресурсов и 1000 $")


func computer():
	if not by_home():
		return
	energy.industry_menu(workbench)


func home_price():
	return {&"wood":6*home_rank,&"stone":4*home_rank,&"credits":20*home_rank}


func improve_home():
	if by_home() and home_rank<3 and harbor.upgrade==0 and inv.pay(home_price()):
		harbor.upgrade = 4.0
		workbench()


func by_home() -> bool:
	var gap = (player.position-harbor.HOME).abs()
	return harbor.opening>=harbor.EXIT_END and gap.y<2.8 and Vector2(maxf(0,gap.x-2.65),maxf(0,gap.z-1.5)).length()<=1.0


func workbench():
	if not by_home():
		return
	page("Дом механика")
	header_card(false)
	tutorial.focus_button = null
	var phase = tutorial.step()
	if phase==tutorial.Step.CHEST:
		tutorial.highlight(button("Заброшенный сундук",take_tools))
		return
	var early = tutorial.active()
	var recipe = tutorial.desired_action()
	var unload_first = phase==tutorial.Step.UNLOAD or tutorial.trade_lesson.needs_unload(self,recipe)
	var ready = recipe in forge.RECIPES and not unload_first and forge.blocked(recipe).is_empty()
	var show_bench = not early or phase in [tutorial.Step.BENCH,tutorial.Step.SEWING]
	var actions := HBoxContainer.new()
	column.add_child(actions)
	for entry in [["Ноутбук",computer],["Верстак",craft_menu]]:
		var tab = button(entry[0],entry[1])
		tab.self_modulate = Color.WHITE
		MenuArt.attach(tab,&"laptop" if entry[1]==computer else &"bench",34)
		tab.reparent(actions)
		if entry[1]==computer:
			tutorial.guide("research",tab)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Keep both column widths while an action is locked.
		if not show_bench or (entry[1]==computer and (early or not tutorial.laptop_visible())):
			tab.disabled = true
			tab.modulate.a = 0
			tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tab.focus_mode = Control.FOCUS_NONE
		if entry[1]==craft_menu and (phase==tutorial.Step.BENCH or tutorial.action in ["pick","axe","wood_cart"] or ready and recipe in forge.built):
			tab.set_meta("right_arrow",true)
			tutorial.highlight(tab)
	actions.visible = show_bench
	if not early and not forge.title().is_empty():
		var station = button(forge.title(),forge.menu)
		MenuArt.attach(station,&"kiln" if forge.built.kiln else &"furnace")
		if ready and recipe in ["coal","ingot"]:
			tutorial.highlight(station)
	if not early and home_rank<3:
		var price = home_price()
		var upgrade = button("Улучшить",improve_home,harbor.upgrade>0 or not inv.can_pay(price))
		var card = column.get_child(0)
		upgrade.reparent(card,false)
		upgrade.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		upgrade.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		upgrade.offset_left = -181
		upgrade.offset_right = -17
		upgrade.offset_top = -24
		upgrade.offset_bottom = 24
		upgrade.mouse_filter = Control.MOUSE_FILTER_STOP
		upgrade.tooltip_text = "Улучшить дом   •   %d дерева + %d камня + %d $" % [price.wood,price.stone,price.credits]
		upgrade.icon = MenuArt.art(&"level_home")
		upgrade.add_theme_constant_override("icon_max_width",36)
		upgrade.add_theme_constant_override("h_separation",10)
	if not early:
		MenuArt.attach(button("Комплектующие",component_stock.bind(workbench)),&"fasteners",32)
	if not early and (not kit.owned or not player.tools):
		button("Осмотреть заброшенный сундук",take_tools)
	note("Ящик у дома",19)
	if burden()>0:
		note("Дерево %s    Камень %s    Волокна %s" % [hud.number(inv.carried.get(&"wood",0)),hud.number(inv.carried.get(&"stone",0)),hud.number(inv.carried.get(&"fiber",0))])
	var unload_all = button("Разгрузить всё",unload,burden()==0 and not (kit.near_cart() and kit.mass()>0))
	if not unload_all.disabled and (early or unload_first or tutorial.action=="unload"):
		tutorial.highlight(unload_all)
	if early:
		return
	for key in inv.MASS.keys()+chest.keys():
		if stored_units(key)>0:
			chest_row(key)


var quantities := {}
const ResourceSymbol = preload("res://game/ui/icons.gd")


func stored_units(key):
	if key in inv.MASS:
		return maxi(0,floori(inv.counts[key]-inv.carried.get(key,0)))
	return chest.get(key,0)


func fits_units(key,to_cart):
	var space = kit.capacity()-kit.mass() if to_cart else carry_limit()-burden()
	return clampi(floori((space+0.0001)/kit.weight(key)),0,stored_units(key))


func resource_icon(key):
	if key in inv.COMPONENTS:
		return PartIcons.icon(key)
	if key not in inv.MASS:
		var art = MenuArt.art(key)
		if art:
			var view := TextureRect.new()
			view.texture = art
			view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			view.custom_minimum_size = Vector2(36,40)
			view.mouse_filter = Control.MOUSE_FILTER_IGNORE
			return view
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(36,40)
	frame.add_child(ResourceSymbol.new(key,Vector2(18,20)))
	return frame


func chest_row(key):
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",4)
	column.add_child(line)
	line.add_child(resource_icon(key))
	var title := Label.new()
	title.text = "%s\n%d шт." % [hud.NAMES.get(key,P.ITEMS.get(key,"")),stored_units(key)]
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.add_theme_font_size_override("font_size",15)
	title.add_theme_color_override("font_color",WorkshopArt.BODY)
	line.add_child(title)
	var nearby = kit.near_cart()
	var limit = maxi(fits_units(key,false),fits_units(key,true) if nearby else 0)
	var picker := LineEdit.new()
	picker.custom_minimum_size.x = 68
	picker.alignment = HORIZONTAL_ALIGNMENT_CENTER
	picker.select_all_on_focus = true
	picker.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	picker.add_theme_stylebox_override("normal",WorkshopArt.surface("10252b","2a4650",10))
	var minus = button("−",func(): picker.text_changed.emit(str(quantities[key]-1)))
	minus.reparent(line)
	minus.custom_minimum_size.x = 34
	line.add_child(picker)
	var plus = button("+",func(): picker.text_changed.emit(str(quantities[key]+1)))
	plus.reparent(line)
	plus.custom_minimum_size.x = 34
	var all_units = button("",func(): picker.text_changed.emit(str(limit)),limit==0)
	var hands = button("",move_home.bind(key,false))
	for action in [all_units,hands]:
		action.reparent(line)
		action.custom_minimum_size.x = 44
		action.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		action.icon = MenuArt.art(&"take_all" if action==all_units else &"take_hands")
		action.add_theme_constant_override("icon_max_width",28)
		action.tooltip_text = "Взять всё" if action==all_units else "В руки"
	var cart_action = null
	if nearby:
		cart_action = button("",move_home.bind(key,true))
		cart_action.tooltip_text = "В тачку"
		cart_action.icon = MenuArt.art(&"cart")
		cart_action.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cart_action.add_theme_constant_override("icon_max_width",28)
		cart_action.reparent(line)
		cart_action.custom_minimum_size.x = 44
	var hand_limit = fits_units(key,false)
	var cart_limit = fits_units(key,true) if nearby else 0
	var update = func(value):
		var n = clampi(int(value),mini(1,limit),limit)
		quantities[key] = n
		minus.disabled = n<=1
		plus.disabled = n>=limit
		hands.disabled = n<=0 or n>hand_limit
		if cart_action:
			cart_action.disabled = n<=0 or n>cart_limit
		var caret = picker.caret_column
		if picker.text!=str(n):
			picker.text = str(n)
			picker.caret_column = caret
	picker.text_changed.connect(func(value):
		if value.is_empty():
			update.call(1)
			picker.select_all()
		else:
			update.call(value))
	picker.focus_exited.connect(func(): update.call(picker.text))
	picker.text_submitted.connect(func(value): update.call(value))
	update.call(quantities.get(key,1))
	if key==&"ingot":
		tutorial.guide("withdraw",hands)


func move_home(key,to_cart):
	if not by_home() or (to_cart and not kit.near_cart()):
		return
	var n = quantities.get(key,1)
	if n<=0 or n>fits_units(key,to_cart):
		workbench()
		return
	if key in inv.MASS:
		if to_cart:
			inv.counts[key] -= n
			inv.changed.emit(key,inv.counts[key],-n)
		else:
			inv.carried[key] = inv.carried.get(key,0)+n
	else:
		chest[key] -= n
		if not to_cart:
			pack[key] = pack.get(key,0)+n
	if to_cart:
		kit.cargo[key] = kit.cargo.get(key,0)+n
		kit.refresh()
	quantities.erase(key)
	var offset = scroll.scroll_vertical
	workbench()
	scroll.set_deferred("scroll_vertical",offset)


func craft_menu():
	if not by_home():
		return
	if tutorial.active() and sewing==0 and tutorial.step()!=tutorial.Step.BENCH:
		workbench()
		return
	page("Верстак")
	tutorial.focus_button = null
	column.get_child(0).set_meta("workbench_view",true)
	if sewing>0:
		note("Пошив   •   %d с" % ceili(sewing))
		column.get_child(-1).set_meta("craft_timer","bag")
	elif not backpack:
		MenuArt.attach(button("%s   •   15 волокон и 2 дерева" % ("Улучшить до рюкзака" if sack else "Создать мешок"),sew,not inv.can_pay(BAG_COST)),&"bag",34)
	if tutorial.active():
		if sewing<=0:
			var bag = column.get_child(-1)
			bag.set_meta("right_arrow",true)
			tutorial.highlight(bag)
		return_button(workbench)
		return
	if player.tools and kit.owned:
		forge.tool_card("axe","Топор")
		forge.tool_card("pick","Кирка")
	forge.construction()
	kit.workbench()
	if not kit.metal and kit.making<=0:
		forge.recipes(["bench"])
	return_button(workbench)


func take_tools():
	if by_home() and (not kit.owned or not player.tools):
		kit.owned = true
		player.tools = true
		close()
		var receipt := AcceptDialog.new()
		tutorial.popup = receipt
		receipt.title = "Заброшенный сундук"
		var loot := VBoxContainer.new()
		receipt.add_child(loot)
		for entry in [[null,"Вы получили:"],[&"axe","Топор"],[&"pick","Кирку"],[&"hammer","Молоток"],[&"dynamo","Динамо-машину"]]:
			var row := HBoxContainer.new()
			loot.add_child(row)
			if entry[0]!=null:
				var picture := TextureRect.new()
				picture.texture = MenuArt.art(entry[0])
				picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				picture.custom_minimum_size = Vector2(36,36)
				row.add_child(picture)
			var label := Label.new()
			label.text = entry[1]
			row.add_child(label)
		receipt.ok_button_text = "Понятно"
		receipt.add_theme_stylebox_override("panel",WorkshopArt.window(18))
		hud.style_button(receipt.get_ok_button())
		receipt.get_ok_button().focus_mode = Control.FOCUS_ALL
		receipt.get_ok_button().custom_minimum_size = Vector2(150,40)
		receipt.confirmed.connect(receipt.queue_free)
		receipt.canceled.connect(receipt.queue_free)
		add_child(receipt)
		receipt.popup_centered(Vector2i(340,270))


func sew():
	if tutorial.active() and tutorial.step()!=tutorial.Step.BENCH:
		return
	if by_home() and not backpack and sewing==0 and inv.pay(BAG_COST):
		sewing = 10.0
		close()
		hud.notify_player("Рюкзак   •   10 с" if sack else "Мешок   •   10 с")


func deposit_home(key,n):
	if key==&"timber":
		inv.add(&"wood",2*n)
	else:
		chest[key] = chest.get(key,0)+n


func unload():
	if not by_home():
		return
	kit.unload()
	inv.carried.clear()
	for key in pack:
		deposit_home(key,pack[key])
	pack.clear()
	var reveal_step = (tutorial.active() and inv.can_pay(BAG_COST)) or not tutorial.desired_action().is_empty()
	tutorial.unpacked = true
	tutorial.refresh = 0
	workbench()
	if reveal_step and is_instance_valid(tutorial.focus_button):
		tutorial.reveal(tutorial.focus_button)


func take_basic(key):
	quantities[key] = fits_units(key,false)
	move_home(key,false)


func withdraw(key):
	quantities[key] = 1
	move_home(key,false)


func carry_limit():
	return (45 if backpack else (30 if sack else 15))+5*(home_rank-1)


func weight(key):
	if key in inv.COMPONENTS:
		return 1
	return {&"ore":6,&"copper_ore":6,&"ingot":5,&"copper":5,&"wire":2,&"coil":4,&"gear":4,&"sand":3,&"glass":12,&"wheel":10,&"motor":25,&"car":1000,&"chassis":250,&"coal":1,&"part":2,&"magnet":1,&"rubber":2,&"bearing":2,&"electronics":1,&"fuel":5,&"timber":4,&"fe_dust":3,&"cu_dust":3}[key]


func burden():
	var mass: float = inv.mass()
	for key in pack:
		mass += pack[key]*weight(key)
	return snappedf(mass,0.1)


var last_cargo = []


func nearby_port():
	var dock = port(land.region(player.position))
	if dock and (dock.position.distance_to(player.position)<=6 or (dock==port() and trade.near())):
		return dock
	return null


func cargo_state(dock):
	var state = [dock]
	if dock:
		if dock==port() and not order.get("small",false):
			state.append(order_status() if not order.is_empty() else "")
		state.append(dock.processor.total())
		for key in P.ITEMS:
			state.append(dock.available(key))
	return state


func collect_components(site,key):
	var n = site.available(key)
	if n>0:
		site.processor.stock[key] -= n
		inv.add(key,n)


func collect_port(dock):
	if not is_instance_valid(dock) or nearby_port()!=dock:
		return
	for key in P.ITEMS:
		if key in inv.COMPONENTS:
			collect_components(dock,key)
			continue
		var count = mini(dock.available(key),floori((carry_limit()-burden()+0.0001)/weight(key)))
		if count>0:
			dock.processor.stock[key] -= count
			pack[key] = pack.get(key,0)+count
	manual()


func component_button(key,quantity,action,locked=false):
	var b = button("На стройку   •   %s ×%d" % [inv.title(key),quantity],action,locked)
	b.icon = PartIcons.texture(key)
	b.add_theme_constant_override("icon_max_width",32)


func component_stock(back=Callable()):
	page("Комплектующие")
	for key in inv.COMPONENTS:
		var row = HBoxContainer.new()
		column.add_child(row)
		row.add_child(PartIcons.icon(key))
		note("%s   •   %s" % [inv.title(key),hud.number(inv.counts[key])])
		column.get_child(-1).reparent(row)
		row.get_child(1).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return_button(back if back.is_valid() else manual)


func manual():
	if hud.menu.visible:
		builder.toggle_menu()
	var dock = nearby_port()
	last_cargo = cargo_state(dock)
	page("%s   •   %s / %d кг" % ["Порт" if dock else "Груз",hud.number(burden()),carry_limit()])
	column.get_child(0).set_meta("cargo_view",true)
	if dock:
		note("Склад   •   %d / %d" % [dock.processor.total(),dock.processor.capacity])
		if dock==port() and not order.is_empty() and not order.get("small",false):
			note("Груз доступен" if order.has("depart") else order_status(),18)
		var fits = P.ITEMS.keys().any(func(k): return dock.available(k)>0 and (k in inv.COMPONENTS or burden()+weight(k)<=carry_limit()))
		button("Взять всё, что помещается",collect_port.bind(dock),not fits)
		if dock.processor.total()==0:
			note("Склад пуст")
	note("Дерево %s   •   Камень %s   •   Волокна %s" % [hud.number(inv.carried.get(&"wood",0)),hud.number(inv.carried.get(&"stone",0)),hud.number(inv.carried.get(&"fiber",0))])
	button("Комплектующие для строительства",component_stock)
	if by_home():
		button("Дом и ящик",workbench)
	var near = dock
	var best := 6.0
	for site in sites():
		if dock or site.work or not site.processor or site.processor.relay:
			continue
		var distance = site.position.distance_to($"../Player".position)
		if distance<best:
			best = distance
			near = site
	if near and not dock:
		note("Рядом   •   "+place_name(near))
	elif not near:
		note("Подойдите к порту, складу или станку на 6 м")
	kit.cargo_menu(near)
	for key in P.ITEMS:
		if near and (near.processor.output.is_empty() or near.processor.output==key) and near.available(key)>0:
			if key in inv.COMPONENTS:
				component_button(key,near.available(key),transfer.bind(near,key,true))
			else:
				var move = button("Взять   •   %s   ×%d   •   %d кг/шт." % [P.ITEMS[key],near.available(key),weight(key)],transfer.bind(near,key,true),burden()+weight(key)>carry_limit())
				if near==tutorial.destination and key==tutorial.power_lesson.item:
					tutorial.guide("take",move)
		if pack.get(key,0)>0:
			var move = button("Отдать   •   %s   ×%d" % [P.ITEMS[key],pack[key]],transfer.bind(near,key,false),not near or not near.processor.room(key))
			if near==tutorial.destination and key==tutorial.power_lesson.item:
				tutorial.guide("give",move)
	if not supplies.is_empty() and not dock:
		note("Тестовые запасы   •   передать в ближайшее здание")
		for key in P.ITEMS:
			if near and near.processor.accepts(key):
				button("%s ×%d   •   положить до 10" % [P.ITEMS[key],supplies[key]],stock_test.bind(near,key))


func stock_test(site,key):
	for i in 10:
		if supplies[key]>0 and site.processor.room(key):
			supplies[key]-=1
			site.processor.stock[key]+=1
	manual()


func transfer(site,key,taking):
	if not is_instance_valid(site) or (site.position.distance_to($"../Player".position)>6 and nearby_port()!=site):
		return
	if taking and key in inv.COMPONENTS:
		collect_components(site,key)
	elif taking and site.available(key)>0 and burden()+weight(key)<=carry_limit():
		site.processor.stock[key]-=1
		if site.type_id in [Factory.Kind.ORE_KILN,Factory.Kind.CU_ORE_KILN] and key==site.processor.output and tutorial.action=="take" and tutorial.destination==site:
			tutorial.power_lesson.collected = true
		pack[key]=pack.get(key,0)+1
	elif not taking and pack.get(key,0)>0 and site.processor.room(key):
		site.processor.stock[key]+=1
		pack[key]-=1
	manual()


var ferry: Node3D
var passage := PackedVector3Array()


func at_quay(id):
	return player.position.distance_to(land.QUAYS[id])<=8.0


func travel_to(id):
	var origin = land.region(player.position)
	if ferry or kit.pushing or id==origin or id<0 or id>islands.size() or not at_quay(origin):
		return
	close()
	player.cancel_work()
	player.velocity = Vector3.ZERO
	harbor.reset_view()
	ferry = Fleet.model(1)
	add_child(ferry)
	var start = land.QUAYS[origin]+Vector3(22 if origin==0 else -22,-1.8,5)
	var end = land.QUAYS[id]+Vector3(22 if id==0 else -22,-1.8,5)
	ferry.position = start
	passage = PackedVector3Array([start+Vector3.UP*2,Vector3(224,2.2,start.z),Vector3(224,2.2,end.z),end+Vector3.UP*2,land.QUAYS[id]+Vector3(0,0.2,6)])


func advance_ferry(delta):
	var goal = passage[0]
	var aboard = passage.size() in [2,3,4]
	var direction = player.position.direction_to(goal)
	var speed = 10.0 if aboard else 5.0
	player.position = player.position.move_toward(goal,speed*delta)
	if aboard:
		ferry.position = player.position-Vector3.UP*2
		ferry.rotation.y = atan2(-direction.z,direction.x)
	player.get_node("Mechanic").walk(Vector3.ZERO if aboard else direction*speed,delta,0,0)
	if player.position==goal:
		passage.remove_at(0)
		if passage.is_empty():
			ferry.queue_free()
			ferry = null


func sea_routes():
	page("Корабль   •   Порт отправления")
	for i in islands.size()+1:
		button(island_name(i),sea_target.bind(i),not port(i) or fleet[1]<1)
	note("Для рейса нужны два готовых порта и свободный корабль.")
	button("Транспорт",garage)


func island_name(id):
	return "Главный остров" if id==0 else TITLES[id-1]


func sea_target(i):
	page(island_name(i)+"   →   Куда везти?")
	for j in islands.size()+1:
		if i!=j:
			button(island_name(j),sea_cargo.bind(i,j),not port(j))


func sea_cargo(i,j):
	page(island_name(i)+"   →   "+island_name(j))
	for key in P.ITEMS:
		button("%s   •   Доступно %d" % [P.ITEMS[key],port(i).available(key)],sea_return.bind(i,j,key))


func sea_return(i,j,key):
	page("Обратный рейс   •   " + island_name(j))
	note("Туда   •   %s   ×12 максимум" % P.ITEMS[key])
	button("Возвращаться порожняком",launch.bind(i,j,key))
	for other in P.ITEMS:
		if other!=key:
			button("%s   •   Доступно %d" % [P.ITEMS[other],port(j).available(other)],launch.bind(i,j,key,other))


func launch(i,j,key,back=&""):
	if port(i) and port(j) and i!=j and fleet[1]>0:
		if not add_route(1,port(i),port(j),key,{},back):
			return
		close()
		hud.notify_player("Морской маршрут запущен")


