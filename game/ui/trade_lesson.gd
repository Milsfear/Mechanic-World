extends RefCounted

var action := ""
var target: Node3D
var smelted := false
var sold := false


func hint(t) -> String:
	action = ""
	target = t.harbor.home
	var forge = t.forge
	if forge.amount(&"ingot") >= 1 or t.player.tool_levels.pick > 1 or t.player.tool_levels.axe > 1:
		smelted = true
	if t.inv.counts.credits > 0 or t.energy.active >= 0 or t.energy.ranks.max() > 0:
		sold = true
	var recipe = next_recipe(t)
	if recipe!="":
		return craft(t,recipe)
	if sold:
		target = null
		return ""
	return sale(t)


func next_recipe(t) -> String:
	if smelted or t.forge.amount(&"ingot")>0:
		return ""
	if not t.forge.built.kiln:
		return "kiln"
	if not t.forge.built.furnace:
		return "furnace"
	if t.forge.jobs.has("furnace") or t.forge.amount(&"coal")>=t.forge.RECIPES.ingot.cost.coal:
		return "ingot"
	return "coal"


func needs_unload(t,id:String) -> bool:
	if id.is_empty() or t.forge.jobs.has(t.forge.RECIPES[id].slot):
		return false
	return t.burden()>0 or (t.kit.near_cart() and t.kit.mass()>0)


func craft(t, id: String) -> String:
	var forge = t.forge
	var recipe = forge.RECIPES[id]
	if forge.jobs.has(recipe.slot):
		return forge.progress(forge.jobs[recipe.slot])
	var title = "Создать уголь" if id=="coal" else forge.label(id)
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
	if needs_unload(t,id):
		return "%s\nВернитесь домой [E]\nНажмите «Разгрузить всё»." % title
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
			action = "sell"
			if not t.trade.selling.is_empty():
				return "Нажмите «Продать выбранное».\nКорабль заберёт товары у лавки."
			return "Лавка у пирса [E] → Продать\nНажмите + у нужного товара.\nСлиток пригодится для кирки II."
	if t.stored_units(&"ingot") > 0 and t.fits_units(&"ingot", false) > 0:
		action = "withdraw"
		return "Первая продажа\nДом [E] → Ящик у дома\nУ слитка нажмите «В руки».\nМожно продать и обычную руду."
	target = t.tutorial.nearest(&"ore")
	return "Добудьте руду для продажи [E].\nОтнесите её в лавку у пирса."
