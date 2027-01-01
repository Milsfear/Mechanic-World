extends StaticBody3D

const Shapes = preload("res://game/world/shapes.gd")
const Processor = preload("res://game/production/processor.gd")
const Vehicle = preload("res://game/production/vehicle.gd")
const SPEED := 3.0
const MAX_SPAN := 18.0
var source: Node3D
var destination: Node3D
var title := "Электроконвейер"
var electric := true
var powered := false
var drive: MeshInstance3D



func set_power(live: bool,reason: String):
	powered = live
	if drive:
		drive.mesh.material.albedo_color = Color("57f1bf") if live else Color("fc775c")
	if not live:
		status = reason

var paid: Dictionary
var status := "Ожидание"
var length_m := 0.0
var cargo: Node3D
var slots: Array = []
var models := []
var tier := 1
var work := {}
var travel: float:
	get: return slots[0] if slots else 0.0
	set(value):
		slots = [value] if value>0 else []
const RATES := [3.0,5.0,8.0]


func max_tier() -> int:
	return RATES.size()


func upgrade_cost():
	return {&"roller":tier,&"strip":tier,&"credits":2*tier}


func effect(rank):
	return ("%d м/с    •    до 3 грузов" % RATES[rank-1])+("   •   1 кВт" if electric else "")


func set_tier(rank):
	for j in range(tier,rank):
		for side in [-1,1]:
			Shapes.box(self,Vector3(side*0.52,0.06*j,0),Vector3(0.06,0.055,length_m),Color("49edcd") if j==1 else Color("ffc332"))
	tier = rank
var entry := 0.0
var exit_distance := 0.0
var item: StringName
var shape := BoxShape3D.new()


func edge(site: Node3D, direction: Vector3) -> float:
	var local := (site.global_basis.inverse()*direction).abs()
	var size: Vector3 = site.footprint.size
	return minf(size.x/maxf(0.001,local.x),size.z/maxf(0.001,local.z))*0.5


func route(a: Node3D, b: Node3D, restoring := false, selected: StringName = &"") -> String:
	length_m = 0.0
	if not a.processor or not b.processor:
		return "Нет грузового разъёма"
	if a.outgoing.size() >= 3:
		return "Все разъёмы заняты"
	item = a.processor.output
	if item.is_empty() and not a.processor.relay and a.processor.accepts(selected):
		item = selected
	if a == b:
		return "Выберите другую постройку"
	if item.is_empty():
		return "Сначала подведите входящую ленту" if a.processor.relay else "Выберите груз"
	if not b.processor.accepts(item):
		return "Груз — %s   •   %s принимает: %s" % [Processor.ITEMS[item],b.title,b.processor.input_label()]
	if b.incoming.size() >= maxi(3,b.processor.recipe.size()):
		return "Все разъёмы заняты"
	# Follow all branches of the same cargo, including mixed warehouses.
	var pending := [b]
	var visited := {}
	while not pending.is_empty():
		var cursor = pending.pop_back()
		if cursor == a:
			return "Нельзя замкнуть ленту"
		if visited.has(cursor):
			continue
		visited[cursor] = true
		for other in cursor.outgoing:
			if other.item == item:
				pending.append(other.destination)
	source = a
	destination = b
	var direction := a.global_position.direction_to(b.global_position)
	entry = edge(a,direction) if a.processor.relay else 0.0
	exit_distance = edge(b,direction) if b.processor.relay else 0.0
	var start := a.global_position + direction*edge(a,direction) + Vector3.UP*0.68
	var end := b.global_position - direction*edge(b,direction) + Vector3.UP*0.68
	if (end-start).dot(direction) < 0.8:
		return "Оставьте зазор от 0,8 м"
	length_m = start.distance_to(end)
	global_transform = Transform3D(Basis.looking_at(direction), (start+end)*0.5)
	shape.size = Vector3(1.05,0.42,length_m)
	if length_m > MAX_SPAN:
		return "Длина больше 18 м"
	if restoring:
		return ""
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = global_transform
	query.exclude = [a.get_rid(),b.get_rid(),get_tree().current_scene.get_node("Player").get_rid()]
	query.collision_mask = 7
	if not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
		return "Путь занят"
	return ""


func finish() -> void:
	source.outgoing.append(self)
	destination.incoming.append(self)
	if destination.processor.relay:
		destination.processor.output = item
	collision_layer = 4
	collision_mask = 0
	var collider := CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)
	Shapes.box(self,Vector3.ZERO,Vector3(1,0.2,length_m),Color("253641"))
	for side in [-1,1]:
		Shapes.box(self,Vector3(side*0.47,0.1,0),Vector3(0.09,0.17,length_m),Color("8da5b0"))
	for j in maxi(1,int(length_m)):
		var z := length_m*0.5 - j - 0.48
		for side in [-1,1]:
			Shapes.box(self,Vector3(side*0.16,0.11,z),Vector3(0.38,0.03,0.08),Color("ffbf43")).rotation.y = -side*0.48
		if j%3 == 0:
			Shapes.box(self,Vector3(0,-0.41,z),Vector3(0.65,0.81,0.17),Color("465561"))
	if electric:
		drive = Shapes.box(self,Vector3(0.52,0.2,0),Vector3(0.19,0.18,0.53),Color("fc775c"))
		drive.mesh.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		title = "Конвейер"
		powered = true
	cargo = Node3D.new()
	add_child(cargo)
	match item:
		&"sand":
			Shapes.taper(cargo,Vector3.ZERO,0.36,0.09,0.39,Color("f6cc78"))
		&"glass":
			Shapes.box(cargo,Vector3.ZERO,Vector3(0.74,0.09,0.52),Color("73daec"))
			Shapes.box(cargo,Vector3(0,0.05,0),Vector3(0.09,0.02,0.48),Color("dafaff")).rotation.y=0.4
		&"wheel":
			Vehicle.wheel(cargo,Vector3.ZERO,0.36)
			cargo.rotation.z = PI/2
		&"timber":
			for x in [-0.16,0.16]:
				Shapes.taper(cargo,Vector3(x,0,0),0.15,0.15,0.72,Color("b66a36")).rotation.x = PI/2
		&"fe_dust",&"cu_dust":
			Shapes.box(cargo,Vector3.ZERO,Vector3(0.62,0.34,0.55),Color("47566c"))
			Shapes.taper(cargo,Vector3(0,0.21,0),0.27,0.12,0.17,Color("36cdba") if item==&"cu_dust" else Color("d5794b"))
		&"chassis", &"car":
			Vehicle.chassis(cargo,item==&"car")
			if item == &"car":
				Vehicle.body(cargo)
			cargo.scale = Vector3.ONE*0.39
			cargo.rotation.y = PI/2
		&"motor":
			Vehicle.motor(cargo)
			cargo.scale = Vector3.ONE*0.77
		&"copper_ore":
			Shapes.taper(cargo,Vector3.ZERO,0.36,0.22,0.48,Color("24be9c"))
		&"copper":
			Shapes.box(cargo,Vector3.ZERO,Vector3(0.65,0.34,0.44),Color("fa8944"))
		&"wire", &"coil":
			Shapes.taper(cargo,Vector3.ZERO,0.29,0.29,0.38,Color("f57f3d"))
			var flange := Color("754896") if item == &"coil" else Color("f6dc91")
			for y in [-0.2,0.2]:
				Shapes.taper(cargo,Vector3(0,y,0),0.34,0.34,0.08,flange)
		&"ore":
			Shapes.taper(cargo,Vector3.ZERO,0.37,0.21,0.48,Color("be623c"))
		&"ingot":
			Shapes.box(cargo,Vector3.ZERO,Vector3(0.62,0.32,0.42),Color("c4e6f4"))
		&"magnet",&"rubber",&"bearing",&"electronics",&"fuel":
			var tint = {&"magnet":"bd3549",&"rubber":"29313e",&"bearing":"8999ad",&"electronics":"38ab91",&"fuel":"efaa28"}
			Shapes.box(cargo,Vector3.ZERO,Vector3(0.55,0.44,0.5),Color(tint[item]))
			Shapes.box(cargo,Vector3.ZERO,Vector3(0.13,0.46,0.52),Color("f6dc91"))
		&"coal":
			Shapes.taper(cargo,Vector3.ZERO,0.35,0.22,0.42,Color("303345"))
		&"part":
			for y in [-0.1,0.1]:
				Shapes.box(cargo,Vector3(0,y,0),Vector3(0.52,0.16,0.5),Color("7d9bb1"))
		&"gear":
			for i in 4:
				Shapes.box(cargo,Vector3.ZERO,Vector3(0.67,0.21,0.19),Color("ffc436")).rotation.y = i*PI/4
	models.append(cargo)
	for i in 2:
		var extra = cargo.duplicate()
		add_child(extra)
		models.append(extra)
	set_tier(tier)
	cargo.visible = travel > 0
	move_cargo()
	add_to_group("belts")


func _exit_tree() -> void:
	if is_instance_valid(destination):
		destination.incoming.erase(self)
	if is_instance_valid(source):
		source.outgoing.erase(self)


func can_dispatch() -> bool:
	var outputs: Array = source.outgoing
	var available: int = source.available(item)
	if available <= 0:
		return false
	# Rotate priority on dispatch, skipping occupied belts and full destinations.
	for i in outputs.size():
		var index: int = (source.processor.next_output+i)%outputs.size()
		var line: Node = outputs[index]
		if line.item == item and line.can_load():
			if line != self:
				return false
			source.processor.next_output = (index+1)%outputs.size()
			return true
	return false


func spacing() -> float:
	return minf(1.05,(length_m+entry+exit_distance)/3.2)


func can_load() -> bool:
	return powered and work.is_empty() and source.work.is_empty() and destination.work.is_empty() and slots.size()<3 and (slots.is_empty() or slots.back()>=spacing()) and destination.processor.room(item)


func move_cargo() -> void:
	var height := 0.14 if item in [&"car",&"chassis"] else 0.35
	for i in models.size():
		models[i].visible = i<slots.size()
		if i<slots.size():
			models[i].position = Vector3(0,height,length_m*0.5+entry-slots[i])


func _physics_process(delta: float) -> void:
	if not powered or not is_in_group("belts") or not work.is_empty() or not source.work.is_empty() or not destination.work.is_empty():
		return
	if can_load() and can_dispatch():
		slots.append(0.0)
	var end := length_m+entry+exit_distance
	var limit := end
	for i in slots.size():
		slots[i] = minf(limit,slots[i]+delta*RATES[tier-1])
		limit = slots[i]-spacing()
	if travel>=end and destination.processor.room(item):
		source.processor.stock[item] -= 1
		destination.processor.stock[item] += 1
		slots.pop_front()
	status = "Ожидание" if slots.is_empty() else ("Вход заполнен" if travel>=end else "Передача %d/3" % slots.size())
	move_cargo()


func description() -> String:
	return "%s   •   %s\n%s → %s" % [Processor.ITEMS[item],status + ("   •   1 кВт" if powered and electric else ""),source.title,destination.title]
