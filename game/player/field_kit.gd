extends Node3D

const S = preload("res://game/world/shapes.gd")
var metal := false
var steel_frame := Node3D.new()
var hubs: Array[Node3D] = []
const COST := {&"wood":12,&"fiber":5}
const RANGE := 8.0
const WOOD := Color("bd753f")
const STEEL := Color("344657")
const GOLD := Color("ffaf24")
var t
var p
var body
var status: Label
var cart := Node3D.new()
var wheel := Node3D.new()
var load_box: MeshInstance3D
var cargo := {}
var pushing := false
var making := 0.0
var dynamo := Node3D.new()
var rotor := Node3D.new()
var owned := false
var power := 0.0


func setup(owner_node):
	t = owner_node
	p = t.player
	body = p.get_node("Mechanic")
	status = t.hud.badge(Vector2(15,-110),Vector2(340,57),14,Control.PRESET_BOTTOM_LEFT)
	t.hud.clear_background(status)
	status.hide()
	add_child(cart)
	cart.hide()
	cart.add_child(wheel)
	wheel.position = Vector3(0,0.34,-0.65)
	S.taper(wheel,Vector3.ZERO,0.34,0.34,0.17,STEEL).rotation.z = PI/2
	S.taper(wheel,Vector3.ZERO,0.24,0.24,0.19,WOOD).rotation.z = PI/2
	S.box(wheel,Vector3.ZERO,Vector3(0.21,0.47,0.06),GOLD)
	S.box(cart,Vector3(0,0.66,0),Vector3(1,0.1,1.32),WOOD)
	for side in [-1,1]:
		var x = side*0.41
		S.box(cart,Vector3(x,0.69,0.38),Vector3(0.09,0.11,2.1),WOOD).rotation.x = -0.15
		S.box(cart,Vector3(x,0.84,1.26),Vector3(0.11,0.13,0.37),STEEL)
		S.box(cart,Vector3(x,0.32,0.4),Vector3(0.09,0.64,0.1),STEEL)
		S.box(cart,Vector3(x*0.55,0.47,-0.51),Vector3(0.32,0.09,0.48),STEEL).rotation.x = -0.72
		for i in 2:
			var y = 0.81+i*0.23
			S.box(cart,Vector3(side*0.5,y,0),Vector3(0.09,0.21,1.4),WOOD)
			S.box(cart,Vector3(0,y,side*0.65),Vector3(1,0.21,0.09),WOOD)
	load_box = S.box(cart,Vector3(0,0.72,0),Vector3(0.9,0.66,1.19),Color("8b8475"))
	load_box.hide()
	cart.add_child(steel_frame)
	steel_frame.hide()
	for side in [-1,1]:
		S.box(steel_frame,Vector3(0,0.95,side*0.71),Vector3(1.23,0.68,0.09),STEEL)
		S.box(steel_frame,Vector3(side*0.56,0.95,0),Vector3(0.1,0.68,1.42),Color("498899"))
		S.box(steel_frame,Vector3(side*0.56,1.29,0),Vector3(0.13,0.08,1.55),GOLD)
		for z in [-0.49,0.49]:
			var hub := Node3D.new()
			steel_frame.add_child(hub)
			hubs.append(hub)
			hub.position = Vector3(side*0.59,0.34,z)
			S.taper(hub,Vector3.ZERO,0.34,0.34,0.21,STEEL).rotation.z = PI/2
			S.taper(hub,Vector3.ZERO,0.21,0.21,0.23,Color("b1c6ce")).rotation.z = PI/2
			S.box(hub,Vector3.ZERO,Vector3(0.25,0.29,0.08),GOLD)
	add_child(dynamo)
	dynamo.hide()
	S.box(dynamo,Vector3(0,0.12,0),Vector3(1,0.24,0.8),STEEL)
	S.box(dynamo,Vector3(0,0.43,0),Vector3(0.67,0.6,0.56),GOLD)
	dynamo.add_child(rotor)
	rotor.position = Vector3(0,0.54,0.36)
	S.taper(rotor,Vector3.ZERO,0.37,0.37,0.14,STEEL).rotation.x = PI/2
	S.box(rotor,Vector3(0,0,0.09),Vector3(0.64,0.09,0.06),Color("bccfdd"))
	S.box(rotor,Vector3(0.27,0,0.21),Vector3(0.08,0.08,0.23),WOOD)


func capacity() -> float:
	return 300.0 if metal else 120.0


func set_metal(value: bool):
	metal = value
	wheel.visible = not metal
	steel_frame.visible = metal
	if metal and not cart.visible:
		cart.position = t.harbor.HOME+Vector3(0,0,3)
		cart.show()
	refresh()


func workbench():
	if not cart.visible and not t.forge.cart_pending() and making<=0:
		t.forge.craft_card("cart","Деревянная тачка   •   20 с",COST,craft,not t.inv.can_pay(COST))
	elif making>0:
		t.note("Тачка   •   %d с" % ceili(making))
	elif metal:
		t.note("Металлическая тележка   •   300 кг",18)


func craft():
	if t.by_home() and not cart.visible and not t.forge.cart_pending() and making==0 and t.inv.pay(COST):
		making = 20.0
		t.close()
		t.hud.notify_player("Тачка будет готова у дома через 20 с")


func take():
	t.take_tools()


func near_cart():
	return cart.visible and p.position.distance_to(cart.position)<=3.0


func near_dynamo():
	return dynamo.visible and p.position.distance_to(dynamo.position)<=2.5


func installed():
	for site in get_tree().get_nodes_in_group("manual_generators"):
		if site.type_id==t.Factory.Kind.DYNAMO and site.work.is_empty():
			return site
	return null


func powered(target):
	if owned and not dynamo.visible:
		var site = installed()
		return site!=null and site.burn>0 and target.kind!=&"fiber" and p.position.distance_to(site.position)<=RANGE and target.global_position.distance_to(site.position)<=RANGE
	return dynamo.visible and power>0 and target.kind!=&"fiber" and p.position.distance_to(dynamo.position)<=RANGE and target.global_position.distance_to(dynamo.position)<=RANGE


func clear_spot(spot: Vector3,radius: float) -> bool:
	var home: Vector3 = (spot-t.harbor.HOME).abs()
	if home.x<2.65+radius and home.z<1.5+radius:
		return false
	for station in t.forge.stations.values():
		if station.model.visible and spot.distance_to(station.model.position)<radius+0.9:
			return false
	for site in t.sites():
		var local: Vector3 = site.to_local(spot).abs()-site.footprint.size*0.5
		if local.x<radius and local.z<radius:
			return false
	return true


func place_dynamo():
	for offset in [0,1,-1,2,-2,3,-3,4]:
		var angle: float = body.rotation.y+offset*PI/4
		var spot: Vector3 = p.position+Vector3.FORWARD.rotated(Vector3.UP,angle)*2.1
		spot.y = t.land.elevation(Vector2(spot.x,spot.z))
		if spot.y<0 or absf(spot.y-p.position.y)>0.8 or not clear_spot(spot,0.6):
			continue
		if p.target and spot.distance_to(p.target.global_position)<1.9:
			continue
		if cart.visible and spot.distance_to(cart.position)<1.45:
			continue
		dynamo.rotation.y = angle
		dynamo.position = spot
		dynamo.show()
		return
	t.hud.notify_player("Выберите свободное место на суше")


func handle(key):
	if t.mode!="" or t.hud.menu.visible or t.hud.build_status.visible or p.working:
		return false
	if key==KEY_Q and near_cart():
		pushing = not pushing
		return true
	if not owned or pushing or key not in [KEY_Z,KEY_X]:
		return false
	if key==KEY_Z:
		if installed():
			return true
		if near_dynamo():
			dynamo.hide()
			power = 0
		elif dynamo.visible:
			t.hud.notify_player("Подойдите к динамо-машине")
		else:
			place_dynamo()
	return true


func busy(axis,delta):
	if owned and not pushing and axis.is_zero_approx() and Input.is_action_pressed("interact"):
		if p.working and p.electric:
			if near_dynamo():
				power = 1.0
			return false
		var site = installed() if not dynamo.visible else null
		if near_dynamo():
			var starting_portable = power<=0
			power = 1.0
			return starting_portable or not p.target or not Input.is_action_just_pressed("interact")
		if site and p.position.distance_to(site.position)<=3:
			var starting = site.burn<=0 or not site.enabled
			site.enabled = true
			site.burn = 1.0
			if starting:
				t.grid.rebuild()
			return true
	if not pushing:
		return false
	var spot: Vector3 = p.position+Vector3.FORWARD.rotated(Vector3.UP,body.rotation.y)*1.6
	spot.y = t.land.elevation(Vector2(spot.x,spot.z))
	if not clear_spot(spot,0.7):
		var away: Vector3 = cart.position-p.position
		if away.length()<0.5:
			away = p.position-t.harbor.HOME
		body.rotation.y = atan2(-away.x,-away.z)
		spot = p.position+Vector3.FORWARD.rotated(Vector3.UP,body.rotation.y)*1.6
		spot.y = t.land.elevation(Vector2(spot.x,spot.z))
		if not clear_spot(spot,0.7):
			pushing = false
			return true
	if spot.y<0 or absf(spot.y-p.position.y)>1:
		pushing = false
		t.hud.notify_player("Тележка осталась на берегу" if metal else "Тачка осталась на берегу")
		return true
	wheel.rotation.x -= p.get_position_delta().length()/0.34
	if metal:
		for hub in hubs:
			hub.rotation.x = wheel.rotation.x
	cart.position = spot
	cart.rotation.y = body.rotation.y
	for i in [0,2]:
		body.limbs[i].rotation.x = 0.64
	return true


func tick(delta):
	if making>0:
		making = maxf(0,making-delta)
		if making==0:
			cart.position = t.harbor.HOME+Vector3(0,0,3)
			cart.show()
			t.hud.notify_player("Тачка готова у дома   •   Q взять за ручки")
	if power>0:
		rotor.rotation.z += delta*21
	power = maxf(0,power-delta)
	var lines := PackedStringArray()
	if near_cart():
		var action = "[Q] оставить" if pushing else "[Q] взять"
		lines.append("%s %s/%d кг   •   %s   •   [H] груз" % ["Тележка" if metal else "Тачка",t.hud.number(mass()),capacity(),action])
	if owned and not pushing:
		if dynamo.visible:
			var info = "Динамо   %d м" % ceili(p.position.distance_to(dynamo.position))
			if power>0:
				info += "   •   %d с" % ceili(power)
			elif near_dynamo():
				info += "   •   Удерживайте E"
			lines.append(info+("   [Z] убрать" if near_dynamo() else ""))
	status.visible = not lines.is_empty() and not t.hud.menu.visible and not t.hud.build_status.visible
	status.text = "\n".join(lines)


func weight(key):
	return t.inv.MASS[key] if key in t.inv.MASS else t.weight(key)


func mass(items=cargo):
	var total := 0.0
	for key in items:
		total += items[key]*weight(key)
	return snappedf(total,0.1)


func can_load(key):
	return near_cart() and mass()+weight(key)<=capacity()+0.0001


func collect(key,count):
	cargo[key] = cargo.get(key,0)+count
	if key in t.inv.MASS:
		t.inv.gathered[key] += count
	t.hud.pickup(key,t.inv.counts.get(key,0),count)
	refresh()


func refresh():
	load_box.visible = mass()>0
	load_box.scale.y = maxf(0.1,mass()/capacity())
	load_box.position.y = 0.71+0.33*load_box.scale.y


func unload():
	if not near_cart():
		return
	for key in cargo:
		if key in t.inv.MASS:
			t.inv.add(key,cargo[key])
		else:
			t.deposit_home(key,cargo[key])
	cargo.clear()
	refresh()


func cargo_menu(site):
	if not near_cart():
		return
	t.note("%s   •   %s / %d кг" % ["Тележка" if metal else "Тачка",t.hud.number(mass()),capacity()],19)
	if t.by_home() and mass()>0:
		t.button("Разгрузить всё у дома",t.unload)
	var into = "в тележку" if metal else "в тачку"
	var from_cart = "Из тележки" if metal else "Из тачки"
	for key in t.inv.MASS.keys()+t.P.ITEMS.keys():
		var basic = key in t.inv.MASS
		var title = t.hud.NAMES[key] if basic else t.P.ITEMS[key]
		var held = t.inv.carried if basic else t.pack
		if held.get(key,0)>=1:
			t.button("Положить "+into+"   •   "+title,move_item.bind(key,true,null),not can_load(key))
		if cargo.get(key,0)>0:
			t.button(from_cart+" в руки   •   %s ×%d" % [title,cargo[key]],move_item.bind(key,false,null),t.burden()+weight(key)>t.carry_limit())
		if site and not basic:
			if (site.processor.output.is_empty() or site.processor.output==key) and site.available(key)>0:
				t.button("Из здания "+into+"   •   "+title,move_item.bind(key,true,site),not can_load(key))
			if cargo.get(key,0)>0 and site.processor.room(key):
				t.button(from_cart+" в здание   •   "+title,move_item.bind(key,false,site))


func move_item(key,loading,site):
	if not near_cart() or (site and site.position.distance_to(p.position)>6):
		return
	var basic = key in t.inv.MASS
	var held = t.inv.carried if basic else t.pack
	while true:
		if loading:
			if not can_load(key):
				break
			if site:
				if site.available(key)<=0:
					break
				site.processor.stock[key] -= 1
			elif held.get(key,0)<1:
				break
			elif basic:
				if not t.inv.pay({key:1}):
					break
			else:
				held[key] -= 1
			cargo[key] = cargo.get(key,0)+1
		else:
			if cargo.get(key,0)<=0:
				break
			if site:
				if not site.processor.room(key):
					break
				site.processor.stock[key] += 1
			elif t.burden()+weight(key)>t.carry_limit()+0.0001:
				break
			else:
				held[key] = held.get(key,0)+1
				if basic:
					t.inv.add(key,1)
			cargo[key] -= 1
	refresh()
	t.manual()


func snapshot():
	return {"metal":metal,"cart":cart.visible,"pos":cart.position,"yaw":cart.rotation.y,"cargo":cargo.duplicate(),
		"making":making,"owned":owned,"placed":dynamo.visible,"location":dynamo.position,
		"angle":dynamo.rotation.y,"power":power}


func valid(data):
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	for key in ["cart","owned","placed"]:
		if not data.get(key) is bool:
			return false
	for key in ["pos","location"]:
		if not data.get(key) is Vector3 or not data[key].is_finite():
			return false
	for key in ["yaw","angle","power","making"]:
		if not data.get(key) is float or not is_finite(data[key]):
			return false
	if not data.get("metal",false) is bool or (data.get("metal",false) and not data.cart):
		return false
	if data.power<0 or data.power>20 or data.making<0 or data.making>20:
		return false
	if (data.placed and not data.owned) or (data.power>0 and not data.placed):
		return false
	if not data.get("cargo") is Dictionary or (data.cart and data.making>0):
		return false
	for key in data.cargo:
		if not data.cart or (key not in t.inv.MASS and key not in t.P.ITEMS):
			return false
		if not data.cargo[key] is int or data.cargo[key]<0 or data.cargo[key]>3000:
			return false
	return mass(data.cargo)<=(300 if data.get("metal",false) else 120)


func restore(data):
	pushing = false
	cart.visible = data.get("cart",false)
	cart.position = data.get("pos",Vector3.ZERO)
	cart.rotation.y = data.get("yaw",0.0)
	cargo = data.get("cargo",{}).duplicate()
	making = data.get("making",0.0)
	owned = data.get("owned",false)
	dynamo.visible = data.get("placed",false)
	dynamo.position = data.get("location",Vector3.ZERO)
	dynamo.rotation.y = data.get("angle",0.0)
	power = minf(1.0,data.get("power",0.0))
	set_metal(data.get("metal",false))
