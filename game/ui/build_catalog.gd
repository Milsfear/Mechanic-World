extends Control

const PartIcons = preload("res://game/ui/component_icons.gd")

const Factory = preload("res://game/building/factory.gd")
const K = Factory.Kind
const C = Factory.CATALOG
const TABS = ["Все","Энергия","Добыча","Переработка","Производство","Логистика","Хранение"]
const GROUPS = [[],[K.DYNAMO,K.WATER,K.GENERATOR,K.SOLAR,K.WIND,K.COAL_POWER,K.STATION,K.POLE],[K.DRILL,K.SAW,K.SAND,K.MINE,K.COPPER_MINE],
	[K.GLASS,K.RUBBER,K.CHARCOAL,K.ORE_KILN,K.CU_ORE_KILN,K.CRUSHER,K.COPPER_CRUSHER,K.KILN,K.COPPER_KILN,K.SMELTER,K.COPPER_FURNACE,K.DRAWBENCH,K.WINDER],
	[K.PRESS,K.FRAME,K.MOTOR,K.WHEEL,K.AUTO],[K.BELT,K.CORNER,K.PORT],[K.SILO,K.STORE,K.DEPOT]]
const ORDER = [K.DYNAMO,K.WATER,K.GENERATOR,K.SOLAR,K.WIND,K.COAL_POWER,K.STATION,K.POLE,K.DRILL,K.SAW,K.ORE_KILN,K.CU_ORE_KILN,K.CRUSHER,K.COPPER_CRUSHER,K.KILN,K.COPPER_KILN,K.MINE,K.COPPER_MINE,K.SILO,K.SMELTER,
	K.COPPER_FURNACE,K.DRAWBENCH,K.WINDER,K.PRESS,K.FRAME,K.MOTOR,
	K.SAND,K.GLASS,K.RUBBER,K.WHEEL,K.AUTO,K.BELT,K.CORNER,K.PORT,K.STORE,K.DEPOT]
const SKILLS = ["","Волочение","Обмотка","Машиностроение"]
const DESCRIPTIONS = {
	K.DRILL:"Ставьте на руду. Подавайте её в рудную печь Fe или Cu через H либо лентой.",
	K.SAW:"Поставьте у деревьев и подключите 3 кВт. Радиус 10 м. Заберите брёвна через H и разгрузите у дома. 1 бревно = 2 дерева.",
	K.ORE_KILN:"2 железной руды → 1 железный слиток за 12 с. Подайте руду от бура через H или лентой.",
	K.CU_ORE_KILN:"2 медной руды → 1 медный слиток за 12 с. Подайте руду от бура через H или лентой.",
	K.CRUSHER:"Дробит железную руду. Передайте концентрат в электропечь Fe.",
	K.COPPER_CRUSHER:"Дробит медную руду. Передайте концентрат в электропечь Cu.",
	K.KILN:"Плавит железный концентрат в слитки без угля.",
	K.COPPER_KILN:"Плавит медный концентрат в слитки без угля.",
	K.DYNAMO:"Удерживайте E рядом с машиной. Через G подключите бур напрямую.",
	K.GENERATOR:"Загрузите уголь или топливо через H или ленту. Расход только под нагрузкой.",
	K.SOLAR:"Постоянно даёт 30 кВт без топлива.",
	K.CHARCOAL:"Из двух единиц дерева делает один уголь за 12 с.",
	K.COAL_POWER:"75 кВт под нагрузкой. Один уголь на 60 секунд работы.",
	K.WIND:"Постоянно даёт 50 кВт без топлива.",
	K.WATER:"Ставится поперёк ручья. Даёт постоянный ток. Улучшайте до малой и промышленной ГЭС.",
	K.STATION:"Питает здания через опоры. Соедините станцию с опорой проводом [G].",
	K.POLE:"Передаёт энергию на здания в радиусе 10 м. До соседней опоры — 14 м.",
	K.MINE:"Добывает железную руду. Установите шахту на красно-бурой жиле.",
	K.COPPER_MINE:"Добывает медную руду. Установите шахту на бирюзовой жиле.",
	K.SMELTER:"Выплавляет железные слитки для станков и цеха шасси.",
	K.COPPER_FURNACE:"Выплавляет медные слитки для волочильного стана.",
	K.DRAWBENCH:"Вытягивает из меди проволоку для катушек и электросети.",
	K.WINDER:"Наматывает проволоку на катушки для моторов и вертолётов.",
	K.PRESS:"Изготавливает шестерни для моторов и грузовиков.",
	K.FRAME:"Собирает основу автомобиля из железных слитков.",
	K.MOTOR:"Собирает моторы. Подведите шестерни и катушки по разным лентам.",
	K.SAND:"Ставьте на светлой полосе песка у моря. Песок можно отправить в печь грузовиком.",
	K.GLASS:"Из трёх единиц песка делает лобовое стекло для автозавода.",
	K.RUBBER:"Извлекает смолу из бревна и перерабатывает её в резину для шин. Подключите электропилу.",
	K.WHEEL:"Формует шину из резины и ставит её на железный диск. На одну машину нужно 4 колеса.",
	K.AUTO:"Шасси, мотор, 4 колеса и лобовое стекло. Подведите четыре ленты или доставьте детали транспортом.",
	K.BELT:"1 кВт от опоры в радиусе середины ленты. Выберите источник и получателя.",
	K.CORNER:"Меняет направление ленты. Входящая лента определяет вид груза.",
	K.PORT:"Принимает корабли и заказы лавки. Установите у начала пирса.",
	K.SILO:"Хранит железную и медную руду между шахтами и печами.",
	K.STORE:"Принимает сырьё и готовую продукцию. Для отгрузки выберите товар.",
	K.DEPOT:"Хранит крупные партии сырья, деталей и готовой продукции."
}
const WHITE = Color("f2f8fa")
const MUTED = Color("acc7d0")
const CASH = preload("res://game/ui/workshop_art.gd").MONEY
const LIME = Color("ade36d")
const GOLD = Color("ffd069")
const RED = Color("ff947c")
const DARK = Color("0d1b20")
const CYAN = Color("8bddff")
const CELL = Vector2(144,178)
var page := Control.new()
var cards := {}
var tabs := []
var art := {}
var selected := K.GENERATOR
var filter_index := 0
var unlocked := 0
var close_button: Button
var build: Button
var stock
var grid
var hud
var bold := FontVariation.new()
signal place(kind: int)
signal dismissed


func setup(owner_hud, inventory, network):
	hud = owner_hud
	stock = inventory
	grid = network
	process_mode = PROCESS_MODE_ALWAYS
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(page)
	page.size = Vector2(1280,720)
	page.draw.connect(paint)
	bold.base_font = get_theme_default_font()
	bold.variation_embolden = 0.65
	var x := 22.0
	for i in TABS.size():
		var w := ceilf(bold.get_string_size(TABS[i],0,-1,15).x)+30
		var tab := button(Vector2(x,17),Vector2(w,36),browse.bind(i))
		tabs.append(tab)
		x += w+5
	close_button = button(Vector2(1220,14),Vector2(40,40),dismissed.emit)
	for k in ORDER:
		if k==K.DYNAMO:
			art[k] = null
		elif k in [K.SAND,K.GLASS,K.RUBBER,K.WHEEL,K.COAL_POWER,K.CHARCOAL,K.ORE_KILN,K.CU_ORE_KILN]:
			art[k] = preload("res://game/ui/menu_art.gd").art(k)
		else:
			art[k] = load("res://assets/building_icons/"+K.keys()[k].to_lower()+".png")
		cards[k] = button(Vector2.ZERO,CELL,inspect.bind(k))
	build = button(Vector2(1011,653),Vector2(234,46),confirm)
	stock.changed.connect(func(_kind,_amount,_delta): page.queue_redraw())
	browse(0)
	page.hide()
	hide()


func button(at:Vector2,extent:Vector2,callback:Callable) -> Button:
	var b := Button.new()
	page.add_child(b)
	b.position = at
	b.size = extent
	b.focus_mode = FOCUS_NONE
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.flat = true
	for state in ["normal","pressed","hover","focus"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	b.mouse_entered.connect(page.queue_redraw)
	b.mouse_exited.connect(page.queue_redraw)
	b.pressed.connect(hud.sound.cue.bind(&"click"))
	b.pressed.connect(callback)
	return b


func open():
	move_to_front()
	show()
	page.show()
	browse(filter_index)


func leave():
	page.hide()
	hide()


func _input(event):
	if not page.visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_B:
		dismissed.emit()
	elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		confirm()
	elif event.physical_keycode>=KEY_1 and event.physical_keycode<=KEY_9:
		var kind = event.physical_keycode-KEY_1
		browse(0)
		inspect(kind)
		if not locked(kind):
			place.emit(kind)
	else:
		return
	get_viewport().set_input_as_handled()


func locked(kind) -> bool:
	return C[kind].get("unlock",0)>unlocked or not grid.get_node("../Transport").energy.known(kind)


func browse(i):
	filter_index = i
	var n := 0
	for kind in ORDER:
		var b = cards[kind]
		b.visible = (i==0 or kind in GROUPS[i]) and (kind!=K.DYNAMO or not locked(kind))
		if b.visible:
			b.size = Vector2(109,111) if i==0 else CELL
			var cols = 8 if i==0 else 6
			b.position = Vector2(20+(115 if i==0 else 153)*(n%cols),70+(116 if i==0 else 187)*floori(float(n)/cols))
			n += 1
	if not cards[selected].visible:
		selected = K.WATER if i in [0,1] else GROUPS[i][0]
	page.queue_redraw()


func inspect(kind):
	selected = kind
	page.queue_redraw()


func confirm():
	if not locked(selected) and stock.can_pay(C[selected].cost):
		place.emit(selected)


func power(k):
	if k==K.POLE:
		return "до %d кВт" % Factory.POLE_KW[0]
	return "%+d кВт" % C[k].kw if C[k].kw else "Без питания"


func power_color(k):
	if k==K.POLE:
		return CYAN
	return (LIME if C[k].kw>0 else RED) if C[k].kw else MUTED


func panel(rect:Rect2,color:Color,radius:int,outline=Color.TRANSPARENT):
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	if outline.a>0:
		style.set_border_width_all(1)
		style.border_color = outline
	page.draw_style_box(style,rect)


func text(value:String,at:Vector2,width:float,px:int,color=WHITE,strong=false,align=HORIZONTAL_ALIGNMENT_CENTER):
	var font = bold if strong else get_theme_default_font()
	while px>11 and font.get_string_size(value,0,-1,px).x>width:
		px -= 1
	page.draw_string(font,at+Vector2(0,px),value,align,width,px,color)


func symbol(kind:String,at:Vector2,scale_factor:float):
	page.draw_set_transform(at,0,Vector2.ONE*scale_factor)
	match kind:
		"fiber":
			for i in [-1,0,1]:
				page.draw_line(Vector2(0,11),Vector2(i*8,-9),Color("94cd54"),3,true)
				page.draw_circle(Vector2(i*8,-9),3,Color("d5ed86"))
			page.draw_line(Vector2(-5,5),Vector2(5,5),GOLD,3,true)
		"wood":
			for p in [Vector2(-4,2),Vector2(3,5),Vector2(0,-3)]:
				var end = p+Vector2(6,3)
				page.draw_line(p-Vector2(6,3),end,Color("885534"),6,true)
				page.draw_line(p-Vector2(6,5),end-Vector2(0,2),Color("cc9450"),1.5,true)
				page.draw_circle(end,3,Color("68452f"))
				page.draw_circle(end,2,Color("efbb77"))
		"stone":
			for p in [Vector2(0,-4),Vector2(-5,3),Vector2(5,4)]:
				page.draw_colored_polygon([p+Vector2(-6,2),p+Vector2(-3,-5),p+Vector2(4,-4),p+Vector2(7,3),p+Vector2(0,5)],Color("778899"))
				page.draw_colored_polygon([p+Vector2(-6,2),p+Vector2(-3,-5),p+Vector2(4,-4),p],Color("c4d2d7"))
		"energy":
			page.draw_colored_polygon([Vector2(1,-12),Vector2(8,-12),Vector2(2,-1),Vector2(7,-1),Vector2(-5,13),Vector2(-2,2),Vector2(-8,2)],GOLD)
	page.draw_set_transform(Vector2.ZERO)


func preview(k,at:Vector2,factor:float):
	page.draw_set_transform(at,0,Vector2.ONE*factor)
	var w := 34 if k==K.POLE else 55
	var y := 27
	var diamond := PackedVector2Array([Vector2(-w,y-7),Vector2(-10,y-27),Vector2(w,y-7),Vector2(10,y+16)])
	for i in [3,2]:
		var a := diamond[i]
		var b := diamond[(i+1)%4]
		var depth := Vector2(0,7)
		page.draw_colored_polygon([a,b,b+depth,a+depth],Color("694d31") if i==3 else Color("4c3824"))
		page.draw_colored_polygon([a,b,b+depth*0.55,a+depth*0.55],Color("517938") if i==3 else Color("395732"))
	page.draw_colored_polygon(diamond,Color("659346"))
	for side in [-1,1]:
		var p := Vector2(side*(w-7),y-6)
		page.draw_colored_polygon([p+Vector2(-4,0),p+Vector2(0,-14),p+Vector2(4,0)],Color("44773f"))
		page.draw_colored_polygon([p+Vector2(-4,0),p+Vector2(0,-14),p],Color("83b859"))
	var size_px := 126.0
	var bottom := 120
	if k==K.WIND:
		bottom = 144
		size_px = 104
	elif k==K.BELT:
		bottom = 97
		size_px = 154
	elif k in [K.MINE,K.COPPER_MINE,K.POLE,K.SILO]:
		size_px = 118
	if k==K.DYNAMO:
		preload("res://game/ui/workshop_art.gd").machine(page,at+Vector2(0,3)*factor,0.72*factor)
		page.draw_set_transform(Vector2.ZERO)
		return
	page.draw_texture_rect(art[k],Rect2(-size_px/2,36-size_px*bottom/144.0,size_px,size_px),false)
	page.draw_set_transform(Vector2.ZERO)

func paint():
	page.draw_rect(Rect2(0,0,1280,720),Color("0c191e"))
	page.draw_polygon([Vector2.ZERO,Vector2(1280,0),Vector2(1280,720),Vector2(0,720)],
		[Color("183640"),Color("0e1e24"),Color("0b161a"),Color("0f2026")])
	for i in tabs.size():
		var tab = tabs[i]
		var active = i==filter_index
		if active or tab.is_hovered():
			panel(tab.get_rect(),LIME if active else Color("23434e"),18)
		text(TABS[i],tab.position+Vector2(0,7),tab.size.x,15,DARK if active else WHITE,true)
	panel(Rect2(1220,14,40,40),Color("28434e") if close_button.is_hovered() else Color("1a2a30"),20,Color("365763"))
	for side in [-1,1]:
		page.draw_line(Vector2(1233,34-7*side),Vector2(1247,34+7*side),WHITE,2,true)
	for k in ORDER:
		if cards[k].visible:
			paint_card(k)
	paint_details()
	paint_footer()


func paint_card(k):
	var b = cards[k]
	var at: Vector2 = b.position
	var active = k==selected
	var color := Color("244540") if active else Color("1a3039").lerp(Color("16272d"),at.y/540)
	panel(b.get_rect(),color.lightened(0.06) if b.is_hovered() else color,13,Color("75b6b4") if active else Color.TRANSPARENT)
	var dy := 65 if filter_index==0 else 0
	preview(k,at+Vector2(b.size.x/2,41 if dy else 73),0.51 if dy else 0.94)
	var badge = power(k)
	var width = bold.get_string_size(badge,0,-1,11).x+14
	panel(Rect2(at+Vector2(7,7),Vector2(width,19)),Color("0b1c21"),10)
	text(badge,at+Vector2(7,9),width,11,power_color(k),true)
	if locked(k):
		var p := at+Vector2(b.size.x-14,16)
		page.draw_arc(p,4,PI,TAU,12,GOLD,2,true)
		panel(Rect2(p-Vector2(6,0),Vector2(12,9)),GOLD,2)
	text(C[k].title,at+Vector2(4,125-dy),b.size.x-8,12 if dy else 14,WHITE,true)
	var items := 0
	for key in C[k].cost:
		if key!=&"credits":
			items += C[k].cost[key]
	text(("Детали ×%d" % items if items else "Сундук") if k!=K.WATER else "Сырьё",at+Vector2(3,147-dy),58,12,MUTED,true)
	text("%d $" % C[k].cost.credits,at+Vector2(61 if dy else 73,147-dy),46,13,CASH,true)


func paint_details():
	var spec = C[selected]
	panel(Rect2(954,70,306,552),Color("17272d"),17,Color("34505b"))
	panel(Rect2(970,86,274,165),Color("10232a"),14)
	preview(selected,Vector2(1107,166),1.45)
	for i in range(1,GROUPS.size()):
		if selected in GROUPS[i]:
			text(TABS[i].to_upper(),Vector2(971,262),270,13,GOLD,true,HORIZONTAL_ALIGNMENT_LEFT)
	text(spec.title,Vector2(970,284),274,25,WHITE,true,HORIZONTAL_ALIGNMENT_LEFT)
	page.draw_multiline_string(get_theme_default_font(),Vector2(971,343),DESCRIPTIONS[selected],HORIZONTAL_ALIGNMENT_LEFT,270,15,3,MUTED)
	var y = 394
	for key in spec.cost:
		if key==&"credits":
			continue
		var amount = stock.counts[key]
		var need = spec.cost[key]
		panel(Rect2(970,y,274,24),Color("0f1d22"),6)
		if key in stock.COMPONENTS:
			page.draw_texture_rect(PartIcons.texture(key),Rect2(975,y+1,22,22),false)
		else:
			symbol(key,Vector2(986,y+12),0.85)
		text(stock.title(key),Vector2(1004,y+3),158,14,WHITE,true,HORIZONTAL_ALIGNMENT_LEFT)
		text("%s / %d" % [hud.number(amount),need],Vector2(1164,y+3),74,14,LIME if amount>=need else RED,true)
		y += 27
	var stats = {
		K.GENERATOR:"Уголь 60 с   •   Топливо 180 с",
		K.SOLAR:"Постоянно   •   30 кВт",
		K.WIND:"Постоянно   •   50 кВт",
		K.WATER:"Колесо и ГЭС   •   8 / 25 / 60 кВт",
		K.STATION:"Уровень III   •   +%d кВт" % Factory.POWER[-1],
		K.POLE:"3 провода  •  до 100 кВт",
		K.BELT:"До 18 м  •  3 м/с  •  3 груза",
		K.CORNER:"Буфер на 3 единицы",
		K.SILO:"Вместимость  200 ед.",
		K.PORT:"Вместимость  100 ед.",
		K.STORE:"Вместимость  100 ед.",
		K.DEPOT:"Вместимость  400 ед."
	}.get(selected,"")
	var recipe = Factory.production_recipe(selected)
	if recipe:
		if selected==K.WHEEL:
			stats = "Резина + слиток Fe  •  5 с"
		elif selected==K.AUTO:
			stats = "Сборка  %d с" % recipe.seconds
		else:
			stats = ("Цикл  %d с" % recipe.seconds) if recipe.recipe.is_empty() else "%s  •  %d с" % [recipe.input_label(),recipe.seconds]
	text(stats if selected in [K.SOLAR,K.WIND] else (power(selected)+"   •   "+stats if stats else power(selected)),Vector2(970,516),274,14,power_color(selected),true)
	text("Цена   •",Vector2(970,552),133,15,GOLD,true,HORIZONTAL_ALIGNMENT_RIGHT)
	text("%d $" % spec.cost.credits,Vector2(1111,552),133,15,CASH,true,HORIZONTAL_ALIGNMENT_LEFT)
	var note = "ЛКМ — установка   •   Esc — отмена"
	if locked(selected):
		var host = grid.get_node("../Transport")
		note = host.energy.hint(selected)
		if selected==K.DYNAMO:
			note = "Динамо уже установлено" if host.kit.owned else "Возьмите в доме механика"
	elif stock.counts.credits<spec.cost.credits:
		note = "Продайте ресурсы в лавке"
	elif not stock.can_pay(spec.cost):
		note = "Соберите сырьё" if selected==K.WATER else "Закажите детали в лавке"
	text(note,Vector2(968,574),278,14,GOLD if locked(selected) or not stock.can_pay(spec.cost) else MUTED)


func paint_footer():
	panel(Rect2(20,636,1240,72),Color("17292f"),36,Color("30505a"))
	var spec = C[selected]
	panel(Rect2(34,646,484,52),Color("0f1d22"),26)
	var parts = []
	for key in spec.cost:
		if key!=&"credits" and stock.counts[key]<spec.cost[key]:
			parts.append(stock.title(key))
	text("Нужно: "+", ".join(parts) if parts else "Материалы в наличии",Vector2(42,660),466,16,RED if parts else LIME,true)
	panel(Rect2(526,646,224,52),Color("0f1d22"),26)
	symbol("energy",Vector2(552,672),1.22)
	text("Сеть  %d / %d кВт" % [grid.load_kw,grid.supply],Vector2(570,660),170,15,WHITE,true)
	var balance = stock.counts.credits
	panel(Rect2(758,646,220,52),Color("0f1d22"),26)
	text("Баланс",Vector2(764,660),72,16,WHITE,true)
	text("%d $ / %d $" % [balance,spec.cost.credits],Vector2(838,660),134,16,CASH,true)
	var available = not locked(selected) and stock.can_pay(spec.cost)
	build.mouse_default_cursor_shape = CURSOR_POINTING_HAND if available else CURSOR_ARROW
	var title := "Строить   [Enter]" if available else ("Нужен навык" if locked(selected) else "Мало ресурсов")
	panel(build.get_rect(),(LIME.lightened(0.13) if build.is_hovered() else LIME) if available else Color("30444a"),23)
	text(title,build.position+Vector2(0,10),build.size.x,17,DARK if available else MUTED,true)
