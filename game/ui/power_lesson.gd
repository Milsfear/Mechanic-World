extends RefCounted

const Factory = preload("res://game/building/factory.gd")
const K = Factory.Kind
const COST = Factory.CATALOG[K.DRILL].cost
var action := ""
var item := &""
var target: Node3D


func hint(t) -> String:
	target = null
	action = ""
	var drill
	var dynamo
	for site in t.sites():
		if site.type_id == K.DYNAMO:
			dynamo = site
		elif site.type_id == K.DRILL:
			if site.processor and site.processor.stock.get(site.processor.output,0) > 0:
				return ""
			if not drill or site.powered:
				drill = site
	if not drill and not t.energy.known(K.DRILL):
		target = t.harbor.home
		if t.energy.active >= 0:
			return "Ноутбук занят • %d с\nУ дома учёба идёт вдвое быстрее." % ceili(t.energy.remaining / (2.0 if t.by_home() else 1.0))
		var price = t.energy.PRICES[2][0]
		if t.inv.counts.credits < price:
			return earn(t, price, "изучения бура")
		action = "research"
		return "Дом [E] → Ноутбук\nЗдесь открываются новые постройки.\nПроизводство → Бур • %d $" % price
	if drill and not drill.work.is_empty():
		target = drill
		return "Идёт сборка бура • %d с\n[Esc] Завершить размещение" % ceili(drill.work.left)
	if drill and drill.powered:
		target = dynamo if dynamo and dynamo.burn > 0 else drill
		var tip = "Удерживайте [E] у динамо" if target == dynamo else "Бур получает питание"
		return "%s\nДо первой руды • %d с" % [tip, ceili(drill.processor.seconds - drill.processor.elapsed)]
	if drill and dynamo and t.grid.connected(drill,dynamo):
		target = dynamo
		if t.mode == "wire":
			return "Провод подключён\n[Esc] Выйти из подключения"
		if t.kit.pushing:
			return "[Q] Оставьте тачку у динамо"
		return "Встаньте рядом с динамо.\nСтойте и удерживайте [E],\nпока бур не добудет руду."
	var shop_hint = supplies(t, drill)
	if shop_hint != "":
		return shop_hint
	if not drill:
		target = t.tutorial.nearest(&"ore")
		action = "drill"
		return "[B] Добыча → Бур → Строить\n[ЛКМ] Поставьте бур на жилу\nжелеза или меди. [Esc] Завершить"
	if not dynamo:
		target = drill
		action = "dynamo"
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
	if t.pack.is_empty() and t.inv.mass()==0 and not t.trade.near():
		target = t.tutorial.nearest(&"ore")
	action = "sell"
	return "Для %s нужно %d $.\nНе хватает %d $. Добудьте руду [E].\nЛавка [E] → Продать • %d шт." % [purpose, amount, gap, ore]


func supplies(t, drill) -> String:
	var missing = {}
	if not drill:
		for key in COST:
			if key != &"credits" and t.inv.counts[key] < COST[key]:
				missing[key] = ceili(COST[key] - t.inv.counts[key])
	if t.grid.spools < 1:
		missing[&"spool"] = 1
	var price = t.trade.total(missing,t.trade.purchase_prices()) + (0 if drill else COST.credits)
	if not missing.is_empty():
		target = t.get_tree().get_first_node_in_group("shop")
		for key in missing:
			if t.trade.pier.has(key):
				action = "pickup"
				return "Лавка [E] → Забрать у лавки\nНажмите «Забрать всё»."
		if not t.order.is_empty():
			return "Дождитесь корабля\n" + t.order_status()
	if t.inv.counts.credits < price:
		return earn(t, price, "запуска бура")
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
