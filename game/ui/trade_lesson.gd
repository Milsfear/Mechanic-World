extends RefCounted

var target: Node3D
var smelted := false
var sold := false


func hint(t) -> String:
	target = t.harbor.home
	var forge = t.forge
	if forge.amount(&"ingot") >= 1 or t.player.tool_levels.pick > 1 or t.player.tool_levels.axe > 1:
		smelted = true
	if t.inv.counts.credits > 0 or t.energy.active >= 0 or t.energy.ranks.max() > 0:
		sold = true
	if not smelted:
		if not forge.built.kiln:
			return craft(t, "kiln")
		if not forge.built.furnace:
			return craft(t, "furnace")
		if forge.jobs.has("furnace"):
			return forge.progress(forge.jobs.furnace) + "\nСлиток попадёт в ящик у дома."
		if forge.amount(&"coal") < forge.RECIPES.ingot.cost.coal:
			return craft(t, "coal")
		return craft(t, "ingot")
	if sold:
		target = null
		return ""
	return sale(t)


func craft(t, id: String) -> String:
	var forge = t.forge
	var recipe = forge.RECIPES[id]
	if forge.jobs.has(recipe.slot):
		return forge.progress(forge.jobs[recipe.slot])
	var title = forge.label(id)
	for key in recipe.cost:
		var amount = forge.amount(key)
		if amount >= recipe.cost[key]:
			continue
		if t.kit.cargo.get(key, 0) > 0:
			return "Подвезите тачку к дому [Q].\nДом [E] → Разгрузить всё"
		if t.burden() + t.kit.weight(key) > t.carry_limit() and not t.kit.can_load(key):
			return "Мешок полон. Вернитесь домой.\nДом [E] → Разгрузить всё"
		target = t.tutorial.nearest(key)
		return "%s\n%s   %d/%d\nПодойдите и нажмите [E]." % [title, t.trade.title(key), amount, recipe.cost[key]]
	var reason = forge.blocked(id)
	if reason != "":
		return title + "\n" + reason
	var page = "Верстак" if id in forge.built else forge.title()
	return "Дом [E] → %s\nВыберите «%s».\n%s" % [page, title, {
		"kiln":"Углежог превращает дерево в уголь.",
		"furnace":"В печи руду плавят на угле.",
		"coal":"Из 3 дерева получится 2 угля.",
		"ingot":"Понадобятся 3 руды и 2 угля."
	}[id]]


func sale(t) -> String:
	if not t.order.is_empty():
		target = t.harbor.crane
		if t.order.get("sale", false):
			return "Первая продажа\n%s\nДеньги придут после погрузки." % t.order_status()
		return "Дождитесь доставки.\n" + t.order_status()
	for key in t.trade.PRICES:
		if t.pack.get(key, 0) >= 1 or t.inv.carried.get(key, 0) >= 1 or t.trade.available(key) > 0:
			target = t.get_tree().get_first_node_in_group("shop")
			if not t.trade.selling.is_empty():
				return "Нажмите «Продать выбранное».\nКорабль заберёт товары у лавки."
			return "Лавка у пирса [E] → Продать\nНажмите + у нужного товара.\nСлиток пригодится для кирки II."
	if t.stored_units(&"ingot") > 0 and t.fits_units(&"ingot", false) > 0:
		return "Первая продажа\nДом [E] → Ящик у дома\nУ слитка нажмите «В руки».\nМожно продать и обычную руду."
	target = t.tutorial.nearest(&"ore")
	return "Добудьте руду для продажи [E].\nОтнесите её в лавку у пирса."
