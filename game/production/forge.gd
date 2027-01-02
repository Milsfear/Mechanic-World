extends Node3D

const S = preload("res://game/world/shapes.gd")
const NAMES = {"kiln":"Углежог","furnace":"Каменная печь","bench":"Сборка транспорта","cart":"Металлическая тележка"}
# A single paid cycle per workstation. Construction uses the future station's slot.
# Keep paid jobs in older saves readable until their last cycle finishes.
const LEGACY_COMPONENTS = ["part","gear","wire","coil"]
const RECIPES = {
	"kiln":{"slot":"kiln","cost":{&"stone":4,&"wood":2},"time":10},
	"furnace":{"slot":"furnace","cost":{&"stone":10,&"wood":2},"time":15},
	"coal":{"slot":"kiln","cost":{&"wood":3},"time":15,"count":2},
	"ingot":{"slot":"furnace","cost":{&"ore":3,&"coal":2},"time":20,"count":1},
	"copper":{"slot":"furnace","cost":{&"copper_ore":3,&"coal":2},"time":20,"count":1},
	"part":{"slot":"bench","cost":{&"ingot":1},"time":6,"count":2},
	"gear":{"slot":"bench","cost":{&"part":2},"time":8,"count":1},
	"wire":{"slot":"bench","cost":{&"copper":1},"time":6,"count":2},
	"coil":{"slot":"bench","cost":{&"wire":2},"time":8,"count":1},
	"cart":{"slot":"bench","cost":{&"ingot":8,&"wood":4,&"gear":2},"time":30}
}
var t
var built := {"kiln":false,"furnace":false}
var jobs := {}
var stations := {}
var clock := 0.0


func setup(host):
	t = host
	for slot in built:
		var kiln = slot=="kiln"
		var model := Node3D.new()
		add_child(model)
		model.position = t.harbor.HOME+Vector3(3.95,0,-1.08 if kiln else 1.08)
		var dark := Color("344453")
		var clay := Color("955546") if kiln else Color("697983")
		S.taper(model,Vector3(0,0.12,0),0.97,0.94,0.24,dark)
		S.taper(model,Vector3(0,0.72,0),0.88,0.62,1.1,clay)
		for y in [0.35,0.93]:
			var r = 0.94-y*0.23
			S.taper(model,Vector3(0,y,0),r,r,0.09,dark)
		if kiln:
			S.taper(model,Vector3(0,1.41,0),0.66,0.21,0.32,dark)
		else:
			for i in 8:
				var a = i*PI/4
				S.box(model,Vector3(0.52*sin(a),1.32,0.52*cos(a)),Vector3(0.42,0.28,0.29),Color("adb1a6")).rotation.y = a
			S.taper(model,Vector3(0,1.7,0),0.39,0.32,1.04,clay)
			S.taper(model,Vector3(0,2.2,0),0.4,0.4,0.16,dark)
		S.box(model,Vector3(0,0.52,0.78),Vector3(0.71,0.59,0.23),dark)
		var fire = S.box(model,Vector3(0,0.5,0.91),Vector3(0.54,0.39,0.06),Color("ff8720"))
		fire.mesh.material.emission_enabled = true
		fire.mesh.material.emission = Color("ff630a")
		var smoke := Node3D.new()
		model.add_child(smoke)
		smoke.position.y = 1.53 if kiln else 2.26
		for i in 4:
			S.taper(smoke,Vector3.ZERO,0.19,0.15,0.27,Color("abb2b7"))
		var collider := CollisionShape3D.new()
		collider.shape = CylinderShape3D.new()
		collider.shape.radius = 0.91
		collider.shape.height = 1.45
		collider.position = model.position-t.harbor.HOME+Vector3.UP*0.73
		t.harbor.home.add_child(collider)
		stations[slot] = {"model":model,"fire":fire,"smoke":smoke,"collider":collider}
	refresh()


func refresh():
	for slot in stations:
		var s = stations[slot]
		s.model.position = t.harbor.HOME+s.collider.position-Vector3.UP*0.73
		s.model.visible = built[slot] or jobs.has(slot)
		s.collider.set_deferred("disabled",not s.model.visible)
		s.model.scale.y = 1.0 if built[slot] else 0.1
		s.fire.visible = built[slot] and jobs.has(slot)
		s.smoke.visible = s.fire.visible


func cart_pending():
	return jobs.get("bench",{}).get("id","")=="cart"


func label(id):
	if id in NAMES:
		return NAMES[id]
	var products = {"ingot":"Железный слиток","copper":"Медный слиток","gear":"Шестерня","coil":"Катушка"}
	return "%s ×%d" % [products.get(id,t.P.ITEMS[StringName(id)]),RECIPES[id].count]


func amount(key):
	if key in t.inv.MASS:
		return t.inv.counts[key]
	return t.chest.get(key,0)+t.pack.get(key,0)


func blocked(id):
	if id in LEGACY_COMPONENTS:
		return "Закажите в лавке"
	var recipe = RECIPES[id]
	if jobs.has(recipe.slot):
		return "Занято"
	if id in built:
		if built[id]:
			return "Уже построено"
		var spot = stations[id].model.position
		if not t.kit.clear_spot(spot,0.95):
			return "Освободите место справа от дома"
		if t.player.position.distance_to(spot)<1.45 or (t.kit.cart.visible and t.kit.cart.position.distance_to(spot)<1.7):
			return "Отойдите и уберите оборудование справа от дома"
	elif recipe.slot in built and not built[recipe.slot]:
		return "Сначала постройте оборудование"
	if id=="cart":
		if t.kit.metal or t.kit.making>0:
			return "Транспорт уже есть или собирается"
		if t.kit.cart.visible and not t.kit.near_cart():
			return "Подвезите тачку к дому"
	for key in recipe.cost:
		if amount(key)<recipe.cost[key]:
			return "Мало материалов"
	return ""


func title():
	if built.kiln:
		return "Углежог и печь" if built.furnace else "Углежог"
	return "Печь" if built.furnace else ""


func menu():
	if not t.by_home():
		return
	if title().is_empty():
		t.craft_menu()
		return
	t.page(title())
	t.tutorial.focus_button = null
	t.column.get_child(0).set_meta("forge_open",true)
	if t.kit.near_cart() and t.kit.mass()>0:
		t.button("Разгрузить транспорт у дома",unload_cart)
	recipes(["kiln","furnace"].filter(func(slot): return built[slot]))
	t.return_button(t.workbench)


func construction():
	recipes(["kiln","furnace"].filter(func(slot): return not built[slot]))


func progress(job):
	return "%s   •   Осталось %d с" % [label(job.id),ceili(job.left)]


func craft_card(icon,caption,cost,action,locked):
	var parts := PackedStringArray()
	for key in cost:
		var material = t.hud.NAMES.get(key,t.P.ITEMS.get(key,""))
		parts.append("%s ×%d" % [material,cost[key]])
	var row = t.button(caption+"\n"+"    •    ".join(parts),action,locked)
	row.custom_minimum_size.y = 54
	row.add_theme_font_size_override("font_size",16)
	t.MenuArt.attach(row,icon,40)
	if icon in ["pick","axe"]:
		t.tutorial.guide(icon,row)
	return row


func recipes(slots):
	for slot in slots:
		if slot!="bench" and built[slot]:
			t.note(NAMES[slot],19)
		if jobs.has(slot):
			var job = jobs[slot]
			t.note(progress(job))
			t.column.get_child(-1).set_meta("forge_slot",slot)
			continue
		for id in RECIPES:
			var r = RECIPES[id]
			if id in LEGACY_COMPONENTS or r.slot!=slot or (id=="cart" and t.kit.metal):
				continue
			if slot in built and (id==slot)==built[slot]:
				continue
			var reason = blocked(id)
			var action = NAMES[id] if id in built else label(id)
			if id=="cart":
				if not t.kit.cart.visible:
					continue
				action = "Улучшить тачку до 300 кг"
			if id=="coal":
				action = "Создать уголь ×2"
			var text = "%s   •   %d с" % [action,r.time]
			var choice = craft_card(id,text,r.cost,start.bind(id),reason!="")
			t.tutorial.guide_recipe(id,choice)
			if id!="cart" and reason!="" and reason!="Мало материалов":
				t.note(reason,14)



func unload_cart():
	if t.by_home():
		t.kit.unload()
		menu()


func spend(key,n):
	if key in t.inv.MASS:
		t.inv.pay({key:n})
		return
	var held = mini(n,t.pack.get(key,0))
	if held:
		t.pack[key] -= held
	if held<n:
		t.chest[key] -= n-held


func start(id):
	if not t.by_home() or id not in RECIPES or blocked(id)!="":
		return
	var r = RECIPES[id]
	for key in r.cost:
		spend(key,r.cost[key])
	jobs[r.slot] = {"id":id,"left":float(r.time)}
	refresh()
	if id=="cart" or id in built:
		t.craft_menu()
	else:
		menu()


func tick(delta):
	if jobs.is_empty():
		return
	var redraw := false
	clock += delta
	for slot in jobs.keys():
		var job = jobs[slot]
		var seconds = ceili(job.left)
		job.left -= delta
		if t.shade.visible and job.left<=0 and t.column.get_child_count()>0 and t.column.get_child(0).has_meta("forge_open"):
			redraw = true
		if t.shade.visible and ceili(job.left)!=seconds:
			for row in t.column.get_children():
				if row.get_meta("forge_slot","")==slot:
					if job.left<=0:
						redraw = true
					else:
						row.text = progress(job)
		if job.left<=0:
			jobs.erase(slot)
			finish(job.id)
		elif slot in stations:
			var s = stations[slot]
			if not built[slot]:
				s.model.scale.y = 1.0-0.9*job.left/RECIPES[slot].time
				continue
			s.fire.scale.y = 1+0.14*sin(clock*13)
			for i in 4:
				var f = fmod(clock*0.57+i*0.25,1.0)
				var puff = s.smoke.get_child(i)
				puff.position = Vector3(f*f,1.9*f,0)
				puff.scale = Vector3.ONE*sin(PI*f)*1.6
	if redraw and t.column.get_child_count()>0:
		if t.column.get_child(0).has_meta("workbench_view"):
			t.craft_menu()
		else:
			menu()
		if is_instance_valid(t.tutorial.focus_button) and t.tutorial.focus_button.is_inside_tree():
			t.tutorial.reveal(t.tutorial.focus_button)


func finish(id):
	t.tutorial.refresh = 0
	if id=="ingot":
		t.tutorial.trade_lesson.smelted = true
	if id in built:
		built[id] = true
	elif id=="cart":
		t.kit.set_metal(true)
	else:
		var key = StringName(id)
		t.chest[key] = t.chest.get(key,0)+RECIPES[id].count
		t.builder.record_product(key)
	refresh()
	t.hud.sound.cue(&"upgrade")
	t.hud.notify_player("Готово   •   "+label(id))


func snapshot():
	return {"built":built.duplicate(),"jobs":jobs.duplicate(true)}


func valid(data,kit):
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	if not data.get("built") is Dictionary or not data.get("jobs") is Dictionary:
		return false
	for slot in ["kiln","furnace"]:
		if not data.built.get(slot) is bool:
			return false
	for slot in data.jobs:
		var job = data.jobs[slot]
		if not job is Dictionary or not job.get("id") is String or not RECIPES.has(job.id):
			return false
		var r = RECIPES[job.id]
		if r.slot!=slot or not job.get("left") is float or not is_finite(job.left) or job.left<=0 or job.left>r.time:
			return false
		if slot!="bench" and data.built[slot]==(job.id==slot):
			return false
		if job.id=="cart" and (kit.get("metal",false) or kit.get("making",0)>0):
			return false
	return data.built.size()==2


func restore(data):
	built = data.get("built",{"kiln":false,"furnace":false}).duplicate()
	jobs = data.get("jobs",{}).duplicate(true)
	refresh()


const TOOL_PRICES = {
	"axe":{&"wood":2,&"ingot":1,&"fiber":3},
	"pick":{&"wood":2,&"ingot":1,&"fiber":2}
}


func tool_card(key,label):
	var tier = t.player.tool_levels[key]
	if tier>=2:
		return
	var cost = TOOL_PRICES[key]
	var ready = cost.keys().all(func(k): return amount(k)>=cost[k])
	craft_card(key,label+"   •   I → II   •   −25% времени",cost,improve_tool.bind(key,tier),not ready)


func improve_tool(key,tier):
	if not t.by_home() or not t.player.tools or not t.kit.owned or not TOOL_PRICES.has(key) or tier!=t.player.tool_levels[key] or tier<1 or tier>=2:
		return
	var cost = TOOL_PRICES[key]
	if not cost.keys().all(func(k): return amount(k)>=cost[k]):
		return
	for k in cost:
		spend(k,cost[k])
	t.player.tool_levels[key] += 1
	t.hud.sound.cue(&"upgrade")
	t.craft_menu()
