extends RefCounted

const Factory = preload("res://game/building/factory.gd")
const K = Factory.Kind
var build_kind = K.DRILL
var collected := false
var action := ""
var item := &""
var target: Node3D


func hint(t) -> String:
	target = null
	action = ""
	if collected:
		return ""
	var drill
	var dynamo
	var furnaces = {}
	for site in t.sites():
		if site.type_id in [K.ORE_KILN,K.CU_ORE_KILN]:
			furnaces[site.type_id] = site
		elif site.type_id == K.DYNAMO:
			dynamo = site
		elif site.type_id == K.DRILL:
			if not drill or site.powered:
				drill = site
	if not drill and not t.energy.known(K.DRILL):
		return research(t)
	if drill and not drill.work.is_empty():
		target = drill
		return "Идёт сборка бура • %d с\n[Esc] Завершить размещение" % ceili(drill.work.left)
	if drill:
		var ore = drill.processor.output
		var kind = K.CU_ORE_KILN if ore==&"copper_ore" else K.ORE_KILN
		var furnace = furnaces.get(kind)
		var loaded = furnace.processor.stock[ore] if furnace and furnace.processor else 0
		if furnace and furnace.processor and furnace.available(furnace.processor.output)>0:
			return cargo(t,furnace,furnace.processor.output,true)
		if loaded+t.pack.get(ore,0)>=2:
			return smelting(t,drill,dynamo,furnace,kind)
		if drill.available(ore)>0:
			return cargo(t,drill,ore,true)
	if drill and drill.powered:
		target = dynamo if dynamo and dynamo.burn > 0 else drill
		var tip = "Удерживайте [E] у динамо" if target == dynamo else "Бур получает питание"
		return "%s\nДо %s руды • %d с" % [tip,"второй" if t.pack.get(drill.processor.output,0)>0 else "первой", ceili(drill.processor.seconds - drill.processor.elapsed)]
	if drill and dynamo and t.grid.connected(drill,dynamo):
		target = dynamo
		if t.mode == "wire":
			return "Провод подключён\n[Esc] Выйти из подключения"
		if t.kit.pushing:
			return "[Q] Оставьте тачку у динамо"
		return "Встаньте рядом с динамо.\nСтойте и удерживайте [E],\nпока бур не добудет руду."
	var shop_hint = supplies(t, -1 if drill else K.DRILL, true)
	if shop_hint != "":
		return shop_hint
	if not drill:
		target = t.tutorial.nearest(&"ore")
		action = "drill"
		build_kind = K.DRILL
		return "[B] Добыча → Бур → Строить\n[ЛКМ] Поставьте бур на жилу\nжелеза или меди. [Esc] Завершить"
	if not dynamo:
		target = drill
		action = "dynamo"
		build_kind = K.DYNAMO
		return "[B] Энергия → Динамо → Строить\n[ЛКМ] Поставьте рядом с буром\nна расстоянии до 10 м."
	target = dynamo
	if not dynamo.work.is_empty():
		return "Сборка динамо • %d с" % ceili(dynamo.work.left)
	if t.grid.separation(drill,dynamo) > t.grid.SERVICE:
		return "Бур слишком далеко от динамо.\n[Delete] Снимите бесплатное динамо\nи поставьте его в пределах 10 м."
	if t.mode != "wire":
		return "[G] Подключить провод\nДинамо питает бур напрямую,\nбез электростолба."
	if t.first == dynamo:
		target = drill
		return "[ЛКМ] Выберите бур\nдля подключения к динамо."
	return "[ЛКМ] Выберите динамо" if t.first in [null, drill] else "[Esc] Сбросьте выбор и нажмите [G]"


func earn(t, amount, purpose) -> String:
	target = t.get_tree().get_first_node_in_group("shop")
	if t.order.get("sale",false) and not t.order.has("depart"):
		return "Дождитесь погрузки.\n"+t.order_status()
	var gap = ceili(amount - t.inv.counts.credits)
	var ore = ceili(float(gap) / t.trade.PRICES.ore)
	if not t.pack.values().any(func(n): return n>0) and t.inv.mass()==0 and not t.trade.near():
		target = t.tutorial.nearest(&"ore")
	action = "sell"
	return "Для %s нужно %d $.\nНе хватает %d $. Добудьте руду [E].\nЛавка [E] → Продать • %d шт." % [purpose, amount, gap, ore]


func supplies(t, kind, wire_needed:bool) -> String:
	var cost = Factory.CATALOG[kind].cost if kind>=0 else {}
	var missing = {}
	for key in cost:
		if key != &"credits" and t.inv.counts[key] < cost[key]:
			missing[key] = ceili(cost[key] - t.inv.counts[key])
	if wire_needed and t.grid.spools < 1:
		missing[&"spool"] = 1
	var price = t.trade.total(missing,t.trade.purchase_prices()) + cost.get(&"credits",0)
	if not missing.is_empty():
		target = t.get_tree().get_first_node_in_group("shop")
		for key in missing:
			if t.trade.pier.has(key):
				action = "pickup"
				return "Лавка [E] → Забрать у лавки\nНажмите «Забрать всё»."
		if not t.order.is_empty():
			return "Дождитесь корабля\n" + t.order_status()
	if t.inv.counts.credits < price:
		return earn(t, price, "постройки печи" if kind in [K.ORE_KILN,K.CU_ORE_KILN] else "запуска бура")
	if missing.is_empty():
		return ""
	var lines = PackedStringArray()
	for key in missing:
		if t.trade.basket.get(key,0) < missing[key]:
			if lines.is_empty():
				action = "buy"
				item = key
			lines.append("%s ×%d" % [t.trade.title(key), missing[key] - t.trade.basket.get(key,0)])
	if lines.is_empty():
		action = "submit"
		return "Получение → Лавка\nНажмите «Заказать» над списком."
	return "Лавка [E] → Заказать товары\nДобавьте кнопкой [+]\n" + " • ".join(lines)


func research(t) -> String:
	target = t.harbor.home
	if t.energy.active>=0:
		return "Ноутбук занят • %d с\nУ дома учёба идёт вдвое быстрее." % ceili(t.energy.remaining / (2.0 if t.by_home() else 1.0))
	var level = t.energy.ranks[2]
	var price = t.energy.PRICES[2][level]
	if t.inv.counts.credits<price:
		return earn(t,price,"исследования")
	action = "research"
	return "Дом [E] → Ноутбук\nПроизводство → %s • %d $\n%s" % [t.energy.NAMES[2][level],price,"Откройте электропилу для доступа к печам." if level==1 else ""]


func cargo(t,site,key,taking:bool) -> String:
	target = site
	if taking and t.burden()+t.weight(key)>t.carry_limit():
		target = t.harbor.home
		action = "unload"
		return "Мешок полон. Дом [E] → Разгрузить всё"
	action = "take" if taking else "give"
	item = key
	var title = "Бур" if site.type_id==K.DRILL else "Рудная печь"
	if t.player.position.distance_to(site.position)>=6:
		title += " • подойдите ближе"
	return "%s\n[H] Груз → %s • %s\n%s" % [title,"Взять" if taking else "Отдать",t.P.ITEMS[key],"Для плавки нужно 2 руды." if key in [&"ore",&"copper_ore"] else "Заберите готовый слиток."]


func smelting(t,drill,dynamo,furnace,kind) -> String:
	if not furnace:
		if not t.energy.known(kind):
			return research(t)
		var shop_hint = supplies(t,kind,false)
		if not shop_hint.is_empty():
			return shop_hint
		target = dynamo if dynamo else drill
		build_kind = kind
		action = "smelter"
		return "[B] Переработка → %s\nПоставьте в пределах 10 м от динамо. [Esc] Завершить" % Factory.CATALOG[kind].title
	target = furnace
	if not furnace.work.is_empty():
		return "Сборка печи • %d с" % ceili(furnace.work.left)
	if not furnace.processor.ready_to_make():
		return cargo(t,furnace,drill.processor.output,false)
	if furnace.powered:
		if dynamo and t.grid.connected(dynamo,furnace):
			target = dynamo
		return "Идёт плавка • %d с\n%s" % [ceili(furnace.processor.seconds-furnace.processor.elapsed),"Удерживайте [E] у динамо." if target==dynamo else "Поддерживайте питание печи."]
	if not dynamo:
		action = "dynamo"
		build_kind = K.DYNAMO
		return "[B] Энергия → Динамо\nПоставьте рядом с печью."
	target = dynamo
	if not dynamo.work.is_empty():
		return "Сборка динамо • %d с" % ceili(dynamo.work.left)
	if t.grid.connected(dynamo,furnace):
		return "[Esc] Выйдите из подключения.\nОставьте тачку [Q] и удерживайте [E] у динамо до плавки."
	if t.grid.connected(dynamo,drill):
		target = drill if t.first==dynamo else dynamo
		return "Снимите провод [G]\nВыберите динамо и бур ещё раз. Провод вернётся в запас."
	if t.grid.separation(dynamo,furnace)>t.grid.SERVICE:
		return "[Delete] Переставьте динамо в пределах 10 м от печи."
	if t.grid.spools<1:
		return supplies(t,-1,true)
	target = furnace if t.first==dynamo else dynamo
	return "[G] Подключите печь\nВыберите динамо и рудную печь."
