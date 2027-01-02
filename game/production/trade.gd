extends RefCounted

const PartIcons = preload("res://game/ui/component_icons.gd")

# Wholesale quantity, retail price per unit, sailing time.
const GOODS = {
	&"spool":[5,5,16],
	&"mount":[5,12,16], &"fasteners":[5,2,16], &"axle":[5,8,16], &"actuator":[5,16,16], &"circuit":[5,10,16], &"cell":[5,9,16], &"inverter":[5,14,16], &"blade":[5,12,16], &"winding":[5,9,16], &"turbine":[5,22,16], &"lining":[5,8,16], &"bit":[5,11,16], &"roller":[5,4,16], &"strip":[5,3,16], &"hydraulic":[5,18,16],
	&"fuse":[5,2,16],
	&"starter":[5,5,16],
	&"thermo":[5,7,16],
	&"coupler":[5,9,16],
	&"crucible":[5,12,16],
	&"reducer":[5,16,16],
	&"radiator":[5,19,16],
	&"servo":[5,24,16],
	&"winch":[5,30,16],
	&"robot":[5,48,16],
	&"gear":[5,30,16], &"wire":[6,16,14], &"coil":[4,36,18], &"fuel":[8,12,10]}
# Only for deliveries paid for in older saves.
const RETIRED = {
	&"part":[5,15,12],
	&"magnet":[6,14,9],
	&"rubber":[8,9,8],
	&"bearing":[6,18,12],
	&"electronics":[4,32,16],
	&"ore":[10,7,8],
	&"copper_ore":[10,8,10],
	&"ingot":[6,24,12]}
static var SHIPMENTS = GOODS.merged(RETIRED)
const PRICES = {
	&"fuse":1,
	&"starter":2,
	&"thermo":3,
	&"coupler":4,
	&"crucible":6,
	&"reducer":8,
	&"radiator":9,
	&"servo":12,
	&"winch":15,
	&"robot":24,
	&"mount":6, &"fasteners":1, &"axle":4, &"actuator":8, &"circuit":5, &"cell":4, &"inverter":7, &"blade":6, &"winding":4, &"turbine":11, &"lining":4, &"bit":5, &"roller":2, &"strip":1, &"hydraulic":9,
	&"timber":6,&"fe_dust":7,&"cu_dust":8,
	&"wood":3,&"stone":4,&"fiber":1,&"ore":4,&"copper_ore":5,&"coal":5,
	&"ingot":18,&"copper":21,&"part":10,&"gear":24,&"wire":12,&"coil":28,
	&"magnet":7,&"rubber":4,&"bearing":9,&"electronics":16,&"fuel":6,
	&"sand":3,&"glass":18,&"wheel":26,
	&"chassis":70,&"motor":85,&"car":220}
const OLD_REQUIREMENTS = {
	3:{&"part":&"ingot"}, 5:{&"bearing":&"coil",&"rubber":&"wire"},
	6:{&"magnet":&"gear",&"electronics":&"wire"}, 9:{&"rubber":&"gear"}}
const CONTRACTS = [
	{"name":"Ремонт пирса","cost":{&"wood":5,&"fiber":5},"reward":32},
	{"name":"Мощение причала","cost":{&"stone":8},"reward":48},
	{"name":"Кузница","cost":{&"ore":6,&"coal":2},"reward":52},
	{"name":"Ремонт лебёдки","cost":{&"gear":2,&"ingot":2},"reward":96},
	{"name":"Радиомаяк","cost":{&"coil":2,&"wire":2},"reward":112},
	{"name":"Насосная станция","cost":{&"coil":1,&"wire":2,&"gear":1},"reward":84},
	{"name":"Снабжение маяка","cost":{&"gear":1,&"wire":1,&"fuel":1,&"coil":1},"reward":120},
	{"name":"Вагоны для рудника","cost":{&"chassis":2,&"gear":4},"reward":320,"islands":1},
	{"name":"Электроприводы архипелага","cost":{&"motor":3,&"coil":4},"reward":480,"islands":2},
	{"name":"Обновление автопарка","cost":{&"car":3,&"gear":4},"reward":920,"islands":2}]
var t
var pier := {}
var active := -1
var submitted := {}
var completed := 0
var export_key := &""
var elapsed := 0.0
var receipt := ""


func near():
	var gap = (t.player.position-t.anchor-Vector3(5.5,0,-4.5)).abs()
	return gap.y<2.8 and Vector2(maxf(0,gap.x-2),maxf(0,gap.z-2)).length()<=1.8


func title(key):
	if key==&"spool":
		return "Провод"
	return t.hud.NAMES.get(key,t.P.ITEMS.get(key,""))


func header(section):
	t.page("%s   •   %d $" % [section,t.inv.counts.credits])
	if receipt!="":
		t.note(receipt)
		receipt = ""


func pickup_caption():
	return "Забрать у лавки   •   %d поз." % pier.size()


func order_caption():
	if t.order.is_empty():
		return "Заказать товары"
	return ("Продажа" if t.order.get("sale",false) else "Доставка")+"   •   "+t.order_status()


func menu():
	if not near() or t.harbor.opening<10:
		return
	if t.hud.menu.visible:
		t.builder.toggle_menu()
	header("Торговая лавка")
	t.header_card(true)
	if t.nearby_port():
		t.button("Груз порта   [H]",t.manual)
	var sale_tab = t.button("Продать   •   Ресурсы и изделия",sale_menu)
	t.tutorial.guide("sell",sale_tab)
	t.tutorial.guide("confirm",sale_tab)
	var status = t.button(order_caption(),orders)
	t.tutorial.guide("buy",status)
	t.tutorial.guide("submit",status)
	status.set_meta("shop_order",true)
	t.button("Контракты   •   "+(CONTRACTS[active].name if active>=0 else "Выбрать задание"),contracts)
	var pickup_action = t.button(pickup_caption(),pickup_menu)
	pickup_action.set_meta("shop_pickup",true)
	pickup_action.visible = not pier.is_empty()
	t.tutorial.guide("pickup",pickup_action)
	if t.port() or export_key!=&"":
		t.button("Автопродажа   •   "+(title(export_key) if export_key!=&"" else "Выключена"),exports_menu)


func available(key):
	var n := 0
	if near():
		var held = t.inv.carried if key in t.inv.MASS else t.pack
		n += floori(held.get(key,0))
		if t.kit.near_cart():
			n += t.kit.cargo.get(key,0)
	if key in t.P.ITEMS and t.port():
		n += maxi(0,t.port().available(key))
	return n


func take(key,n):
	if n<=0 or n>available(key):
		return false
	if near():
		var basic = key in t.inv.MASS
		var held = t.inv.carried if basic else t.pack
		var amount = mini(n,floori(held.get(key,0)))
		if amount>0:
			if basic:
				if not t.inv.pay({key:amount}):
					return false
			else:
				held[key] -= amount
			n -= amount
		if n>0 and t.kit.near_cart():
			amount = mini(n,t.kit.cargo.get(key,0))
			if amount>0:
				t.kit.cargo[key] -= amount
				t.kit.refresh()
				n -= amount
	if n>0:
		t.port().processor.stock[key] -= n
	return true


func sale_menu():
	header("Продажа")
	t.return_button(menu)
	t.column.get_child(0).set_meta("sales",true)
	if not t.order.is_empty():
		t.note(t.order_status())
		t.column.get_child(-1).set_meta("delivery_progress",true)
	var sell_now = t.button("Продать выбранное   •   %d $" % total(selling,PRICES),sell_cart,selling.is_empty() or not t.order.is_empty())
	t.tutorial.guide("confirm",sell_now)
	for key in PRICES:
		if available(key)>0 or selling.has(key):
			row(key,PRICES[key],true)


func sell_cart():
	if selling.is_empty() or not t.order.is_empty():
		return
	for key in selling:
		if selling[key]>available(key):
			receipt = "Проверьте доступные остатки"
			sale_menu()
			return
	for key in selling:
		take(key,selling[key])
	dispatch(selling)
	selling.clear()
	sale_menu()


func dispatch(items):
	t.order = {"item":items.keys()[0],"goods":items.duplicate(),"count":items.values().reduce(func(a,b): return a+b,0),
		"left":16.0,"small":true,"sale":true}


func sell(key,n):
	if not t.order.is_empty() or not PRICES.has(key) or not n is int or not take(key,n):
		return
	dispatch({key:n})
	sale_menu()


var basket := {}
var selling := {}
var small_delivery := true


func change(key,delta,sale):
	if key not in (PRICES if sale else GOODS):
		return
	var cart = selling if sale else basket
	var count = clampi(cart.get(key,0)+delta,0,available(key) if sale else 100)
	if count:
		cart[key] = count
	else:
		cart.erase(key)
	var previous = t.scroll.scroll_vertical
	if sale:
		sale_menu()
	else:
		orders()
	if not is_instance_valid(t.tutorial.focus_button):
		t.scroll.set_deferred("scroll_vertical",previous)


func total(cart,prices):
	var sum = 0
	for key in cart:
		sum += cart[key]*prices[key]
	return sum


func row(key,cost,sale):
	var cart = selling if sale else basket
	var n = cart.get(key,0)
	var line = HBoxContainer.new()
	t.column.add_child(line)
	if key==&"spool":
		line.add_child(PartIcons.icon(key))
	else:
		line.add_child(t.resource_icon(key))
	var label = Label.new()
	label.text = title(key)+("   •   В наличии %d" % available(key) if sale else "")
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(label)
	var price := Label.new()
	price.text = "%d $" % cost
	price.modulate = t.WorkshopArt.MONEY
	price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(price)
	for step in [-1,0,1]:
		var caption = ["−",str(n),"+"][step+1]
		var b = t.button(caption,change.bind(key,step,sale),step==0 or (step<0 and n==0) or (step>0 and n>=(available(key) if sale else 100)))
		b.reparent(line)
		if step==1:
			if sale and selling.is_empty():
				t.tutorial.guide("sell",b)
			elif not sale and key==t.tutorial.power_lesson.item:
				t.tutorial.guide("buy",b)
		b.custom_minimum_size.x = 50
		if step==0:
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if sale:
		var full = t.button("",change.bind(key,available(key),true),available(key)==0)
		full.reparent(line)
		full.icon = t.MenuArt.art(&"take_all")
		full.tooltip_text = "Продать всё доступное количество"
		full.custom_minimum_size.x = 42
		full.add_theme_constant_override("icon_max_width",25)


var port_selected := false


func destination():
	port_selected = true
	small_delivery = not small_delivery
	orders()


func orders():
	header("Корзина")
	t.return_button(menu)
	if not pier.is_empty():
		t.button("Получить товары у лавки",pickup_menu)
	if t.nearby_port():
		t.button("Груз порта   [H]",t.manual)
	if not t.order.is_empty():
		t.note(t.order_status())
		t.column.get_child(-1).set_meta("delivery_progress",true)
		for key in t.order.get("goods",{t.order.item:t.order.count}):
			t.note("%s ×%d" % [title(key),t.order.get("goods",{}).get(key,t.order.count)])
		return
	if not near() and not t.port():
		t.note("Подойдите к лавке для заказа",16)
	if not t.port():
		small_delivery = true
	elif not near() or not port_selected:
		small_delivery = false
	if basket.has(&"spool"):
		small_delivery = true
	if near():
		t.note("Провода   •   В наличии %d" % t.grid.spools,15)
	t.button("Получение   •   "+("Лавка" if small_delivery else "Порт"),destination,basket.has(&"spool") or not near() or not t.port())
	var cost = total(basket,purchase_prices())
	t.note("В корзине   •   "+summary(basket),15)
	var submit = t.button("Заказать   •   %d $   •   20 с" % cost,checkout,cost==0 or cost>t.inv.counts.credits or (small_delivery and not near()))
	t.tutorial.guide("submit",submit)
	if cost>0:
		for state in ["normal","hover","pressed","disabled"]:
			var skin = submit.get_theme_stylebox(state).duplicate()
			if skin is StyleBoxFlat:
				skin.bg_color = Color("ff9f38") if state=="hover" else Color("ea821b")
				submit.add_theme_stylebox_override(state,skin)
			submit.add_theme_color_override("font_"+state+"_color",Color("172528"))
		submit.add_theme_color_override("font_color",Color("172528"))
	t.note("Комплектующие",16)
	for key in GOODS:
		if key==&"spool" and not near():
			continue
		row(key,GOODS[key][1],false)


func summary(items):
	var lines = PackedStringArray()
	for key in items:
		lines.append("%s ×%d" % [title(key),items[key]])
	return "пусто" if lines.is_empty() else "   •   ".join(lines)


func purchase_prices():
	var costs = {}
	for key in GOODS:
		costs[key] = GOODS[key][1]
	return costs


func checkout():
	if (basket.has(&"spool") and not small_delivery) or basket.is_empty() or not t.order.is_empty() or (not near() if small_delivery else not t.port()):
		return
	var count = 0
	for key in basket:
		if key not in GOODS or not basket[key] is int or basket[key]<1 or basket[key]>100:
			return
		count += basket[key]
	if not small_delivery and count>t.port().processor.capacity:
		receipt = "Заказ превышает вместимость порта"
		orders()
		return
	if t.inv.pay({&"credits":total(basket,purchase_prices())}):
		t.order = {"item":basket.keys()[0],"goods":basket.duplicate(),"count":count,"left":16.0,"small":small_delivery}
		basket.clear()
		port_selected = false
		t.close()
		t.hud.notify_player("Заказ принят   •   20 с")


func buy(key,small=false):
	if (key==&"spool" and not small) or not GOODS.has(key) or not t.order.is_empty() or (not near() if small else not t.port()):
		return
	var g = GOODS[key]
	var n = 1 if small else g[0]
	if t.inv.pay({&"credits":n*g[1]}):
		t.order = {"item":key,"count":n,"left":float(g[2]),"small":small}
		t.close()
		t.hud.notify_player("Заказ принят   •   "+t.order_status())


func collect_order():
	if not near():
		return
	for key in pier.keys():
		while pier.has(key):
			var before = pier[key]
			pickup(key,false,false)
			if pier.get(key,0)==before:
				break
	if not pier.is_empty():
		t.hud.notify_player("Часть заказа осталась на поддоне. Освободите место.")
	pickup_menu()


func pickup_menu():
	t.harbor.update_pallet()
	header("Выдача у лавки")
	t.return_button(menu)
	if not near():
		t.note("Подойдите к лавке, чтобы забрать заказ.")
	var take_all = t.button("Забрать всё",collect_order,not near() or pier.is_empty())
	t.tutorial.guide("pickup",take_all)
	for key in pier:
		if key==&"spool":
			var row_box := HBoxContainer.new()
			t.column.add_child(row_box)
			row_box.add_child(PartIcons.icon(key))
			var claim = t.button("Забрать провода ×%d" % pier[key],pickup.bind(key,false),not near())
			claim.reparent(row_box)
			claim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			continue
		if key in t.inv.COMPONENTS:
			t.component_button(key,pier[key],pickup.bind(key,false),not near())
			continue
		t.button("В руки   •   %s ×%d   •   %d кг/шт." % [title(key),pier[key],t.weight(key)],pickup.bind(key,false),not near() or t.burden()+t.weight(key)>t.carry_limit())
		if t.kit.near_cart():
			t.button("В транспорт   •   "+title(key),pickup.bind(key,true),not near() or not t.kit.can_load(key))


func pickup(key,cart,refresh=true):
	if not near() or pier.get(key,0)<=0:
		return
	if key==&"spool":
		t.grid.spools += pier[key]
		pier.erase(key)
		if refresh: pickup_menu()
		return
	if key in t.inv.COMPONENTS:
		t.inv.add(key,pier[key])
		pier.erase(key)
		if refresh: pickup_menu()
		return
	var target = t.kit.cargo if cart else t.pack
	if cart and not t.kit.can_load(key):
		return
	if not cart and t.burden()+t.weight(key)>t.carry_limit():
		return
	target[key] = target.get(key,0)+1
	pier[key] -= 1
	if pier[key]==0:
		pier.erase(key)
	t.kit.refresh()
	receipt = "Получено   •   "+title(key)
	if refresh: pickup_menu()


func contracts():
	header("Контракты")
	t.return_button(menu)
	t.note("Выполнено %d   •   Сдавайте частями. Оплата после всей поставки." % completed,14)
	t.note("Принесите груз к лавке или отправьте его в порт.",14)
	for i in CONTRACTS.size():
		if active<0 and not unlocked(i):
			continue
		if active>=0 and active!=i:
			continue
		var spec = CONTRACTS[i]
		var parts := PackedStringArray()
		for key in spec.cost:
			parts.append("%s %d/%d" % [title(key),submitted.get(key,0),spec.cost[key]])
		t.note(spec.name+"   •   %d $" % spec.reward,19)
		t.note("    ".join(parts))
		if active<0:
			t.button("Принять   •   "+spec.name,accept.bind(i))
		else:
			for key in spec.cost:
				var n = mini(available(key),spec.cost[key]-submitted.get(key,0))
				if submitted.get(key,0)<spec.cost[key]:
					t.button("Сдать   •   %s ×%d" % [title(key),n],submit.bind(key),n==0)
			t.note("После первой сдачи отказаться от контракта нельзя.",14)
			if submitted.is_empty():
				t.button("Отказаться",cancel)


func unlocked(i):
	return i>=0 and i<CONTRACTS.size() and t.islands.size()>=CONTRACTS[i].get("islands",0)


func accept(i):
	if active==-1 and unlocked(i):
		active = i
		contracts()


func cancel():
	if submitted.is_empty():
		active = -1
		contracts()


func submit(key):
	if active<0:
		return
	var spec = CONTRACTS[active]
	if key not in spec.cost:
		return
	var n = mini(available(key),spec.cost[key]-submitted.get(key,0))
	if not take(key,n):
		return
	submitted[key] = submitted.get(key,0)+n
	if submitted==spec.cost:
		completed += 1
		active = -1
		submitted.clear()
		t.inv.add(&"credits",spec.reward)
		receipt = "Контракт выполнен   •   +%d $" % spec.reward
	contracts()


func exports_menu():
	header("Автопродажа из порта")
	t.note("Раз в 5 с продаётся 1 единица сверх запаса в 5 шт.",15)
	t.return_button(menu)
	t.button("Выключить",set_export.bind(&""))
	if t.port():
		for key in t.P.ITEMS:
			t.button("%s   •   %d $/шт." % [title(key),PRICES[key]],set_export.bind(key))


func set_export(key):
	if key==&"" or (t.port() and key in t.P.ITEMS):
		export_key = key
		elapsed = 0
		menu()


func tick(delta):
	if export_key==&"":
		return
	var waiting = not t.order.is_empty()
	if waiting and (t.order.get("small",false) or t.order.has("depart") or t.order.left>0):
		return
	var dock = t.port()
	if not dock:
		if not t.port(0,true):
			export_key = &""
		return
	if waiting and dock.processor.capacity-dock.processor.total()>=t.order.count:
		return
	elapsed += delta
	if elapsed>=5:
		elapsed = 0
		if dock.available(export_key)>5:
			dock.processor.stock[export_key] -= 1
			if waiting:
				# Exchange cargo at the berth while the incoming shipment waits for room.
				t.inv.add(&"credits",PRICES[export_key])
				t.hud.notify_player("Автопродажа   •   %s +%d $" % [title(export_key),PRICES[export_key]])
			else:
				dispatch({export_key:1})


func snapshot():
	return {"pier":pier.duplicate(),"active":active,"submitted":submitted.duplicate(),
		"completed":completed,"export_key":export_key,"elapsed":elapsed}


func normalize_progress(index,values):
	var result = values.duplicate()
	for old in OLD_REQUIREMENTS.get(index,{}):
		if result.has(old) and result[old] is int:
			var replacement = OLD_REQUIREMENTS[index][old]
			if result.has(replacement):
				return values
			result[replacement] = result[old]
			result.erase(old)
	return result


func valid(data):
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	if not data.get("pier") is Dictionary or not data.get("submitted") is Dictionary:
		return false
	for key in data.pier:
		if not SHIPMENTS.has(key) or not data.pier[key] is int or data.pier[key]<1:
			return false
	if not data.get("active") is int or data.active< -1 or data.active>=CONTRACTS.size():
		return false
	var cost = {} if data.active<0 else CONTRACTS[data.active].cost
	var progress = normalize_progress(data.active,data.submitted)
	for key in progress:
		if key not in cost or not progress[key] is int or progress[key]<1 or progress[key]>cost[key]:
			return false
	if data.active>=0 and progress==cost:
		return false
	if not data.get("completed") is int or data.completed<0:
		return false
	if not data.get("export_key") is StringName or (data.export_key!=&"" and data.export_key not in t.P.ITEMS):
		return false
	return data.get("elapsed") is float and is_finite(data.elapsed) and data.elapsed>=0 and data.elapsed<5


func restore(data):
	basket.clear()
	port_selected = false
	selling.clear()
	pier = data.get("pier",{}).duplicate()
	active = data.get("active",-1)
	submitted = normalize_progress(active,data.get("submitted",{}))
	completed = data.get("completed",0)
	export_key = data.get("export_key",&"")
	elapsed = data.get("elapsed",0.0)
	receipt = ""
